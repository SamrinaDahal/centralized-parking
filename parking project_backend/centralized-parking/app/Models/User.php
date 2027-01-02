<?php

namespace App\Models;

use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    use HasApiTokens, HasFactory, Notifiable;

    protected $fillable = [
        'name',
        'email',
        'password',
        'role',
    ];

    protected $hidden = [
        'password',
        'remember_token',
    ];

    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
        ];
    }

    // Parking locations created by this user
    public function parkingLocations(): HasMany
    {
        return $this->hasMany(ParkingLocation::class, 'created_by');
    }

    // Bookings made by this user
    public function bookings(): HasMany
    {
        return $this->hasMany(Booking::class);
    }

    // Parking locations assigned to this operator
    public function assignedParkingLocations(): BelongsToMany
    {
        return $this->belongsToMany(
            ParkingLocation::class,
            'parking_location_user'
        )->withTimestamps();
    }
}
