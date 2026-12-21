<?php

namespace Tests\Feature;

use App\Models\Budget;
use App\Models\Category;
use App\Models\DeviceToken;
use App\Models\Role;
use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class DatabaseSchemaTest extends TestCase
{
    use RefreshDatabase;

    public function test_seeders_create_the_required_roles_and_default_categories(): void
    {
        $this->seed(DatabaseSeeder::class);

        $this->assertDatabaseCount('roles', 2);
        $this->assertDatabaseCount('categories', 13);
        $this->assertSame(5, DB::table('categories')->where([
            'type' => 'pendapatan',
            'user_id' => null,
            'is_default' => true,
        ])->count());
        $this->assertSame(8, DB::table('categories')->where([
            'type' => 'pengeluaran',
            'user_id' => null,
            'is_default' => true,
        ])->count());
    }

    public function test_seeders_are_idempotent(): void
    {
        $this->seed(DatabaseSeeder::class);
        $this->seed(DatabaseSeeder::class);

        $this->assertDatabaseCount('roles', 2);
        $this->assertDatabaseCount('categories', 13);
    }

    public function test_role_name_must_be_unique(): void
    {
        Role::factory()->create(['name' => 'admin']);

        $this->assertUniqueConstraint(fn () => Role::factory()->create(['name' => 'admin']));
    }

    public function test_user_firebase_uid_must_be_unique(): void
    {
        User::factory()->create([
            'firebase_uid' => 'firebase-uid',
            'email' => 'first@example.com',
        ]);

        $this->assertUniqueConstraint(fn () => User::factory()->create([
            'firebase_uid' => 'firebase-uid',
            'email' => 'second@example.com',
        ]));
    }

    public function test_user_email_must_be_unique(): void
    {
        User::factory()->create([
            'firebase_uid' => 'firebase-uid-1',
            'email' => 'same@example.com',
        ]);

        $this->assertUniqueConstraint(fn () => User::factory()->create([
            'firebase_uid' => 'firebase-uid-2',
            'email' => 'same@example.com',
        ]));
    }

    public function test_transaction_user_and_client_uuid_must_be_unique(): void
    {
        $user = User::factory()->create();
        $wallet = Wallet::factory()->create(['user_id' => $user->id]);
        $category = Category::factory()->create(['user_id' => $user->id]);

        Transaction::factory()->create([
            'user_id' => $user->id,
            'wallet_id' => $wallet->id,
            'category_id' => $category->id,
            'client_uuid' => 'client-uuid',
        ]);

        $this->assertUniqueConstraint(fn () => Transaction::factory()->create([
            'user_id' => $user->id,
            'wallet_id' => $wallet->id,
            'category_id' => $category->id,
            'client_uuid' => 'client-uuid',
        ]));
    }

    public function test_budget_period_must_be_unique(): void
    {
        $user = User::factory()->create();
        $category = Category::factory()->create(['user_id' => $user->id]);

        Budget::factory()->create([
            'user_id' => $user->id,
            'category_id' => $category->id,
            'month' => 12,
            'year' => 2026,
        ]);

        $this->assertUniqueConstraint(fn () => Budget::factory()->create([
            'user_id' => $user->id,
            'category_id' => $category->id,
            'month' => 12,
            'year' => 2026,
        ]));
    }

    public function test_device_token_must_be_unique(): void
    {
        $user = User::factory()->create();

        DeviceToken::factory()->create([
            'user_id' => $user->id,
            'token' => 'device-token',
        ]);

        $this->assertUniqueConstraint(fn () => DeviceToken::factory()->create([
            'user_id' => $user->id,
            'token' => 'device-token',
        ]));
    }

    public function test_role_delete_is_restricted_when_a_user_uses_it(): void
    {
        $role = Role::factory()->pengguna()->create();
        User::factory()->create(['role_id' => $role->id]);

        $this->assertForeignKeyConstraint(fn () => $role->delete());
    }

    public function test_wallet_delete_is_restricted_when_a_transaction_uses_it(): void
    {
        $user = User::factory()->create();
        $wallet = Wallet::factory()->create(['user_id' => $user->id]);
        $category = Category::factory()->create(['user_id' => $user->id]);
        Transaction::factory()->create([
            'user_id' => $user->id,
            'wallet_id' => $wallet->id,
            'category_id' => $category->id,
        ]);

        $this->assertForeignKeyConstraint(fn () => $wallet->delete());
    }

    public function test_category_delete_is_restricted_when_a_transaction_uses_it(): void
    {
        $user = User::factory()->create();
        $wallet = Wallet::factory()->create(['user_id' => $user->id]);
        $category = Category::factory()->create(['user_id' => $user->id]);
        Transaction::factory()->create([
            'user_id' => $user->id,
            'wallet_id' => $wallet->id,
            'category_id' => $category->id,
        ]);

        $this->assertForeignKeyConstraint(fn () => $category->delete());
    }

    private function assertUniqueConstraint(callable $callback): void
    {
        try {
            $callback();
            self::fail('Expected a unique constraint violation.');
        } catch (QueryException) {
            self::assertTrue(true);
        }
    }

    private function assertForeignKeyConstraint(callable $callback): void
    {
        try {
            $callback();
            self::fail('Expected a foreign key constraint violation.');
        } catch (QueryException) {
            self::assertTrue(true);
        }
    }
}
