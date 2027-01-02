<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class Booking extends Model
{
    protected $fillable = [
        'booking_code',
        'user_id',
        'parking_slot_id',
        'vehicle_number',
        'vehicle_type',
        'booking_date',
        'start_time',
        'end_time',
        'duration_hours',
        'price_per_hour',
        'total_amount',
        'status',
    ];

    protected function casts(): array
    {
        return [
            'booking_date' => 'date',
            'duration_hours' => 'decimal:2',
            'price_per_hour' => 'decimal:2',
            'total_amount' => 'decimal:2',
        ];
    }

    // Bookings for any slot in the given locations
    public function scopeForLocations(Builder $query, $locationIds): void
    {
        $query->whereIn('parking_slot_id', ParkingSlot::select('id')->whereIn('parking_location_id', $locationIds));
    }

    /**
     * Create a confirmed booking, or return null if the time is already taken.
     * The slot row is locked so simultaneous requests are checked one at a time.
     */
    public static function createIfFree(ParkingSlot $slot, int $userId, Carbon|\Carbon\Carbon $start, float $hours, string $vehicleNumber): ?self
    {
        $end = $start->copy()->addMinutes((int) round($hours * 60));
        $day = $start->copy()->startOfDay();

        return DB::transaction(function () use ($slot, $userId, $start, $end, $day, $hours, $vehicleNumber) {
            ParkingSlot::whereKey($slot->id)->lockForUpdate()->first();

            $overlap = self::where('parking_slot_id', $slot->id)
                ->whereIn('status', ['pending', 'confirmed'])
                // A range instead of DATE(booking_date), so the index is used
                ->where('booking_date', '>=', $day->toDateString())
                ->where('booking_date', '<', $day->copy()->addDay()->toDateString())
                ->where('start_time', '<', $end->format('H:i:s'))
                ->where('end_time', '>', $start->format('H:i:s'))
                ->exists();

            if ($overlap) {
                return null;
            }

            $price = (float) $slot->price_per_hour;

            return self::create([
                'booking_code' => 'PKG-' . now()->format('Ymd') . '-' . strtoupper(Str::random(6)),
                'user_id' => $userId,
                'parking_slot_id' => $slot->id,
                'vehicle_number' => $vehicleNumber,
                'vehicle_type' => $slot->vehicle_type,
                'booking_date' => $day->toDateString(),
                'start_time' => $start->format('H:i:s'),
                'end_time' => $end->format('H:i:s'),
                'duration_hours' => $hours,
                'price_per_hour' => $price,
                'total_amount' => $hours * $price,
                'status' => 'confirmed',
            ]);
        }, 3);
    }

    // Booking belongs to a customer
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    // Booking belongs to a parking slot
    public function parkingSlot(): BelongsTo
    {
        return $this->belongsTo(ParkingSlot::class);
    }

    // Booking has one payment
    public function payment(): HasOne
    {
        return $this->hasOne(Payment::class);
    }
}
