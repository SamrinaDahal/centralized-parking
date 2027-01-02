<?php

namespace App\Http\Controllers;

use App\Models\User;
use App\Models\ParkingLocation;
use App\Models\ParkingSlot;
use App\Models\Booking;
use App\Models\Payment;

class ReportController extends Controller
{
    public function index()
    {
        // Only Super Admin can access reports
        abort_unless(auth()->user()->role === 'super_admin', 403);

        // Total customers
        $users = User::toBase()->whereIn('role', ['customer', 'operator'])
            ->selectRaw('role, COUNT(*) AS c')->groupBy('role')->pluck('c', 'role');
        $locations = ParkingLocation::toBase()
            ->selectRaw('status, COUNT(*) AS c')->groupBy('status')->pluck('c', 'status');
        $bookings = Booking::toBase()
            ->selectRaw('status, COUNT(*) AS c')->groupBy('status')->pluck('c', 'status');

        $totalCustomers = (int) ($users['customer'] ?? 0);
        $totalOperators = (int) ($users['operator'] ?? 0);
        $totalLocations = (int) $locations->sum();
        $approvedLocations = (int) ($locations['approved'] ?? 0);
        $totalSlots = ParkingSlot::count();
        $totalBookings = (int) $bookings->sum();
        $confirmedBookings = (int) ($bookings['confirmed'] ?? 0);
        $cancelledBookings = (int) ($bookings['cancelled'] ?? 0);

        [$todayRevenue, $monthlyRevenue, $totalRevenue] = Payment::revenueTotals(
            Payment::where('status', 'successful'),
            'paid_at'
        );

        return view('super-admin.reports.index', compact(
            'totalCustomers',
            'totalOperators',
            'totalLocations',
            'approvedLocations',
            'totalSlots',
            'totalBookings',
            'confirmedBookings',
            'cancelledBookings',
            'totalRevenue',
            'todayRevenue',
            'monthlyRevenue'
        ));
    }
}
