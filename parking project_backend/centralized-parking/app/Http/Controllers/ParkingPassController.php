<?php

namespace App\Http\Controllers;

use App\Models\Booking;

class ParkingPassController extends Controller
{
    // Display customer's digital parking pass
    public function show($bookingId)
    {
        abort_unless(auth()->user()->role === 'customer', 403);

        $booking = Booking::where('user_id', auth()->id())
            ->with([
                'user',
                'parkingSlot.parkingLocation'
            ])
            ->findOrFail($bookingId);

        // Only confirmed bookings can have a parking pass
        if ($booking->status !== 'confirmed') {
            return redirect('/customer/bookings')
                ->with('error', 'A parking pass is available only for confirmed bookings.');
        }

        return view('customer.passes.show', compact('booking'));
    }
}
