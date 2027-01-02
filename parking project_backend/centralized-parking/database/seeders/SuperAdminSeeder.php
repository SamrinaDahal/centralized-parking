<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use App\Models\User;
use Illuminate\Support\Facades\Hash;

class SuperAdminSeeder extends Seeder
{
    public function run(): void
    {
        User::updateOrCreate(
            ['email' => 'admin@parking.com'],
            [
                'name' => 'Super Admin',
                'password' => Hash::make('Admin@Parking2026'),
                'role' => 'super_admin',
            ]
        );
    }
}
