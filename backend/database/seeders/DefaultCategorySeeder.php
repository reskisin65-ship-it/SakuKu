<?php

namespace Database\Seeders;

use App\Models\Category;
use Illuminate\Database\Seeder;

class DefaultCategorySeeder extends Seeder
{
    public function run(): void
    {
        $categories = [
            'pendapatan' => ['Gaji', 'Uang Saku', 'Bonus', 'Penjualan', 'Lainnya'],
            'pengeluaran' => [
                'Makan dan Minum',
                'Transportasi',
                'Belanja',
                'Tagihan',
                'Kesehatan',
                'Pendidikan',
                'Hiburan',
                'Lainnya',
            ],
        ];

        foreach ($categories as $type => $names) {
            foreach ($names as $name) {
                Category::query()->updateOrCreate([
                    'user_id' => null,
                    'name' => $name,
                    'type' => $type,
                    'is_default' => true,
                ], [
                    'is_archived' => false,
                ]);
            }
        }
    }
}
