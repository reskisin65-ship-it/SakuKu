<?php

namespace Tests\Feature;

use App\Models\Budget;
use App\Models\Category;
use App\Models\DeviceToken;
use App\Models\Role;
use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ModelRelationsTest extends TestCase
{
    use RefreshDatabase;

    public function test_core_model_relations_are_connected(): void
    {
        $role = Role::factory()->pengguna()->create();
        $user = User::factory()->create(['role_id' => $role->id]);
        $wallet = Wallet::factory()->create(['user_id' => $user->id]);
        $category = Category::factory()->personal()->create([
            'user_id' => $user->id,
            'type' => 'pengeluaran',
        ]);
        $transaction = Transaction::factory()->create([
            'user_id' => $user->id,
            'wallet_id' => $wallet->id,
            'category_id' => $category->id,
        ]);
        $budget = Budget::factory()->create([
            'user_id' => $user->id,
            'category_id' => $category->id,
        ]);
        $deviceToken = DeviceToken::factory()->create(['user_id' => $user->id]);

        $this->assertTrue($role->users()->whereKey($user->id)->exists());
        $this->assertTrue($user->role->is($role));
        $this->assertTrue($user->wallets()->whereKey($wallet->id)->exists());
        $this->assertTrue($user->categories()->whereKey($category->id)->exists());
        $this->assertTrue($user->transactions()->whereKey($transaction->id)->exists());
        $this->assertTrue($user->budgets()->whereKey($budget->id)->exists());
        $this->assertTrue($user->deviceTokens()->whereKey($deviceToken->id)->exists());

        $this->assertTrue($wallet->user->is($user));
        $this->assertTrue($wallet->transactions()->whereKey($transaction->id)->exists());
        $this->assertTrue($category->user->is($user));
        $this->assertTrue($category->transactions()->whereKey($transaction->id)->exists());
        $this->assertTrue($category->budgets()->whereKey($budget->id)->exists());

        $this->assertTrue($transaction->user->is($user));
        $this->assertTrue($transaction->wallet->is($wallet));
        $this->assertTrue($transaction->category->is($category));
        $this->assertTrue($budget->user->is($user));
        $this->assertTrue($budget->category->is($category));
        $this->assertTrue($deviceToken->user->is($user));
    }
}
