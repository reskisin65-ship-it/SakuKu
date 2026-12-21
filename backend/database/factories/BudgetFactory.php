<?php

namespace Database\Factories;

use App\Models\Budget;
use App\Models\Category;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Budget>
 */
class BudgetFactory extends Factory
{
    protected $model = Budget::class;

    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'category_id' => Category::factory(),
            'month' => fake()->numberBetween(1, 12),
            'year' => fake()->numberBetween(2025, 2035),
            'amount_limit' => fake()->randomFloat(2, 0.01, 1000000),
        ];
    }
}
