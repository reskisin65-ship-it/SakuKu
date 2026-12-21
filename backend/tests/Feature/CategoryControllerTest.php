<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CategoryControllerTest extends TestCase
{
    use RefreshDatabase;

    public function test_lists_default_and_personal_expense_categories(): void
    {
        $user = User::factory()->create();
        $default = Category::factory()->default()->create([
            'name' => 'Makan',
            'type' => 'pengeluaran',
        ]);
        $personal = Category::factory()->personal()->create([
            'user_id' => $user->id,
            'name' => 'Hobi',
            'type' => 'pengeluaran',
        ]);
        Category::factory()->default()->create([
            'name' => 'Gaji',
            'type' => 'pendapatan',
        ]);
        Category::factory()->create([
            'name' => 'Arsip',
            'type' => 'pengeluaran',
            'is_archived' => true,
        ]);

        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/categories?type=pengeluaran')
            ->assertOk()
            ->assertJsonCount(2, 'data.categories')
            ->assertJsonPath('data.categories.0.id', $personal->id)
            ->assertJsonPath('data.categories.1.id', $default->id);
    }

    public function test_other_users_personal_categories_are_not_listed(): void
    {
        $role = Role::factory()->pengguna()->create();
        $user = User::factory()->create(['role_id' => $role->id]);
        $otherUser = User::factory()->create(['role_id' => $role->id]);
        Category::factory()->personal()->create([
            'user_id' => $otherUser->id,
            'name' => 'Rahasia',
            'type' => 'pengeluaran',
        ]);

        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/categories?type=pengeluaran')
            ->assertOk()
            ->assertJsonCount(0, 'data.categories');
    }

    public function test_category_filter_validation_and_auth_are_enforced(): void
    {
        $this->getJson('/api/v1/categories?type=pengeluaran')
            ->assertUnauthorized();

        $user = User::factory()->create();
        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/categories?type=invalid')
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['type']);
    }

    private function createToken(User $user): string
    {
        return $user->createToken('category-test')->plainTextToken;
    }
}
