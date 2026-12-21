<?php

namespace Database\Factories;

use App\Models\User;
use App\Models\Wallet;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Wallet>
 */
class WalletFactory extends Factory
{
    protected $model = Wallet::class;

    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'name' => fake()->words(2, true),
            'type' => fake()->randomElement(['tunai', 'bank', 'e_wallet']),
            'initial_balance' => fake()->randomFloat(2, 0, 1000000),
            'icon' => null,
            'color' => fake()->hexColor(),
            'is_archived' => false,
        ];
    }
}
