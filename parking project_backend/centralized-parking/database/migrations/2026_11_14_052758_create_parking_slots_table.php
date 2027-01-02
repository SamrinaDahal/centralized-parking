
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('parking_slots', function (Blueprint $table) {
            $table->id();

            $table->foreignId('parking_location_id')
                  ->constrained('parking_locations')
                  ->cascadeOnDelete();

            $table->string('slot_number');
            
            $table->enum('vehicle_type', [
                'car',
                'bike',
                'scooter'
            ]);

            $table->decimal('price_per_hour', 10, 2);

            $table->enum('status', [
                'available',
                'occupied',
                'reserved',
                'maintenance'
            ])->default('available');

            $table->timestamps();

            $table->unique([
                'parking_location_id',
                'slot_number'
            ]);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('parking_slots');
    }
};
