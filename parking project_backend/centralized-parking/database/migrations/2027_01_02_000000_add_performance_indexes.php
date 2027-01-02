<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    private array $indexes = [
        'bookings' => [
            ['parking_slot_id', 'status', 'booking_date'], // overlap check, operator lists
            ['user_id', 'created_at'],                     // "my bookings"
            ['status'],                                    // dashboard counts
            ['created_at'],                                // latest-first paging
        ],
        'payments' => [
            ['status', 'created_at', 'amount'],            // API revenue totals and list
            ['status', 'paid_at', 'amount'],               // web revenue totals
            ['created_at'],                                // latest-first paging
        ],
        'users' => [['role', 'created_at']],
        'parking_locations' => [['status', 'created_at']],
    ];

    public function up(): void
    {
        foreach ($this->indexes as $name => $indexes) {
            Schema::table($name, function (Blueprint $table) use ($indexes) {
                foreach ($indexes as $columns) {
                    $table->index($columns);
                }
            });
        }
    }

    public function down(): void
    {
        // MySQL drops its automatic foreign-key index once a composite index
        // covers the column, so put one back before removing the composite.
        Schema::table('bookings', function (Blueprint $table) {
            $table->index('parking_slot_id');
            $table->index('user_id');
        });

        foreach ($this->indexes as $name => $indexes) {
            Schema::table($name, function (Blueprint $table) use ($indexes) {
                foreach ($indexes as $columns) {
                    $table->dropIndex($table->getTable().'_'.implode('_', $columns).'_index');
                }
            });
        }
    }
};
