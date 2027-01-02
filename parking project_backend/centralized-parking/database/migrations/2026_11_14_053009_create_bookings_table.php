
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('bookings', function (Blueprint $table) {
            $table->id();

            $table->string('booking_code')->unique();

            $table->foreignId('user_id')
                  ->constrained('users')
                  ->cascadeOnDelete();

            $table->foreignId('parking_slot_id')
                  ->constrained('parking_slots')
                  ->cascadeOnDelete();

            $table->string('vehicle_number');
            
            $table->enum('vehicle_type', [
                'car',
                'bike',
                'scooter'
            ]);

            $table->date('booking_date');
            $table->dateTime('start_time');
            $table->dateTime('end_time');

            $table->decimal('duration_hours', 8, 2);
            $table->decimal('price_per_hour', 10, 2);
            $table->decimal('total_amount', 10, 2);

            $table->enum('status', [
                'pending',
                'confirmed',
                'cancelled',
                'completed'
            ])->default('pending');

            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('bookings');
    }
};
