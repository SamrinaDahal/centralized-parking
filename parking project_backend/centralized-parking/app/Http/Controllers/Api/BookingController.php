<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Booking;
use App\Models\ParkingSlot;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Carbon\Carbon;

class BookingController extends Controller
{
    // Create a new parking booking
    public function store(Request $request, $slotId)
    {
        if ($request->user()->role !== 'customer') {
            return response()->json([
                'success' => false,
                'message' => 'Only customers can book parking slots.'
            ], 403);
        }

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
            ->find($slotId);

        if (!$slot) {
            return response()->json([
                'success' => false,
                'message' => 'Parking slot not found or unavailable.'
            ], 404);
        }

        $start = Carbon::parse(
            $validated['booking_date'] . ' ' . $validated['start_time']
        );

        if ($start->isPast()) {
            return response()->json([
                'success' => false,
                'message' => 'Please select a future booking time.'
            ], 422);
        }

        $booking = Booking::createIfFree(
            $slot,
            $request->user()->id,
            $start,
            (float) $validated['duration_hours'],
            $validated['vehicle_number']
        );

        if (!$booking) {
            return response()->json([
                'success' => false,
                'message' => 'This parking slot is already booked for the selected time.'
            ], 409);
        }

        $booking->load('parkingSlot.parkingLocation');

        return response()->json([
            'success' => true,
            'message' => 'Parking booked successfully!',
            'booking' => $booking
        ], 201);
    }

    // View customer's booking history
    public function myBookings(Request $request)
    {
        if ($request->user()->role !== 'customer') {
            return response()->json([
                'success' => false,
                'message' => 'Only customers can view booking history.'
            ], 403);
        }

        $bookings = Booking::where('user_id', $request->user()->id)
            ->with(['parkingSlot.parkingLocation', 'payment'])
            ->latest()
            ->get();

        return response()->json([
            'success' => true,
            'bookings' => $bookings
        ]);
    }

    // Cancel customer's booking
    public function cancel(Request $request, $bookingId)
    {
        if ($request->user()->role !== 'customer') {
            return response()->json([
                'success' => false,
                'message' => 'Only customers can cancel bookings.'
            ], 403);
        }

        $booking = Booking::where('user_id', $request->user()->id)
            ->with('payment')
            ->find($bookingId);

        if (!$booking) {
            return response()->json([
                'success' => false,
                'message' => 'Booking not found.'
            ], 404);
        }

        if (!in_array($booking->status, ['pending', 'confirmed'])) {
            return response()->json([
                'success' => false,
                'message' => 'This booking cannot be cancelled.'
            ], 422);
        }

        $bookingDateTime = Carbon::parse(
            $booking->booking_date->format('Y-m-d') . ' ' . $booking->start_time
        );

        if ($bookingDateTime->isPast()) {
            return response()->json([
                'success' => false,
                'message' => 'You cannot cancel a booking after its start time.'
            ], 422);
        }

        DB::transaction(function () use ($booking) {
            $booking->update([
                'status' => 'cancelled',
            ]);

            // Refund successful demo payments
            if ($booking->payment &&
                $booking->payment->status === 'successful') {
                $booking->payment->update([
                    'status' => 'refunded',
                ]);
            }
        });

        return response()->json([
            'success' => true,
            'message' => 'Booking cancelled successfully!',
            'booking' => $booking->fresh()
        ]);
    }
}
