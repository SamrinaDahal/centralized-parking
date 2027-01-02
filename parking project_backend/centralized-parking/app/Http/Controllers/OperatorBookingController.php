<?php

namespace App\Http\Controllers;

use App\Models\Booking;
use App\Models\ParkingLocation;

class OperatorBookingController extends Controller
{
    // Display bookings for assigned parking locations
    public function index()
    {
        abort_unless(auth()->user()->role === 'operator', 403);

        $locationIds = auth()->user()
            ->assignedParkingLocations()
            ->pluck('parking_locations.id');

        $bookings = Booking::with([
                'user',
                'parkingSlot.parkingLocation'
            ])
            ->whereHas('parkingSlot', function ($query) use ($locationIds) {
                $query->whereIn('parking_location_id', $locationIds);
            })
            ->latest()
            ->get();

        return view('operator.bookings.index', compact('bookings'));
    }
}
