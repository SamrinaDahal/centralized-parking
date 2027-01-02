<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Booking;
use App\Models\Payment;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class PaymentController extends Controller
{
    private function completePaymentIfDue(Payment $payment): Payment
    {
        if (
            $payment->status === 'pending' &&
            $payment->created_at &&
            $payment->created_at->addMinutes(10)->lte(now())
        ) {
            $payment->update([
                'status' => 'successful',
                'paid_at' => $payment->created_at->copy()->addMinutes(10),
            ]);
        }

        return $payment->fresh();
    }

    public function store(Request $request, $bookingId)
    {
        if ($request->user()->role !== 'customer') {
            return response()->json([
                'success' => false,
                'message' => 'Only customers can make payments.',
            ], 403);
        }

        $validated = $request->validate([
            'payment_method' => 'required|in:esewa,khalti,cash,card',
        ]);

        $booking = Booking::where('user_id', $request->user()->id)
            ->find($bookingId);

        if (!$booking) {
            return response()->json([
                'success' => false,
                'message' => 'Booking not found.',
            ], 404);
        }

        if ($booking->status === 'cancelled') {
            return response()->json([
                'success' => false,
                'message' => 'Cannot pay for a cancelled booking.',
            ], 422);
        }

        $payment = DB::transaction(function () use ($booking, $validated) {

            // Lock the booking: a payment row may not exist yet to lock
            Booking::whereKey($booking->id)->lockForUpdate()->first();

            $existing = Payment::where('booking_id', $booking->id)
                ->latest()
                ->lockForUpdate()
                ->first();

            if ($existing) {
                return $existing;
            }

            return Payment::create([
                'booking_id' => $booking->id,
                'amount' => $booking->total_amount,
                'payment_method' => $validated['payment_method'],
                'transaction_id' => 'DEMO-' . strtoupper(uniqid()),
                'status' => 'pending',
                'paid_at' => null,
            ]);
        }, 3);

        $payment = $this->completePaymentIfDue($payment);

        return response()->json([
            'success' => true,
            'message' => $payment->status === 'successful'
                ? 'Payment successful.'
                : 'Payment is pending. It will be confirmed after 10 minutes.',
            'payment' => $payment,
            'booking' => $booking,
            'remaining_seconds' => $payment->status === 'pending'
                ? max(0, 600 - now()->diffInSeconds($payment->created_at))
                : 0,
        ], 201);
    }

    public function status(Request $request, $paymentId)
    {
        $payment = Payment::whereHas('booking', function ($query) use ($request) {
            $query->where('user_id', $request->user()->id);
        })->find($paymentId);

        if (!$payment) {
            return response()->json([
                'success' => false,
                'message' => 'Payment not found.',
            ], 404);
        }

        $payment = $this->completePaymentIfDue($payment);

        return response()->json([
            'success' => true,
            'payment' => $payment,
            'remaining_seconds' => $payment->status === 'pending'
                ? max(0, 600 - now()->diffInSeconds($payment->created_at))
                : 0,
        ]);
    }
}
