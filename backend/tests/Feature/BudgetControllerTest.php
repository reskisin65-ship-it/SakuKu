<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Role;
use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class BudgetControllerTest extends TestCase
{
    use RefreshDatabase;

    public function test_budget_crud_and_period_isolation_work(): void
    {
        $user = User::factory()->create();
        $category = Category::factory()->default()->create([
            'type' => 'pengeluaran',
        ]);

        $create = $this->withToken($this->createToken($user))
            ->postJson('/api/v1/budgets', [
                'category_id' => $category->id,
                'month' => 11,
                'year' => 2026,
                'amount_limit' => 1000,
            ])
            ->assertCreated()
            ->assertJson([
                'success' => true,
                'data' => [
                    'category_id' => $category->id,
                    'category_name' => $category->name,
                    'month' => 11,
                    'year' => 2026,
                    'amount_limit' => 1000,
                    'spent' => 0,
                    'remaining' => 1000,
                    'percentage' => 0,
                    'status' => 'aman',
                ],
            ]);

        $budgetId = $create->json('data.id');

        $this->withToken($this->createToken($user))
            ->putJson("/api/v1/budgets/{$budgetId}", [
                'amount_limit' => 1500,
            ])
            ->assertOk()
            ->assertJsonPath('data.amount_limit', 1500)
            ->assertJsonPath('data.remaining', 1500);

        $this->withToken($this->createToken($user))
            ->postJson('/api/v1/budgets', [
                'category_id' => $category->id,
                'month' => 12,
                'year' => 2026,
                'amount_limit' => 2000,
            ])
            ->assertCreated();

        $this->withToken($this->createToken($user))
            ->deleteJson("/api/v1/budgets/{$budgetId}")
            ->assertOk()
            ->assertJsonPath('data', null);

        $this->assertDatabaseMissing('budgets', ['id' => $budgetId]);
        $this->assertDatabaseHas('budgets', [
            'category_id' => $category->id,
            'month' => 12,
            'year' => 2026,
            'amount_limit' => 2000,
        ]);
    }

    public function test_duplicate_budget_is_rejected_with_422(): void
    {
        $user = User::factory()->create();
        $category = Category::factory()->default()->create([
            'type' => 'pengeluaran',
        ]);

        $payload = [
            'category_id' => $category->id,
            'month' => 12,
            'year' => 2026,
            'amount_limit' => 1000,
        ];

        $this->withToken($this->createToken($user))
            ->postJson('/api/v1/budgets', $payload)
            ->assertCreated();

        $this->withToken($this->createToken($user))
            ->postJson('/api/v1/budgets', $payload)
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['category_id']);
    }

    public function test_category_must_be_usable_expense_category(): void
    {
        $role = Role::factory()->pengguna()->create();
        $user = User::factory()->create(['role_id' => $role->id]);
        $otherUser = User::factory()->create(['role_id' => $role->id]);
        $incomeCategory = Category::factory()->default()->create([
            'type' => 'pendapatan',
        ]);
        $otherPersonalCategory = Category::factory()->personal()->create([
            'user_id' => $otherUser->id,
            'type' => 'pengeluaran',
        ]);

        foreach ([$incomeCategory, $otherPersonalCategory] as $category) {
            $this->withToken($this->createToken($user))
                ->postJson('/api/v1/budgets', [
                    'category_id' => $category->id,
                    'month' => 12,
                    'year' => 2026,
                    'amount_limit' => 1000,
                ])
                ->assertUnprocessable()
                ->assertJsonValidationErrors(['category_id']);
        }
    }

    public function test_personal_expense_category_is_usable(): void
    {
        $user = User::factory()->create();
        $category = Category::factory()->personal()->create([
            'user_id' => $user->id,
            'type' => 'pengeluaran',
        ]);

        $this->withToken($this->createToken($user))
            ->postJson('/api/v1/budgets', [
                'category_id' => $category->id,
                'month' => 12,
                'year' => 2026,
                'amount_limit' => 1000,
            ])
            ->assertCreated()
            ->assertJsonPath('data.category_id', $category->id);
    }

    public function test_spent_only_includes_expenses_for_category_and_month(): void
    {
        $user = User::factory()->create();
        $wallet = Wallet::factory()->create(['user_id' => $user->id]);
        $category = Category::factory()->default()->create([
            'type' => 'pengeluaran',
        ]);
        $otherCategory = Category::factory()->default()->create([
            'type' => 'pengeluaran',
        ]);

        $this->createTransaction(
            $user,
            $wallet,
            $category,
            'pengeluaran',
            790,
            '2026-12-15',
        );
        $this->createTransaction(
            $user,
            $wallet,
            $category,
            'pengeluaran',
            500,
            '2026-11-15',
        );
        $this->createTransaction(
            $user,
            $wallet,
            $category,
            'pendapatan',
            100,
            '2026-12-15',
        );
        $this->createTransaction(
            $user,
            $wallet,
            $category,
            'transfer_keluar',
            300,
            '2026-12-15',
        );
        $this->createTransaction(
            $user,
            $wallet,
            $otherCategory,
            'pengeluaran',
            300,
            '2026-12-15',
        );

        $this->withToken($this->createToken($user))
            ->postJson('/api/v1/budgets', [
                'category_id' => $category->id,
                'month' => 12,
                'year' => 2026,
                'amount_limit' => 1000,
            ])
            ->assertCreated()
            ->assertJson([
                'data' => [
                    'spent' => 790,
                    'remaining' => 210,
                    'percentage' => 79,
                    'status' => 'aman',
                ],
            ]);

        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/budgets?month=12&year=2026')
            ->assertOk()
            ->assertJsonPath('data.budgets.0.spent', 790);

        $this->withToken($this->createToken($user))
            ->postJson('/api/v1/budgets', [
                'category_id' => $category->id,
                'month' => 11,
                'year' => 2026,
                'amount_limit' => 1000,
            ])
            ->assertCreated();

        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/budgets?month=11&year=2026')
            ->assertOk()
            ->assertJsonPath('data.budgets.0.spent', 500);
    }

    public function test_status_boundaries_are_79_80_and_100_percent(): void
    {
        $user = User::factory()->create();
        $wallet = Wallet::factory()->create(['user_id' => $user->id]);
        $categories = Category::factory()->count(3)->default()->create([
            'type' => 'pengeluaran',
        ]);
        $amounts = [790, 800, 1000];

        foreach ($categories as $index => $category) {
            $this->createTransaction(
                $user,
                $wallet,
                $category,
                'pengeluaran',
                $amounts[$index],
                '2026-12-15',
            );

            $this->withToken($this->createToken($user))
                ->postJson('/api/v1/budgets', [
                    'category_id' => $category->id,
                    'month' => 12,
                    'year' => 2026,
                    'amount_limit' => 1000,
                ])
                ->assertCreated();
        }

        $response = $this->withToken($this->createToken($user))
            ->getJson('/api/v1/budgets?month=12&year=2026')
            ->assertOk();

        $budgets = collect($response->json('data.budgets'))
            ->keyBy('category_id');

        $this->assertSame(
            'aman',
            $budgets[$categories[0]->id]['status'],
        );
        $this->assertSame(
            'peringatan',
            $budgets[$categories[1]->id]['status'],
        );
        $this->assertSame(
            'terlampaui',
            $budgets[$categories[2]->id]['status'],
        );
        $this->assertEquals(
            79.0,
            $budgets[$categories[0]->id]['percentage'],
        );
        $this->assertEquals(
            80.0,
            $budgets[$categories[1]->id]['percentage'],
        );
        $this->assertEquals(
            100.0,
            $budgets[$categories[2]->id]['percentage'],
        );
    }

    public function test_budget_validation_and_auth_are_enforced(): void
    {
        $user = User::factory()->create();

        $requests = [
            fn () => $this->getJson('/api/v1/budgets'),
            fn () => $this->postJson('/api/v1/budgets', []),
            fn () => $this->putJson('/api/v1/budgets/1', []),
            fn () => $this->deleteJson('/api/v1/budgets/1'),
        ];

        foreach ($requests as $request) {
            $request()
                ->assertUnauthorized()
                ->assertJson([
                    'success' => false,
                    'message' => 'Autentikasi diperlukan.',
                ]);
        }

        $this->withToken($this->createToken($user))
            ->postJson('/api/v1/budgets', [
                'category_id' => 999999,
                'month' => 13,
                'year' => 1999,
                'amount_limit' => 0,
            ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors([
                'month',
                'year',
                'amount_limit',
            ]);

        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/budgets?month=13&year=2026')
            ->assertUnprocessable();

        $category = Category::factory()->default()->create([
            'type' => 'pengeluaran',
        ]);
        $budget = $user->budgets()->create([
            'category_id' => $category->id,
            'month' => 12,
            'year' => 2026,
            'amount_limit' => 1000,
        ]);

        $this->withToken($this->createToken($user))
            ->putJson("/api/v1/budgets/{$budget->id}", [
                'amount_limit' => 0,
            ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['amount_limit']);
    }

    public function test_another_users_budget_returns_404(): void
    {
        $role = Role::factory()->pengguna()->create();
        $user = User::factory()->create(['role_id' => $role->id]);
        $otherUser = User::factory()->create(['role_id' => $role->id]);
        $category = Category::factory()->default()->create([
            'type' => 'pengeluaran',
        ]);
        $otherBudget = $otherUser->budgets()->create([
            'category_id' => $category->id,
            'month' => 12,
            'year' => 2026,
            'amount_limit' => 1000,
        ]);

        $this->withToken($this->createToken($user))
            ->putJson("/api/v1/budgets/{$otherBudget->id}", [
                'amount_limit' => 2000,
            ])
            ->assertNotFound();

        $this->withToken($this->createToken($user))
            ->deleteJson("/api/v1/budgets/{$otherBudget->id}")
            ->assertNotFound();

        $this->assertDatabaseHas('budgets', [
            'id' => $otherBudget->id,
            'amount_limit' => 1000,
        ]);
    }

    private function createTransaction(
        User $user,
        Wallet $wallet,
        Category $category,
        string $type,
        float $amount,
        string $date,
    ): void {
        Transaction::factory()->create([
            'user_id' => $user->id,
            'wallet_id' => $wallet->id,
            'category_id' => $category->id,
            'type' => $type,
            'amount' => $amount,
            'transaction_date' => $date,
        ]);
    }

    private function createToken(User $user): string
    {
        return $user->createToken('budget-test')->plainTextToken;
    }
}
