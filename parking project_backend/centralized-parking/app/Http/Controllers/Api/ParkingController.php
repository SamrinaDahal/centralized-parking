<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\ParkingLocation;
use App\Models\ParkingSlot;
use Illuminate\Http\Request;

class ParkingController extends Controller
{
    // Check whether the user can manage a parking location
    private function canManageLocation($user, $location)
    {
        if ($user->role === 'super_admin') {
            return true;
        }

        if ($user->role === 'operator') {
            return $user->assignedParkingLocations()
                ->where('parking_locations.id', $location->id)
                ->exists();
        }

        return false;
    }

    // Get all approved parking locations
    public function locations()
    {
        $locations = ParkingLocation::where('status', 'approved')
            ->withCount('parkingSlots')
            ->latest()
            ->get();

        return response()->json([
            'success' => true,
            'locations' => $locations,
        ]);
    }

    // Get one approved parking location
    public function locationDetails($id)
    {
        $location = ParkingLocation::where('status', 'approved')
            ->with('parkingSlots')
            ->find($id);

        if (!$location) {
            return response()->json([
                'success' => false,
                'message' => 'Parking location not found.',
            ], 404);
        }

        return response()->json([
            'success' => true,
            'location' => $location,
        ]);
    }

    // Get slots of one approved parking location
    public function slots($locationId)
    {
        $location = ParkingLocation::where('status', 'approved')
            ->find($locationId);

        if (!$location) {
            return response()->json([
                'success' => false,
                'message' => 'Parking location not found.',
            ], 404);
        }

        $slots = $location->parkingSlots()->latest()->get();

        return response()->json([
            'success' => true,
            'slots' => $slots,
        ]);
    }

    // Add a parking slot
    public function storeSlot(Request $request, $locationId)
    {
        $location = ParkingLocation::where('status', 'approved')
            ->find($locationId);

        if (!$location) {
            return response()->json([
                'success' => false,
                'message' => 'Parking location not found.',
            ], 404);
        }

        if (!$this->canManageLocation($request->user(), $location)) {
            return response()->json([
                'success' => false,
                'message' => 'You are not authorized to manage this location.',
            ], 403);
        }

        $validated = $request->validate([
            'slot_number' => 'required|string|max:50',
            'vehicle_type' => 'required|in:car,bike,scooter',
            'price_per_hour' => 'required|numeric|min:0.01',
            'status' => 'sometimes|in:available,occupied,reserved,maintenance',
        ]);

        $exists = $location->parkingSlots()
            ->where('slot_number', $validated['slot_number'])
            ->exists();

        if ($exists) {
            return response()->json([
                'success' => false,
                'message' => 'This slot number already exists.',
            ], 422);
        }

        $slot = $location->parkingSlots()->create($validated);

        return response()->json([
            'success' => true,
            'message' => 'Parking slot created successfully.',
            'slot' => $slot,
        ], 201);
    }

    // Update a parking slot
    public function updateSlot(Request $request, $slotId)
    {
        $slot = ParkingSlot::find($slotId);

        if (!$slot) {
            return response()->json([
                'success' => false,
                'message' => 'Parking slot not found.',
            ], 404);
        }

        $location = $slot->parkingLocation;

        if (!$this->canManageLocation($request->user(), $location)) {
            return response()->json([
                'success' => false,
                'message' => 'You are not authorized to manage this slot.',
            ], 403);
        }

        $validated = $request->validate([
            'slot_number' => 'sometimes|required|string|max:50',
            'vehicle_type' => 'sometimes|required|in:car,bike,scooter',
            'price_per_hour' => 'sometimes|required|numeric|min:0.01',
            'status' => 'sometimes|required|in:available,occupied,reserved,maintenance',
        ]);

        if (isset($validated['slot_number'])) {
            $exists = $location->parkingSlots()
                ->where('slot_number', $validated['slot_number'])
                ->where('id', '!=', $slotId)
                ->exists();

            if ($exists) {
                return response()->json([
                    'success' => false,
                    'message' => 'This slot number already exists.',
                ], 422);
            }
        }

        $slot->update($validated);

        return response()->json([
            'success' => true,
            'message' => 'Parking slot updated successfully.',
            'slot' => $slot,
        ]);
    }
}
