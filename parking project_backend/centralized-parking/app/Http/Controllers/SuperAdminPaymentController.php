<?php

namespace App\Http\Controllers;

use App\Models\Payment;
use Illuminate\Http\Request;

class SuperAdminPaymentController extends Controller
{
    public function index(Request $request)
    {
        abort_unless(auth()->user()->role === 'super_admin', 403);

        $search = $request->input('search');
        $status = $request->input('status');

        $payments = Payment::with([
            'booking.user',
            'booking.parkingSlot.parkingLocation'
        ])
        ->when($search, function ($query) use ($search) {
            $query->where(function ($q) use ($search) {
                $q->where('transaction_id', 'like', "%{$search}%")
                  ->orWhereHas('booking', function ($bookingQuery) use ($search) {
                      $bookingQuery->where('booking_code', 'like', "%{$search}%")
                          ->orWhereHas('user', function ($userQuery) use ($search) {
                              $userQuery->where('name', 'like', "%{$search}%")
                                  ->orWhere('email', 'like', "%{$search}%");
                          });
                  });
            });
        })
        ->when($status, function ($query) use ($status) {
            $query->where('status', $status);
        })
        ->latest()
        ->orderByDesc('id') // stable pages when timestamps are equal
        ->paginate(10)
        ->withQueryString();

        $counts = Payment::toBase()
            ->selectRaw('status, COUNT(*) AS c')->groupBy('status')->pluck('c', 'status');

        $totalPayments = (int) $counts->sum();
        $successfulPayments = (int) ($counts['successful'] ?? 0);
        $pendingPayments = (int) ($counts['pending'] ?? 0);
        $failedPayments = (int) ($counts['failed'] ?? 0);
        $refundedPayments = (int) ($counts['refunded'] ?? 0);

        return view('super-admin.payments.index', compact(
            'payments',
            'search',
            'status',
            'totalPayments',
            'successfulPayments',
            'pendingPayments',
            'failedPayments',
            'refundedPayments'
        ));
    }
}
