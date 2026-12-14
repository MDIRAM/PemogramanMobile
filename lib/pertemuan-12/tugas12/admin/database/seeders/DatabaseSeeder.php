<?php

namespace Database\Seeders;

use App\Models\Admin;
use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents;

    /**
     * Seed akun admin pertama. Aman dijalankan berulang.
     */
    public function run(): void
    {
        Admin::firstOrCreate(
            ['email' => env('ADMIN_EMAIL', 'admin@tabungku.test')],
            [
                'name' => 'Administrator',
                'password' => env('ADMIN_PASSWORD', 'admin12345'),
            ],
        );
    }
}
