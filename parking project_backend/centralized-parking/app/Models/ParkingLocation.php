<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

class ParkingLocation extends Model
{
    protected $fillable = [
        'name',
        'address',
        'city',
        'contact_number',
        'description',
        'created_by',
        'status',
    ];

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }

    public function parkingSlots(): HasMany
    {
        return $this->hasMany(ParkingSlot::class);
    }

    public function operators(): BelongsToMany
    {
        return $this->belongsToMany(User::class, 'parking_location_user')
                    ->withTimestamps();
    }
}
