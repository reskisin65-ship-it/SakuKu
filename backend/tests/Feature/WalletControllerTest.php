<?php

namespace Tests\Feature;

use App\Models\Role;
use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Foundation\Testing\RefreshDatabase;
use RuntimeException;
use Tests\TestCase;

class WalletControllerTest extends TestCase
{
    use RefreshDatabase;

    public function test_wallet_crud_works(): void
    {
        $user = User::factory()->create();

        $createResponse = $this->withToken($this->createToken($user))
            ->postJson('/api/v1/wallets', [
                'name' => 'Dompet Utama',
                'type' => 'tunai',
                'initial_balance' => 100,
                'icon' => 'wallet',
                'color' => '#123456',
            ])
            ->assertCreated()
            ->assertJson([
                'success' => true,
                'message' => 'Dompet berhasil dibuat.',
                'data' => [
                    'name' => 'Dompet Utama',
                    'type' => 'tunai',
                    'initial_balance' => 100,
                    'balance' => 100,
                    'icon' => 'wallet',
                    'color' => '#123456',
                    'is_archived' => false,
                ],
            ]);

        $walletId = $createResponse->json('data.id');

        $this->withToken($this->createToken($user))
            ->getJson("/api/v1/wallets/{$walletId}")
            ->assertOk()
            ->assertJsonPath('data.balance', 100);

        $this->withToken($this->createToken($user))
            ->putJson("/api/v1/wallets/{$walletId}", [
                'name' => 'Dompet Diperbarui',
                'type' => 'bank',
                'initial_balance' => 250,
                'icon' => 'bank',
                'color' => '#654321',
            ])
            ->assertOk()
            ->assertJson([
                'data' => [
                    'name' => 'Dompet Diperbarui',
                    'type' => 'bank',
                    'initial_balance' => 250,
                    'balance' => 250,
                    'icon' => 'bank',
                    'color' => '#654321',
                ],
            ]);

        $this->withToken($this->createToken($user))
            ->deleteJson("/api/v1/wallets/{$walletId}")
            ->assertOk()
            ->assertJsonPath('data', null);

        $this->assertDatabaseMissing('wallets', ['id' => $walletId]);
    }

    public function test_balance_and_active_total_are_calculated_in_database(): void
    {
        $user = User::factory()->create();
        $active = Wallet::factory()->create([
            'user_id' => $user->id,
            'name' => 'Aktif',
            'initial_balance' => 100,
            'is_archived' => false,
        ]);
        $archived = Wallet::factory()->create([
            'user_id' => $user->id,
            'name' => 'Arsip',
            'initial_balance' => 50,
            'is_archived' => true,
        ]);

        Transaction::factory()->create([
            'user_id' => $user->id,
            'wallet_id' => $active->id,
            'category_id' => null,
            'type' => 'pendapatan',
            'amount' => 50,
        ]);
        Transaction::factory()->create([
            'user_id' => $user->id,
            'wallet_id' => $active->id,
            'category_id' => null,
            'type' => 'pengeluaran',
            'amount' => 20,
        ]);

        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/wallets')
            ->assertOk()
            ->assertJsonPath('data.total_balance', 130)
            ->assertJsonCount(1, 'data.wallets')
            ->assertJsonPath('data.wallets.0.balance', 130);

        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/wallets?include_archived=1')
            ->assertOk()
            ->assertJsonCount(2, 'data.wallets')
            ->assertJsonPath('data.total_balance', 130)
            ->assertJsonPath('data.wallets.1.id', $archived->id);
    }

    public function test_delete_archives_wallet_with_transactions_and_archive_actions_work(): void
    {
        $user = User::factory()->create();
        $wallet = Wallet::factory()->create([
            'user_id' => $user->id,
            'initial_balance' => 100,
        ]);
        Transaction::factory()->create([
            'user_id' => $user->id,
            'wallet_id' => $wallet->id,
            'category_id' => null,
            'type' => 'pendapatan',
            'amount' => 25,
        ]);

        $this->withToken($this->createToken($user))
            ->deleteJson("/api/v1/wallets/{$wallet->id}")
            ->assertOk()
            ->assertJson([
                'message' => 'Dompet diarsipkan karena sudah memiliki transaksi.',
                'data' => [
                    'id' => $wallet->id,
                    'is_archived' => true,
                ],
            ]);

        $this->assertDatabaseHas('wallets', [
            'id' => $wallet->id,
            'is_archived' => true,
        ]);

        $this->withToken($this->createToken($user))
            ->postJson("/api/v1/wallets/{$wallet->id}/unarchive")
            ->assertOk()
            ->assertJsonPath('data.is_archived', false);

        $this->withToken($this->createToken($user))
            ->postJson("/api/v1/wallets/{$wallet->id}/archive")
            ->assertOk()
            ->assertJsonPath('data.is_archived', true);
    }

    public function test_initial_balance_is_locked_after_wallet_has_transactions(): void
    {
        $user = User::factory()->create();
        $wallet = Wallet::factory()->create([
            'user_id' => $user->id,
            'initial_balance' => 100,
        ]);
        Transaction::factory()->create([
            'user_id' => $user->id,
            'wallet_id' => $wallet->id,
            'category_id' => null,
            'type' => 'pendapatan',
            'amount' => 10,
        ]);

        $this->withToken($this->createToken($user))
            ->putJson("/api/v1/wallets/{$wallet->id}", [
                'initial_balance' => 500,
            ])
            ->assertUnprocessable()
            ->assertJson([
                'success' => false,
                'errors' => [
                    'initial_balance' => [
                        'Saldo awal tidak dapat diubah setelah dompet memiliki transaksi.',
                    ],
                ],
            ]);

        $this->assertDatabaseHas('wallets', [
            'id' => $wallet->id,
            'initial_balance' => 100,
        ]);
    }

    public function test_name_can_change_with_same_initial_balance_after_transactions(): void
    {
        $user = User::factory()->create();
        $wallet = Wallet::factory()->create([
            'user_id' => $user->id,
            'name' => 'Nama Lama',
            'initial_balance' => 100,
        ]);
        Transaction::factory()->create([
            'user_id' => $user->id,
            'wallet_id' => $wallet->id,
            'category_id' => null,
            'type' => 'pendapatan',
            'amount' => 10,
        ]);

        $this->withToken($this->createToken($user))
            ->putJson("/api/v1/wallets/{$wallet->id}", [
                'name' => 'Nama Baru',
                'initial_balance' => 100,
            ])
            ->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Dompet berhasil diperbarui.',
                'data' => [
                    'id' => $wallet->id,
                    'name' => 'Nama Baru',
                    'initial_balance' => 100,
                    'balance' => 110,
                ],
            ]);

        $this->assertDatabaseHas('wallets', [
            'id' => $wallet->id,
            'name' => 'Nama Baru',
            'initial_balance' => 100,
        ]);
    }

    public function test_wallet_validation_and_ownership_are_enforced(): void
    {
        $role = Role::factory()->pengguna()->create();
        $user = User::factory()->create(['role_id' => $role->id]);
        $otherUser = User::factory()->create(['role_id' => $role->id]);
        $otherWallet = Wallet::factory()->create([
            'user_id' => $otherUser->id,
        ]);

        $this->withToken($this->createToken($user))
            ->postJson('/api/v1/wallets', [
                'name' => '',
                'type' => 'invalid',
                'initial_balance' => -1,
            ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors([
                'name',
                'type',
                'initial_balance',
            ]);

        $this->withToken($this->createToken($user))
            ->getJson("/api/v1/wallets/{$otherWallet->id}")
            ->assertNotFound()
            ->assertJson([
                'success' => false,
                'message' => 'Route API tidak ditemukan.',
            ]);
    }

    public function test_all_wallet_endpoints_require_sanctum_token(): void
    {
        $requests = [
            fn () => $this->getJson('/api/v1/wallets'),
            fn () => $this->postJson('/api/v1/wallets', []),
            fn () => $this->getJson('/api/v1/wallets/1'),
            fn () => $this->putJson('/api/v1/wallets/1', []),
            fn () => $this->deleteJson('/api/v1/wallets/1'),
            fn () => $this->postJson('/api/v1/wallets/1/archive'),
            fn () => $this->postJson('/api/v1/wallets/1/unarchive'),
            fn () => $this->postJson('/api/v1/wallets/transfer', []),
        ];

        foreach ($requests as $request) {
            $request()
                ->assertUnauthorized()
                ->assertJson([
                    'success' => false,
                    'message' => 'Autentikasi diperlukan.',
                ]);
        }
    }

    public function test_transfer_creates_pair_and_preserves_total_money(): void
    {
        $user = User::factory()->create();
        $from = Wallet::factory()->create([
            'user_id' => $user->id,
            'initial_balance' => 10,
        ]);
        $to = Wallet::factory()->create([
            'user_id' => $user->id,
            'initial_balance' => 0,
        ]);

        $response = $this->withToken($this->createToken($user))
            ->postJson('/api/v1/wallets/transfer', [
                'from_wallet_id' => $from->id,
                'to_wallet_id' => $to->id,
                'amount' => 30,
                'transaction_date' => '2026-12-21T10:00:00+07:00',
                'note' => 'Pindah saldo',
            ])
            ->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Transfer berhasil.',
                'data' => [
                    'from_wallet' => [
                        'id' => $from->id,
                        'balance' => -20,
                    ],
                    'to_wallet' => [
                        'id' => $to->id,
                        'balance' => 30,
                    ],
                ],
            ]);

        $transferGroupId = $response->json('data.transfer_group_id');
        $this->assertNotEmpty($transferGroupId);
        $this->assertDatabaseCount('transactions', 2);
        $this->assertDatabaseHas('transactions', [
            'user_id' => $user->id,
            'wallet_id' => $from->id,
            'type' => 'transfer_keluar',
            'amount' => 30,
            'transfer_group_id' => $transferGroupId,
        ]);
        $this->assertDatabaseHas('transactions', [
            'user_id' => $user->id,
            'wallet_id' => $to->id,
            'type' => 'transfer_masuk',
            'amount' => 30,
            'transfer_group_id' => $transferGroupId,
        ]);

        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/wallets')
            ->assertOk()
            ->assertJsonPath('data.total_balance', 10);
    }

    public function test_transfer_request_is_idempotent_for_a_client_uuid(): void
    {
        $user = User::factory()->create();
        $from = Wallet::factory()->create(['user_id' => $user->id]);
        $to = Wallet::factory()->create(['user_id' => $user->id]);
        $token = $this->createToken($user);
        $payload = [
            'client_uuid' => 'd71a9db5-5e14-4984-91cb-96bdf87d9d7e',
            'from_wallet_id' => $from->id,
            'to_wallet_id' => $to->id,
            'amount' => 30,
            'transaction_date' => '2026-12-22T10:00:00+07:00',
            'note' => 'Transfer simulasi fiktif',
        ];

        $first = $this->withToken($token)
            ->postJson('/api/v1/wallets/transfer', $payload)
            ->assertOk();
        $second = $this->withToken($token)
            ->postJson('/api/v1/wallets/transfer', $payload)
            ->assertOk();
        $this->withToken($token)
            ->postJson('/api/v1/wallets/transfer', [
                ...$payload,
                'amount' => 31,
            ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['client_uuid']);

        $this->assertSame(
            $first->json('data.transfer_group_id'),
            $second->json('data.transfer_group_id'),
        );
        $this->assertDatabaseCount('transactions', 2);
    }

    public function test_transfer_rejects_invalid_or_archived_wallets(): void
    {
        $user = User::factory()->create();
        $from = Wallet::factory()->create([
            'user_id' => $user->id,
            'is_archived' => false,
        ]);
        $to = Wallet::factory()->create([
            'user_id' => $user->id,
            'is_archived' => true,
        ]);

        $this->withToken($this->createToken($user))
            ->postJson('/api/v1/wallets/transfer', [
                'from_wallet_id' => $from->id,
                'to_wallet_id' => $from->id,
                'amount' => 10,
                'transaction_date' => '2026-12-21',
            ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['to_wallet_id']);

        $this->withToken($this->createToken($user))
            ->postJson('/api/v1/wallets/transfer', [
                'from_wallet_id' => $from->id,
                'to_wallet_id' => $to->id,
                'amount' => 0,
                'transaction_date' => '2026-12-21',
            ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['amount']);

        $this->withToken($this->createToken($user))
            ->postJson('/api/v1/wallets/transfer', [
                'from_wallet_id' => $from->id,
                'to_wallet_id' => $to->id,
                'amount' => 10,
                'transaction_date' => '2026-12-21',
            ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['to_wallet_id']);

        $this->assertDatabaseCount('transactions', 0);
    }

    public function test_transfer_uses_404_for_wallet_owned_by_another_user(): void
    {
        $role = Role::factory()->pengguna()->create();
        $user = User::factory()->create(['role_id' => $role->id]);
        $otherUser = User::factory()->create(['role_id' => $role->id]);
        $from = Wallet::factory()->create(['user_id' => $user->id]);
        $other = Wallet::factory()->create(['user_id' => $otherUser->id]);

        $this->withToken($this->createToken($user))
            ->postJson('/api/v1/wallets/transfer', [
                'from_wallet_id' => $from->id,
                'to_wallet_id' => $other->id,
                'amount' => 10,
                'transaction_date' => '2026-12-21',
            ])
            ->assertNotFound();

        $this->assertDatabaseCount('transactions', 0);
    }

    public function test_failed_transfer_rolls_back_both_transactions(): void
    {
        $user = User::factory()->create();
        $from = Wallet::factory()->create(['user_id' => $user->id]);
        $to = Wallet::factory()->create(['user_id' => $user->id]);

        Transaction::creating(function (): void {
            static $attempt = 0;
            $attempt++;

            if ($attempt === 2) {
                throw new RuntimeException('Forced second insert failure.');
            }
        });

        try {
            $this->withToken($this->createToken($user))
                ->postJson('/api/v1/wallets/transfer', [
                    'from_wallet_id' => $from->id,
                    'to_wallet_id' => $to->id,
                    'amount' => 10,
                    'transaction_date' => '2026-12-21',
                ])
                ->assertInternalServerError();
        } finally {
            Transaction::flushEventListeners();
        }

        $this->assertDatabaseCount('transactions', 0);
    }

    private function createToken(User $user): string
    {
        return $user->createToken('wallet-test')->plainTextToken;
    }
}
