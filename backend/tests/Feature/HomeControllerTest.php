<?php

namespace Tests\Feature;

use App\Models\Budget;
use App\Models\Category;
use App\Models\Role;
use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class HomeControllerTest extends TestCase
{
    use RefreshDatabase;

    public function test_home_returns_complete_mixed_summary(): void
    {
        $user = User::factory()->create();
        $wallet = Wallet::factory()->create([
            'user_id' => $user->id,
            'name' => 'Tunai',
            'initial_balance' => 100,
        ]);
        $archived = Wallet::factory()->create([
            'user_id' => $user->id,
            'name' => 'Arsip',
            'initial_balance' => 500,
            'is_archived' => true,
        ]);
        $category = Category::factory()->default()->create([
            'name' => 'Makan',
            'type' => 'pengeluaran',
        ]);

        $this->createTransaction(
            $user,
            $wallet,
            $category,
            'pendapatan',
            200,
            '2026-12-05',
        );
        $this->createTransaction(
            $user,
            $wallet,
            $category,
            'pengeluaran',
            80,
            '2026-12-10',
        );
        $this->createTransaction(
            $user,
            $wallet,
            null,
            'transfer_masuk',
            30,
            '2026-12-11',
        );
        $this->createTransaction(
            $user,
            $wallet,
            null,
            'transfer_keluar',
            20,
            '2026-12-12',
        );
        $this->createTransaction(
            $user,
            $wallet,
            $category,
            'pengeluaran',
            50,
            '2026-11-10',
        );

        Budget::factory()->create([
            'user_id' => $user->id,
            'category_id' => $category->id,
            'month' => 12,
            'year' => 2026,
            'amount_limit' => 100,
        ]);

        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/home?month=12&year=2026')
            ->assertOk()
            ->assertJson([
                'success' => true,
                'data' => [
                    'user' => [
                        'name' => $user->name,
                        'email' => $user->email,
                        'role' => 'pengguna',
                    ],
                    'period' => [
                        'month' => 12,
                        'year' => 2026,
                    ],
                    'total_balance' => 180,
                    'summary' => [
                        'income' => 200,
                        'expense' => 80,
                        'net' => 120,
                    ],
                    'expense_by_category' => [
                        [
                            'category_id' => $category->id,
                            'category_name' => 'Makan',
                            'total' => 80,
                            'percentage' => 100,
                        ],
                    ],
                    'budgets' => [
                        [
                            'category_name' => 'Makan',
                            'amount_limit' => 100,
                            'spent' => 80,
                            'remaining' => 20,
                            'percentage' => 80,
                            'status' => 'peringatan',
                        ],
                    ],
                ],
            ])
            ->assertJsonCount(1, 'data.wallets')
            ->assertJsonCount(5, 'data.recent_transactions');

        $this->assertDatabaseHas('wallets', [
            'id' => $archived->id,
            'is_archived' => true,
        ]);
    }

    public function test_new_user_receives_empty_zero_summary(): void
    {
        $user = User::factory()->create();

        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/home?month=12&year=2026')
            ->assertOk()
            ->assertExactJson([
                'success' => true,
                'message' => 'Permintaan berhasil.',
                'data' => [
                    'user' => [
                        'name' => $user->name,
                        'email' => $user->email,
                        'role' => 'pengguna',
                    ],
                    'period' => [
                        'month' => 12,
                        'year' => 2026,
                    ],
                    'total_balance' => 0,
                    'wallets' => [],
                    'summary' => [
                        'income' => 0,
                        'expense' => 0,
                        'net' => 0,
                    ],
                    'expense_by_category' => [],
                    'budgets' => [],
                    'recent_transactions' => [],
                ],
            ]);
    }

    public function test_expense_categories_limit_to_five_plus_lainnya(): void
    {
        $user = User::factory()->create();
        $wallet = Wallet::factory()->create(['user_id' => $user->id]);
        $categories = Category::factory()->count(6)->default()->create([
            'type' => 'pengeluaran',
        ]);

        foreach ($categories as $index => $category) {
            $this->createTransaction(
                $user,
                $wallet,
                $category,
                'pengeluaran',
                100 - $index,
                '2026-12-15',
            );
        }

        $response = $this->withToken($this->createToken($user))
            ->getJson('/api/v1/home?month=12&year=2026')
            ->assertOk();

        $rows = $response->json('data.expense_by_category');
        $this->assertCount(6, $rows);
        $this->assertSame('Lainnya', $rows[5]['category_name']);
        $this->assertSame(95, $rows[5]['total']);
    }

    public function test_period_validation_and_auth_are_enforced(): void
    {
        $this->getJson('/api/v1/home')
            ->assertUnauthorized();

        $user = User::factory()->create();
        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/home?month=13&year=2026')
            ->assertUnprocessable();

        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/home?month=12&year=1999')
            ->assertUnprocessable();
    }

    public function test_other_users_data_is_not_included(): void
    {
        $role = Role::factory()->pengguna()->create();
        $user = User::factory()->create(['role_id' => $role->id]);
        $otherUser = User::factory()->create(['role_id' => $role->id]);
        $wallet = Wallet::factory()->create([
            'user_id' => $otherUser->id,
            'initial_balance' => 999,
        ]);
        $category = Category::factory()->default()->create([
            'type' => 'pengeluaran',
        ]);
        $this->createTransaction(
            $otherUser,
            $wallet,
            $category,
            'pengeluaran',
            999,
            '2026-12-15',
        );

        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/home?month=12&year=2026')
            ->assertOk()
            ->assertExactJson([
                'success' => true,
                'message' => 'Permintaan berhasil.',
                'data' => [
                    'user' => [
                        'name' => $user->name,
                        'email' => $user->email,
                        'role' => 'pengguna',
                    ],
                    'period' => [
                        'month' => 12,
                        'year' => 2026,
                    ],
                    'total_balance' => 0,
                    'wallets' => [],
                    'summary' => [
                        'income' => 0,
                        'expense' => 0,
                        'net' => 0,
                    ],
                    'expense_by_category' => [],
                    'budgets' => [],
                    'recent_transactions' => [],
                ],
            ]);
    }

    private function createTransaction(
        User $user,
        Wallet $wallet,
        ?Category $category,
        string $type,
        float $amount,
        string $date,
    ): void {
        Transaction::factory()->create([
            'user_id' => $user->id,
            'wallet_id' => $wallet->id,
            'category_id' => $category?->id,
            'type' => $type,
            'amount' => $amount,
            'transaction_date' => $date,
        ]);
    }

    private function createToken(User $user): string
    {
        return $user->createToken('home-test')->plainTextToken;
    }
}
