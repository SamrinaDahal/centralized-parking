<?php

namespace App\Http\Controllers;

use App\Models\Booking;
use App\Models\ParkingLocation;
use App\Models\ParkingSlot;
use Illuminate\Http\Request;
use Carbon\Carbon;

class BookingController extends Controller
{
    // Show available parking locations and slots
    public function search()
    {
        abort_unless(auth()->user()->role === 'customer', 403);

        $locations = ParkingLocation::where('status', 'approved')
            ->with(['parkingSlots' => function ($query) {
                $query->where('status', 'available')
                    ->orderBy('slot_number');
            }])
            ->orderBy('name')
            ->get();

        return view('customer.bookings.search', compact('locations'));
    }

    // Show booking form
    public function create($slotId)
    {
        abort_unless(auth()->user()->role === 'customer', 403);

        $slot = ParkingSlot::where('status', 'available')
            ->whereHas('parkingLocation', function ($query) {
                $query->where('status', 'approved');
            })
            ->findOrFail($slotId);

        return view('customer.bookings.create', compact('slot'));
    }

    // Store a new booking
    public function store(Request $request, $slotId)
    {
        abort_unless(auth()->user()->role === 'customer', 403);

        $validated = $request->validate([
            'vehicle_number' => 'required|string|max:30',
            'booking_date' => 'required|date|after_or_equal:today',
            'start_time' => 'required|date_format:H:i',
            'duration_hours' => 'required|numeric|min:1|max:24',
        ]);

        $slot = ParkingSlot::where('status', 'available')
            ->whereHas('parkingLocation', function ($query) {
                $query->where('status', 'approved');
            })
            ->findOrFail($slotId);

        $start = Carbon::parse(
            $validated['booking_date'] . ' ' . $validated['start_time']
        );

        if ($start->isPast()) {
            return back()->withInput()->withErrors([
                'start_time' => 'Please select a future booking time.'
            ]);
        }

        $booking = Booking::createIfFree(
            $slot,
            auth()->id(),
            $start,
            (float) $validated['duration_hours'],
            $validated['vehicle_number']
        );

        if (!$booking) {
            return back()->withInput()->withErrors([
                'booking_date' => 'This parking slot is already booked for the selected time.'
            ]);
        }

        return redirect('/customer/bookings')
            ->with('success', 'Parking booked successfully!');
    }

    // Display customer's bookings
    public function myBookings()
    {
        abort_unless(auth()->user()->role === 'customer', 403);

        $bookings = Booking::where('user_id', auth()->id())
            ->with(['parkingSlot.parkingLocation', 'payment'])
            ->latest()
            ->get();

        return view('customer.bookings.index', compact('bookings'));
    }

    // Cancel a booking
    public function cancel($bookingId)
    {
        abort_unless(auth()->user()->role === 'customer', 403);

        $booking = Booking::where('user_id', auth()->id())
            ->with('payment')
            ->findOrFail($bookingId);

        if (!in_array($booking->status, ['pending', 'confirmed'])) {
            return back()->with('error', 'This booking cannot be cancelled.');
        }

        $bookingDateTime = Carbon::parse(
            $booking->booking_date->format('Y-m-d') . ' ' . $booking->start_time
        );

        if ($bookingDateTime->isPast()) {
            return back()->with('error', 'You cannot cancel a booking after its start time.');
        }

        $booking->update([
            'status' => 'cancelled',
        ]);

        // Mark successful demo payment as refunded
        if ($booking->payment && $booking->payment->status === 'successful') {
            $booking->payment->update([
                'status' => 'refunded',
            ]);
        }

        return redirect('/customer/bookings')
            ->with('success', 'Booking cancelled successfully!');
    }
}
