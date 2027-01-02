<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Models\ParkingLocation;
use App\Models\ParkingSlot;
use App\Models\Booking;
use App\Models\Payment;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Rules\Password as PasswordRule;

class SuperAdminController extends Controller
{
    // Check Super Admin permission
    private function checkAdmin(Request $request)
    {
        if (!$request->user() || $request->user()->role !== 'super_admin') {
            return response()->json([
                'success' => false,
                'message' => 'Unauthorized. Super Admin access only.',
            ], 403);
        }

        return null;
    }

    // Common successful payment query
    private function successfulPayments()
    {
        return Payment::whereIn('status', [
            'paid',
            'successful',
        ]);
    }

    // Dashboard statistics
    public function dashboard(Request $request)
    {
        if ($error = $this->checkAdmin($request)) {
            return $error;
        }

        [$todayRevenue, $monthRevenue, $totalRevenue] = Payment::revenueTotals($this->successfulPayments());

        $users = User::toBase()->whereIn('role', ['customer', 'operator'])
            ->selectRaw('role, COUNT(*) AS c')->groupBy('role')->pluck('c', 'role');
        $locations = ParkingLocation::toBase()
            ->selectRaw('status, COUNT(*) AS c')->groupBy('status')->pluck('c', 'status');
        $bookings = Booking::toBase()
            ->selectRaw('status, COUNT(*) AS c')->groupBy('status')->pluck('c', 'status');

        return response()->json([
            'total_customers' => (int) ($users['customer'] ?? 0),
            'total_operators' => (int) ($users['operator'] ?? 0),
            'total_locations' => (int) $locations->sum(),
            'approved_locations' => (int) ($locations['approved'] ?? 0),
            'pending_locations' => (int) ($locations['pending'] ?? 0),
            'total_slots' => ParkingSlot::count(),
            'total_bookings' => (int) $bookings->sum(),
            'confirmed_bookings' => (int) ($bookings['confirmed'] ?? 0),
            'cancelled_bookings' => (int) ($bookings['cancelled'] ?? 0),
            'today_revenue' => $todayRevenue,
            'month_revenue' => $monthRevenue,
            'total_revenue' => $totalRevenue,
        ]);
    }

    // View all parking locations
    public function locations(Request $request)
    {
        if ($error = $this->checkAdmin($request)) {
            return $error;
        }

        $locations = ParkingLocation::withCount('parkingSlots')
            ->latest()
            ->get();

        return response()->json([
            'locations' => $locations,
        ]);
    }

    // Create a new parking location
    public function storeLocation(Request $request)
    {
        if ($error = $this->checkAdmin($request)) {
            return $error;
        }

        $validated = $request->validate([
            'name' => 'required|string|min:2|max:255',
            'address' => 'required|string|max:255',
            'city' => 'required|string|max:100',
            'contact_number' => 'nullable|string|max:30',
            'description' => 'nullable|string|max:1000',
        ]);

        $location = ParkingLocation::create([
            'name' => trim($validated['name']),
            'address' => trim($validated['address']),
            'city' => trim($validated['city']),
            'contact_number' => $validated['contact_number'] ?? null,
            'description' => $validated['description'] ?? null,
            'created_by' => $request->user()->id,
            'status' => 'approved',
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Parking location created successfully!',
            'location' => $location->loadCount('parkingSlots'),
        ], 201);
    }

    // Approve a parking location
    public function approveLocation(Request $request, $id)
    {
        if ($error = $this->checkAdmin($request)) {
            return $error;
        }

        $location = ParkingLocation::find($id);

        if (!$location) {
            return response()->json([
                'success' => false,
                'message' => 'Parking location not found.',
            ], 404);
        }

        $location->update([
            'status' => 'approved',
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Parking location approved!',
            'location' => $location->fresh()->loadCount('parkingSlots'),
        ]);
    }

    // Reject a parking location
    public function rejectLocation(Request $request, $id)
    {
        if ($error = $this->checkAdmin($request)) {
            return $error;
        }

        $location = ParkingLocation::find($id);

        if (!$location) {
            return response()->json([
                'success' => false,
                'message' => 'Parking location not found.',
            ], 404);
        }

        $location->update([
            'status' => 'rejected',
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Parking location rejected!',
            'location' => $location->fresh()->loadCount('parkingSlots'),
        ]);
    }

    // Create a new operator account
    public function storeOperator(Request $request)
    {
        if ($error = $this->checkAdmin($request)) {
            return $error;
        }

        $validated = $request->validate([
            'name' => [
                'required',
                'string',
                'min:3',
                'max:255',
                'regex:/^[\pL][\pL\'.-]*(?:\s+[\pL][\pL\'.-]*)+$/u',
            ],

            'email' => [
                'required',
                'string',
                'email:rfc',
                'max:255',
                'unique:users,email',
            ],

            'password' => [
                'required',
                'confirmed',
                PasswordRule::min(8)
                    ->mixedCase()
                    ->numbers()
                    ->symbols(),
            ],
        ], [
            'name.regex' => 'Please enter the operator full name.',
            'email.email' => 'Please enter a valid email address.',
        ]);

        $operator = User::create([
            'name' => trim($validated['name']),
            'email' => strtolower(trim($validated['email'])),
            'password' => Hash::make($validated['password']),
            'role' => 'operator',
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Operator account created successfully!',
            'operator' => $operator,
        ], 201);
    }

    // Assign approved parking locations to an operator
    public function assignLocations(Request $request, $id)
    {
        if ($error = $this->checkAdmin($request)) {
            return $error;
        }

        $operator = User::where('role', 'operator')->find($id);

        if (!$operator) {
            return response()->json([
                'success' => false,
                'message' => 'Operator not found.',
            ], 404);
        }

        $validated = $request->validate([
            'locations' => ['present', 'array'],

            'locations.*' => [
                'integer',
                'distinct',
                Rule::exists('parking_locations', 'id')
                    ->where('status', 'approved'),
            ],
        ]);

        $operator->assignedParkingLocations()->sync($validated['locations']);

        return response()->json([
            'success' => true,
            'message' => 'Parking locations assigned successfully!',
            'operator' => $operator->fresh()->load('assignedParkingLocations'),
        ]);
    }

    // View all customers
    public function customers(Request $request)
    {
        if ($error = $this->checkAdmin($request)) {
            return $error;
        }

        return response()->json([
            'customers' => User::where('role', 'customer')
                ->withCount('bookings')
                ->latest()
                ->get(),
        ]);
    }

    // View all operators
    public function operators(Request $request)
    {
        if ($error = $this->checkAdmin($request)) {
            return $error;
        }

        return response()->json([
            'operators' => User::where('role', 'operator')
                ->with('assignedParkingLocations')
                ->latest()
                ->get(),
        ]);
    }

    // View booking reports
    public function bookings(Request $request)
    {
        if ($error = $this->checkAdmin($request)) {
            return $error;
        }

        [$bookings, $meta] = $this->paginateIfRequested($request, Booking::with([
            'user',
            'parkingSlot.parkingLocation',
            'payment',
        ])->latest());

        return response()->json(['bookings' => $bookings] + $meta);
    }

    // View payment and revenue reports
    public function revenue(Request $request)
    {
        if ($error = $this->checkAdmin($request)) {
            return $error;
        }

        $revenue = $this->successfulPayments();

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
