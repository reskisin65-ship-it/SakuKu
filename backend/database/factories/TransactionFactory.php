<?php

namespace Database\Factories;

use App\Models\Category;
use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Str;

/**
 * @extends Factory<Transaction>
 */
class TransactionFactory extends Factory
{
    protected $model = Transaction::class;

    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'wallet_id' => Wallet::factory(),
            'category_id' => Category::factory(),
            'type' => fake()->randomElement([
                'pendapatan',
                'pengeluaran',
                'transfer_masuk',
                'transfer_keluar',
            ]),
            'amount' => fake()->randomFloat(2, 0.01, 1000000),
            'transaction_date' => now(),
            'note' => fake()->optional()->sentence(),
            'receipt_path' => null,
            'client_uuid' => Str::uuid()->toString(),
            'transfer_group_id' => null,
        ];
    }
}
