<?php

namespace Database\Seeders;

use App\Models\Role;
use Illuminate\Database\Seeder;

class RoleSeeder extends Seeder
{
    public function run(): void
    {
        foreach (['admin', 'pengguna'] as $name) {
            Role::query()->updateOrCreate(['name' => $name]);
        }
    }
}
