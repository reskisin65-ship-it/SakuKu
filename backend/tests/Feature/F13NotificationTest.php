<?php

namespace Tests\Feature;

use App\Contracts\FcmSender;
use App\Models\Budget;
use App\Models\Category;
use App\Models\DeviceToken;
use App\Models\Role;
use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use App\Services\BudgetThresholdNotifier;
use App\Services\FcmSendResult;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Artisan;
use Mockery;
use Tests\TestCase;

class F13NotificationTest extends TestCase
{
    use RefreshDatabase;

    public function test_device_tokens_are_registered_transferred_and_deleted(): void
    {
        $role = Role::factory()->pengguna()->create();
        $firstUser = User::factory()->create(['role_id' => $role->id]);
        $secondUser = User::factory()->create(['role_id' => $role->id]);

        $this->withToken($this->createToken($firstUser))
            ->postJson('/api/v1/device-tokens', [
                'token' => 'device-token',
                'platform' => 'android',
            ])
            ->assertOk();

        $this->app['auth']->forgetGuards();
        $this->withToken($this->createToken($secondUser))
            ->postJson('/api/v1/device-tokens', [
                'token' => 'device-token',
                'platform' => 'ios',
            ])
            ->assertOk();

        $this->assertDatabaseHas('device_tokens', [
            'token' => 'device-token',
            'user_id' => $secondUser->id,
            'platform' => 'ios',
        ]);

        $this->app['auth']->forgetGuards();
        $this->withToken($this->createToken($secondUser))
            ->deleteJson('/api/v1/device-tokens', [
                'token' => 'device-token',
            ])
            ->assertOk();

        $this->assertDatabaseMissing('device_tokens', [
            'token' => 'device-token',
        ]);

        $this->app['auth']->forgetGuards();
        $this->flushHeaders();
        $this->postJson('/api/v1/device-tokens', [
            'token' => 'device-token',
            'platform' => 'android',
        ])
            ->assertUnauthorized();
    }

    public function test_budget_80_and_100_thresholds_are_sent_once(): void
    {
        $sender = Mockery::mock(FcmSender::class);
        $sender->shouldReceive('send')
            ->twice()
            ->andReturn(
                new FcmSendResult(1),
                new FcmSendResult(1),
            );
        $this->app->instance(FcmSender::class, $sender);

        $user = User::factory()->create();
        $wallet = Wallet::factory()->create(['user_id' => $user->id]);
        $category = Category::factory()->default()->create([
            'type' => 'pengeluaran',
        ]);
        $budget = Budget::factory()->create([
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

        $this->createTransaction($user, $wallet, $category, 800);
        app(BudgetThresholdNotifier::class)->check($budget);
        app(BudgetThresholdNotifier::class)->check($budget);

        $this->createTransaction($user, $wallet, $category, 200);
        app(BudgetThresholdNotifier::class)->check($budget);
        app(BudgetThresholdNotifier::class)->check($budget);

        $this->assertDatabaseCount('notification_logs', 2);
    }

    public function test_below_threshold_does_not_send(): void
    {
        $sender = Mockery::mock(FcmSender::class);
        $sender->shouldNotReceive('send');
        $this->app->instance(FcmSender::class, $sender);

        $user = User::factory()->create();
        $wallet = Wallet::factory()->create(['user_id' => $user->id]);
        $category = Category::factory()->default()->create([
            'type' => 'pengeluaran',
        ]);
        $budget = Budget::factory()->create([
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

        $this->createTransaction($user, $wallet, $category, 799);
        app(BudgetThresholdNotifier::class)->check($budget);

        $this->assertDatabaseCount('notification_logs', 0);
    }

    public function test_daily_reminder_is_not_duplicated_on_the_same_date(): void
    {
        Carbon::setTestNow('2026-12-21 13:00:00');

        $sender = Mockery::mock(FcmSender::class);
        $sender->shouldReceive('send')
            ->once()
            ->andReturn(new FcmSendResult(1));
        $this->app->instance(FcmSender::class, $sender);

        $user = User::factory()->create(['is_active' => true]);
        DeviceToken::factory()->create([
            'user_id' => $user->id,
            'token' => 'device-token',
        ]);

        Artisan::call('notifications:daily-reminder');
        Artisan::call('notifications:daily-reminder');

        $this->assertDatabaseCount('notification_logs', 1);

        Carbon::setTestNow();
    }

    public function test_unknown_fcm_token_is_deleted(): void
    {
        $sender = Mockery::mock(FcmSender::class);
        $sender->shouldReceive('send')
            ->once()
            ->andReturn(new FcmSendResult(0, ['device-token']));
        $this->app->instance(FcmSender::class, $sender);

        $user = User::factory()->create();
        $wallet = Wallet::factory()->create(['user_id' => $user->id]);
        $category = Category::factory()->default()->create([
            'type' => 'pengeluaran',
        ]);
        $budget = Budget::factory()->create([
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

        $this->createTransaction($user, $wallet, $category, 800);
        app(BudgetThresholdNotifier::class)->check($budget);

        $this->assertDatabaseMissing('device_tokens', ['token' => 'device-token']);
        $this->assertDatabaseCount('notification_logs', 0);
    }

    private function createTransaction(
        User $user,
        Wallet $wallet,
        Category $category,
        float $amount,
    ): void {
        Transaction::factory()->create([
            'user_id' => $user->id,
            'wallet_id' => $wallet->id,
            'category_id' => $category->id,
            'type' => 'pengeluaran',
            'amount' => $amount,
            'transaction_date' => '2026-12-15',
        ]);
    }

    private function createToken(User $user): string
    {
        return $user->createToken('f13-test')->plainTextToken;
    }
}
