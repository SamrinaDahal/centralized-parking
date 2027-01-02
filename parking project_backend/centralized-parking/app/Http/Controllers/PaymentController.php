<?php

namespace App\Http\Controllers;

use App\Models\Booking;
use App\Models\Payment;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class PaymentController extends Controller
{
    // Show payment page
    public function create($bookingId)
    {
        abort_unless(auth()->user()->role === 'customer', 403);

        $booking = Booking::where('user_id', auth()->id())
            ->with('parkingSlot.parkingLocation')
            ->findOrFail($bookingId);

        $existingPayment = Payment::where('booking_id', $booking->id)
            ->where('status', 'successful')
            ->exists();

        if ($existingPayment) {
            return redirect('/customer/bookings')
                ->with('success', 'This booking has already been paid.');
        }

        return view('customer.payments.create', compact('booking'));
    }

    // Process simulated payment
    public function store(Request $request, $bookingId)
    {
        abort_unless(auth()->user()->role === 'customer', 403);

        $validated = $request->validate([
            'payment_method' => 'required|in:esewa,khalti,cash,card',
        ]);

        $booking = Booking::where('user_id', auth()->id())
            ->findOrFail($bookingId);

        // Lock the booking so a double submit cannot create two payments
        $alreadyPaid = DB::transaction(function () use ($booking, $validated) {
            Booking::whereKey($booking->id)->lockForUpdate()->first();

            if (Payment::where('booking_id', $booking->id)->where('status', 'successful')->exists()) {
                return true;
            }

            Payment::create([
                'booking_id' => $booking->id,
                'amount' => $booking->total_amount,
                'payment_method' => $validated['payment_method'],
                'transaction_id' => 'DEMO-' . strtoupper(uniqid()),
                'status' => 'successful',
                'paid_at' => now(),
            ]);

            return false;
        }, 3);

        if ($alreadyPaid) {
            return redirect('/customer/bookings')
                ->with('success', 'This booking has already been paid.');
        }

        return redirect('/customer/bookings')
            ->with('success', 'Payment successful! Your parking booking is paid.');
    }
}
