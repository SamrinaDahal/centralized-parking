
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('parking_location_user', function (Blueprint $table) {
            $table->foreignId('parking_location_id')
                ->after('id')
                ->constrained('parking_locations')
                ->cascadeOnDelete();

            $table->foreignId('user_id')
                ->after('parking_location_id')
                ->constrained('users')
                ->cascadeOnDelete();

            $table->unique(['parking_location_id', 'user_id']);
        });
    }

    public function down(): void
    {
        Schema::table('parking_location_user', function (Blueprint $table) {
            $table->dropForeign(['parking_location_id']);
            $table->dropForeign(['user_id']);
            $table->dropUnique(['parking_location_id', 'user_id']);
            $table->dropColumn(['parking_location_id', 'user_id']);
        });
    }
};
