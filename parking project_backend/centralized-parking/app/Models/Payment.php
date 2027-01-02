<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Payment extends Model
{
    protected $fillable = [
        'booking_id',
        'amount',
        'payment_method',
        'transaction_id',
        'status',
        'paid_at',
    ];

    protected function casts(): array
    {
        return [
            'paid_at' => 'datetime',
            'amount' => 'decimal:2',
        ];
    }

    // Payments for bookings in the given locations
    public function scopeForLocations(Builder $query, $locationIds): void
    {
        $query->whereIn('booking_id', Booking::select('id')->forLocations($locationIds));
    }

    /**
     * Today, this month and all-time sums of the filtered payments, in one query.
     * Returns [today, month, total].
     */
    public static function revenueTotals(Builder $query, string $dateColumn = 'created_at'): array
    {
        $today = today();
        $month = now()->startOfMonth();
        $range = "SUM(CASE WHEN {$dateColumn} >= ? AND {$dateColumn} < ? THEN amount END)";

        $row = (clone $query)->toBase()->selectRaw(
            "{$range} AS today_sum, {$range} AS month_sum, SUM(amount) AS total_sum",
            [$today, $today->copy()->addDay(), $month, $month->copy()->addMonth()]
        )->first();

        return [$row->today_sum ?? 0, $row->month_sum ?? 0, $row->total_sum ?? 0];
    }

    public function booking(): BelongsTo
    {
        return $this->belongsTo(Booking::class);
    }
}
