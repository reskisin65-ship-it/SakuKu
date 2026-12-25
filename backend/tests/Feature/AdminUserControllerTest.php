<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminUserControllerTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_list_users_and_see_statistics(): void
    {
        $admin = User::factory()->admin()->create(['name' => 'Admin SakuKu']);
        $user = User::factory()->create(['name' => 'Pengguna Satu']);
        $inactive = User::factory()->create([
            'name' => 'Pengguna Dua',
            'role_id' => $user->role_id,
            'is_active' => false,
        ]);

        $wallet = Wallet::factory()->create(['user_id' => $user->id]);
        $category = Category::factory()->create([
            'user_id' => null, 'name' => 'Gaji', 'type' => 'pendapatan', 'is_default' => true,
        ]);
        Transaction::factory()->create([
            'user_id' => $user->id,
            'wallet_id' => $wallet->id,
            'category_id' => $category->id,
            'type' => 'pendapatan',
            'amount' => 1000000,
            'transaction_date' => now(),
        ]);

        $this->withToken($this->createToken($admin))
            ->getJson('/api/v1/admin/users')
            ->assertOk()
            ->assertJsonCount(3, 'data.users')
            ->assertJsonFragment([
                'name' => 'Pengguna Satu',
                'role' => 'pengguna',
                'is_active' => true,
                'transactions_count' => 1,
            ])
            ->assertJsonFragment([
                'name' => 'Pengguna Dua',
                'is_active' => false,
            ]);

        $this->withToken($this->createToken($admin))
            ->getJson('/api/v1/admin/statistics')
            ->assertOk()
            ->assertJsonPath('data.total_users', 3)
            ->assertJsonPath('data.active_users', 2)
            ->assertJsonPath('data.inactive_users', 1)
            ->assertJsonPath('data.total_transactions', 1)
            ->assertJsonPath('data.transactions_this_month', 1)
            ->assertJsonPath('data.total_wallets', 1);

        $this->assertNotNull($inactive);
    }

    public function test_admin_can_deactivate_and_reactivate_user(): void
    {
        $admin = User::factory()->admin()->create();
        $user = User::factory()->create();

        $this->withToken($this->createToken($admin))
            ->putJson("/api/v1/admin/users/{$user->id}", ['is_active' => false])
            ->assertOk()
            ->assertJsonPath('data.is_active', false);

        // Pengguna nonaktif tidak bisa mengakses API.
        $this->app['auth']->forgetGuards();
        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/me')
            ->assertForbidden();

        $this->app['auth']->forgetGuards();
        $this->withToken($this->createToken($admin))
            ->putJson("/api/v1/admin/users/{$user->id}", ['is_active' => true])
            ->assertOk()
            ->assertJsonPath('data.is_active', true);

        $this->app['auth']->forgetGuards();
        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/me')
            ->assertOk();
    }

    public function test_admin_cannot_deactivate_own_account(): void
    {
        $admin = User::factory()->admin()->create();

        $this->withToken($this->createToken($admin))
            ->putJson("/api/v1/admin/users/{$admin->id}", ['is_active' => false])
            ->assertUnprocessable();

        $this->assertTrue($admin->fresh()->is_active);
    }

    public function test_regular_user_cannot_access_admin_user_endpoints(): void
    {
        $user = User::factory()->create();
        $other = User::factory()->create(['role_id' => $user->role_id]);

        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/admin/users')
            ->assertForbidden();

        $this->withToken($this->createToken($user))
            ->putJson("/api/v1/admin/users/{$other->id}", ['is_active' => false])
            ->assertForbidden();

        $this->withToken($this->createToken($user))
            ->getJson('/api/v1/admin/statistics')
            ->assertForbidden();
    }

    private function createToken(User $user): string
    {
        return $user->createToken('admin-user-test')->plainTextToken;
    }
}
