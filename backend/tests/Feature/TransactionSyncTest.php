<?php

namespace Tests\Feature;

use App\Contracts\FcmSender;
use App\Models\Budget;
use App\Models\Category;
use App\Models\DeviceToken;
use App\Models\Role;
use App\Models\User;
use App\Models\Wallet;
use App\Services\FcmSendResult;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Mockery;
use Tests\TestCase;

class TransactionSyncTest extends TestCase
{
    use RefreshDatabase;

    public function test_batch_creates_transactions_and_repeat_is_existing(): void
    {
        $user = User::factory()->create();
        $wallet = Wallet::factory()->create(['user_id' => $user->id]);
        $category = Category::factory()->default()->create([
            'type' => 'pengeluaran',
        ]);
        $clientUuid = (string) Str::uuid();
        $payload = [
            'items' => [
                $this->item($clientUuid, $wallet, $category),
            ],
        ];

        $this->withToken($this->createToken($user))
            ->postJson('/api/v1/transactions/sync', $payload)
            ->assertOk()
            ->assertJsonPath('data.results.0.status', 'created');

        $this->withToken($this->createToken($user))
            ->postJson('/api/v1/transactions/sync', $payload)
            ->assertOk()
            ->assertJsonPath('data.results.0.status', 'existing');

        $this->assertDatabaseCount('transactions', 1);
    }

    public function test_mixed_batch_rejects_only_invalid_item(): void
    {
        $user = User::factory()->create();
        $wallet = Wallet::factory()->create(['user_id' => $user->id]);
        $category = Category::factory()->default()->create([
            'type' => 'pengeluaran',
        ]);
        $valid = $this->item((string) Str::uuid(), $wallet, $category);
        $invalid = $this->item((string) Str::uuid(), $wallet, $category);
        $invalid['amount'] = 0;

        $this->withToken($this->createToken($user))
            ->postJson('/api/v1/transactions/sync', [
                'items' => [$valid, $invalid],
            ])
            ->assertOk()
            ->assertJsonPath('data.results.0.status', 'created')
            ->assertJsonPath('data.results.1.status', 'rejected');

        $this->assertDatabaseCount('transactions', 1);
    }

    public function test_other_users_wallet_and_category_are_rejected_per_item(): void
    {
        $role = Role::factory()->pengguna()->create();
        $user = User::factory()->create(['role_id' => $role->id]);
        $otherUser = User::factory()->create(['role_id' => $role->id]);
        $wallet = Wallet::factory()->create(['user_id' => $user->id]);
        $category = Category::factory()->default()->create([
            'type' => 'pengeluaran',
        ]);
        $otherWallet = Wallet::factory()->create(['user_id' => $otherUser->id]);
        $otherCategory = Category::factory()->personal()->create([
            'user_id' => $otherUser->id,
            'type' => 'pengeluaran',
        ]);

        $wrongWallet = $this->item(
            (string) Str::uuid(),
            $otherWallet,
            $category,
        );
        $wrongCategory = $this->item(
            (string) Str::uuid(),
            $wallet,
            $otherCategory,
        );

        $this->withToken($this->createToken($user))
            ->postJson('/api/v1/transactions/sync', [
                'items' => [$wrongWallet, $wrongCategory],
            ])
            ->assertOk()
            ->assertJsonPath('data.results.0.status', 'rejected')
            ->assertJsonPath('data.results.1.status', 'rejected');

        $this->assertDatabaseCount('transactions', 0);
    }

    public function test_category_type_mismatch_is_rejected(): void
    {
        $user = User::factory()->create();
        $wallet = Wallet::factory()->create(['user_id' => $user->id]);
        $incomeCategory = Category::factory()->default()->create([
            'type' => 'pendapatan',
        ]);
        $item = $this->item(
            (string) Str::uuid(),
            $wallet,
            $incomeCategory,
        );
        $item['type'] = 'pengeluaran';

        $this->withToken($this->createToken($user))
            ->postJson('/api/v1/transactions/sync', [
                'items' => [$item],
            ])
            ->assertOk()
            ->assertJsonPath('data.results.0.status', 'rejected');

        $this->assertDatabaseCount('transactions', 0);
    }

    public function test_batch_larger_than_50_is_rejected(): void
    {
        $user = User::factory()->create();
        $wallet = Wallet::factory()->create(['user_id' => $user->id]);
        $category = Category::factory()->default()->create([
            'type' => 'pengeluaran',
        ]);

        $items = [];
        for ($index = 0; $index < 51; $index++) {
            $items[] = $this->item(
                (string) Str::uuid(),
                $wallet,
                $category,
            );
        }

        $this->withToken($this->createToken($user))
            ->postJson('/api/v1/transactions/sync', ['items' => $items])
            ->assertUnprocessable();
    }

    public function test_sync_updates_balance_and_budget_and_checks_threshold(): void
    {
        $sender = Mockery::mock(FcmSender::class);
        $sender->shouldReceive('send')
            ->once()
            ->andReturn(new FcmSendResult(1));
        $this->app->instance(FcmSender::class, $sender);

        $user = User::factory()->create();
        $wallet = Wallet::factory()->create([
            'user_id' => $user->id,
            'initial_balance' => 1000,
        ]);
        $category = Category::factory()->default()->create([
            'type' => 'pengeluaran',
        ]);
        Budget::factory()->create([
            'user_id' => $user->id,
            'category_id' => $category->id,
            'month' => 12,
            'year' => 2026,
            'amount_limit' => 1000,
        ]);
        DeviceToken::factory()->create([
            'user_id' => $user->id,
            'token' => 'device-token',
        ]);

        $item = $this->item((string) Str::uuid(), $wallet, $category);
        $item['amount'] = 800;

        $this->withToken($this->createToken($user))
            ->postJson('/api/v1/transactions/sync', ['items' => [$item]])
            ->assertOk()
            ->assertJsonPath('data.results.0.status', 'created');

        $wallet = Wallet::query()
            ->withCalculatedBalance()
            ->whereKey($wallet->id)
            ->firstOrFail();
        $budget = Budget::query()
            ->withSpent()
            ->where('user_id', $user->id)
            ->firstOrFail();

        $this->assertEquals(200, (float) $wallet->getAttribute('balance'));
        $this->assertEquals(800, (float) $budget->getAttribute('spent'));
        $this->assertDatabaseCount('notification_logs', 1);
    }

    public function test_sync_requires_authentication(): void
    {
        $this->postJson('/api/v1/transactions/sync', ['items' => []])
            ->assertUnauthorized();
    }

    private function item(
        string $clientUuid,
        Wallet $wallet,
        Category $category,
    ): array {
        return [
            'client_uuid' => $clientUuid,
            'wallet_id' => $wallet->id,
            'category_id' => $category->id,
            'type' => $category->type,
            'amount' => 500,
            'transaction_date' => '2026-12-21T10:00:00+07:00',
            'note' => 'Sinkronisasi offline',
        ];
    }

    private function createToken(User $user): string
    {
        return $user->createToken('sync-test')->plainTextToken;
    }
}
