<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminCategoryControllerTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_create_update_and_delete_default_category(): void
    {
        $admin = User::factory()->admin()->create();

        $response = $this->withToken($this->createToken($admin))
            ->postJson('/api/v1/admin/categories', [
                'name' => 'Olahraga',
                'type' => 'pengeluaran',
                'icon' => 'sports',
                'color' => '#F25C84',
            ])
            ->assertOk()
            ->assertJsonPath('data.name', 'Olahraga')
            ->assertJsonPath('data.is_default', true)
            ->assertJsonPath('data.icon', 'sports');

        $id = $response->json('data.id');

        $this->withToken($this->createToken($admin))
            ->putJson("/api/v1/admin/categories/{$id}", [
                'name' => 'Olahraga dan Hobi',
                'icon' => 'fitness',
                'color' => '#237463',
            ])
            ->assertOk()
            ->assertJsonPath('data.name', 'Olahraga dan Hobi')
            ->assertJsonPath('data.type', 'pengeluaran');

        $this->withToken($this->createToken($admin))
            ->getJson('/api/v1/admin/categories?type=pengeluaran')
            ->assertOk()
            ->assertJsonCount(1, 'data.categories');

        $this->withToken($this->createToken($admin))
            ->deleteJson("/api/v1/admin/categories/{$id}")
            ->assertOk();

        $this->assertDatabaseMissing('categories', ['id' => $id]);
    }

    public function test_regular_user_cannot_manage_default_categories(): void
    {
        $user = User::factory()->create();
        $default = Category::factory()->default()->create();

        $this->withToken($this->createToken($user))
            ->postJson('/api/v1/admin/categories', [
                'name' => 'Baru',
                'type' => 'pengeluaran',
            ])
            ->assertForbidden();

        $this->withToken($this->createToken($user))
            ->putJson("/api/v1/admin/categories/{$default->id}", ['name' => 'Diubah'])
            ->assertForbidden();

        $this->withToken($this->createToken($user))
            ->deleteJson("/api/v1/admin/categories/{$default->id}")
            ->assertForbidden();
    }

    public function test_duplicate_default_category_name_is_rejected(): void
    {
        $admin = User::factory()->admin()->create();
        Category::factory()->default()->create([
            'name' => 'Belanja',
            'type' => 'pengeluaran',
        ]);

        $this->withToken($this->createToken($admin))
            ->postJson('/api/v1/admin/categories', [
                'name' => 'Belanja',
                'type' => 'pengeluaran',
            ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['name']);
    }

    public function test_used_default_category_is_archived_not_deleted(): void
    {
        $admin = User::factory()->admin()->create();
        $default = Category::factory()->default()->create(['type' => 'pengeluaran']);
        Transaction::factory()->create([
            'user_id' => $admin->id,
            'wallet_id' => Wallet::factory()->create(['user_id' => $admin->id])->id,
            'category_id' => $default->id,
            'type' => 'pengeluaran',
        ]);

        $this->withToken($this->createToken($admin))
            ->deleteJson("/api/v1/admin/categories/{$default->id}")
            ->assertOk();

        $this->assertDatabaseHas('categories', [
            'id' => $default->id,
            'is_archived' => true,
        ]);

        // Kategori terarsip tidak lagi ditawarkan ke pengguna
        $this->withToken($this->createToken($admin))
            ->getJson('/api/v1/categories?type=pengeluaran')
            ->assertOk()
            ->assertJsonCount(0, 'data.categories');

        // Admin bisa mengaktifkannya kembali
        $this->withToken($this->createToken($admin))
            ->putJson("/api/v1/admin/categories/{$default->id}", [
                'name' => $default->name,
                'is_archived' => false,
            ])
            ->assertOk()
            ->assertJsonPath('data.is_archived', false);
    }

    private function createToken(User $user): string
    {
        return $user->createToken('admin-category-test')->plainTextToken;
    }
}
