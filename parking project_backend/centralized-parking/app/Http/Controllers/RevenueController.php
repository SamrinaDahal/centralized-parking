<?php

namespace App\Http\Controllers;

use App\Models\Payment;
use Illuminate\Support\Facades\DB;

class RevenueController extends Controller
{
    public function index()
    {
        // Only operators can access this page
        abort_unless(auth()->user()->role === 'operator', 403);

        // Get locations assigned to the logged-in operator
        $locationIds = auth()->user()
            ->assignedParkingLocations()
            ->pluck('parking_locations.id');

        [$todayRevenue, $monthlyRevenue, $totalRevenue] = Payment::revenueTotals(
            Payment::where('status', 'successful')->forLocations($locationIds),
            'paid_at'
        );

        // Revenue by parking location
        $locationRevenue = Payment::query()
            ->join('bookings', 'payments.booking_id', '=', 'bookings.id')
            ->join('parking_slots', 'bookings.parking_slot_id', '=', 'parking_slots.id')
            ->join('parking_locations', 'parking_slots.parking_location_id', '=', 'parking_locations.id')
            ->where('payments.status', 'successful')
            ->whereIn('parking_locations.id', $locationIds)
            ->select(
                'parking_locations.name as location_name',
                DB::raw('SUM(payments.amount) as revenue')
            )
            ->groupBy('parking_locations.id', 'parking_locations.name')
            ->get();

        return view('operator.revenue.index', compact(
            'totalRevenue',
            'todayRevenue',
            'monthlyRevenue',
            'locationRevenue'
        ));
    }
}
