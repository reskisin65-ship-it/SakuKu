<?php

namespace Database\Factories;

use App\Models\Category;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Category>
 */
class CategoryFactory extends Factory
{
    protected $model = Category::class;

    public function definition(): array
    {
        return [
            'user_id' => null,
            'name' => fake()->words(2, true),
            'type' => fake()->randomElement(['pendapatan', 'pengeluaran']),
            'icon' => null,
            'color' => fake()->hexColor(),
            'is_default' => false,
            'is_archived' => false,
        ];
    }

    public function personal(): static
    {
        return $this->state(fn (array $attributes) => [
            'user_id' => User::factory(),
            'is_default' => false,
        ]);
    }

    public function default(): static
    {
        return $this->state(fn (array $attributes) => [
            'user_id' => null,
            'is_default' => true,
        ]);
    }
}
