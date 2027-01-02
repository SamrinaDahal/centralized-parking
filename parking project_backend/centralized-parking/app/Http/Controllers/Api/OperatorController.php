<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Booking;
use App\Models\Payment;
use Illuminate\Http\Request;

class OperatorController extends Controller
{
    private function checkOperator(Request $request)
    {
        if ($request->user()->role !== 'operator') {
            return response()->json([
                'success' => false,
                'message' => 'Only operators can access this feature.',
            ], 403);
        }

        return null;
    }

    // Get operator dashboard statistics
    public function dashboard(Request $request)
    {
        if ($response = $this->checkOperator($request)) {
            return $response;
        }

        $operator = $request->user();

        $locations = $operator->assignedParkingLocations()
            ->withCount('parkingSlots')
            ->get();

        $locationIds = $locations->pluck('id');

        [$todayRevenue, $monthRevenue, $totalRevenue] = Payment::revenueTotals(
            Payment::where('status', 'successful')->forLocations($locationIds)
        );

        $bookings = Booking::forLocations($locationIds)->toBase()
            ->selectRaw('status, COUNT(*) AS c')->groupBy('status')->pluck('c', 'status');

        return response()->json([
            'success' => true,
            'dashboard' => [
                'assigned_locations' => $locations->count(),
                'total_slots' => (int) $locations->sum('parking_slots_count'),
                'total_bookings' => (int) $bookings->sum(),
                'confirmed_bookings' => (int) ($bookings['confirmed'] ?? 0),
                'cancelled_bookings' => (int) ($bookings['cancelled'] ?? 0),
                'today_revenue' => $todayRevenue,
                'month_revenue' => $monthRevenue,
                'total_revenue' => $totalRevenue,
            ],
        ]);
    }

    // Get operator's assigned parking locations
    public function locations(Request $request)
    {
        if ($response = $this->checkOperator($request)) {
            return $response;
        }

        $locations = $request->user()
            ->assignedParkingLocations()
            ->withCount('parkingSlots')
            ->latest()
            ->get();

        return response()->json([
            'success' => true,
            'locations' => $locations,
        ]);
    }

    // Get bookings from assigned parking locations
    public function bookings(Request $request)
    {
        if ($response = $this->checkOperator($request)) {
            return $response;
        }

        $locationIds = $request->user()
            ->assignedParkingLocations()
            ->pluck('parking_locations.id');

        [$bookings, $meta] = $this->paginateIfRequested($request, Booking::forLocations($locationIds)
            ->with([
                'user:id,name,email',
                'parkingSlot.parkingLocation',
                'payment',
            ])
            ->latest());

        return response()->json([
            'success' => true,
            'bookings' => $bookings,
        ] + $meta);
    }

    // Get operator's revenue
    public function revenue(Request $request)
    {
        if ($response = $this->checkOperator($request)) {
            return $response;
        }

        $locationIds = $request->user()
            ->assignedParkingLocations()
            ->pluck('parking_locations.id');

        $revenue = Payment::where('status', 'successful')->forLocations($locationIds);

        [$todayRevenue, $monthRevenue, $totalRevenue] = Payment::revenueTotals($revenue);

        [$payments, $meta] = $this->paginateIfRequested($request, (clone $revenue)
            ->with([
                'booking.user',
                'booking.parkingSlot.parkingLocation',
            ])
            ->latest());

        return response()->json([
            'success' => true,
            'today_revenue' => $todayRevenue,
            'month_revenue' => $monthRevenue,
            'total_revenue' => $totalRevenue,
            'total_successful_payments' => $meta['total'] ?? $payments->count(),
            'payments' => $payments,
        ] + $meta);
    }
}
