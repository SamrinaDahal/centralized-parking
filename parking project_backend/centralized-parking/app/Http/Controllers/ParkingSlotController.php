<?php

namespace App\Http\Controllers;

use App\Models\ParkingLocation;
use App\Models\ParkingSlot;
use Illuminate\Http\Request;

class ParkingSlotController extends Controller
{
    // Check operator access to assigned parking location
    private function checkOperatorAccess($locationId)
    {
        abort_unless(auth()->user()->role === 'operator', 403);

        return auth()->user()
            ->assignedParkingLocations()
            ->where('parking_locations.id', $locationId)
            ->firstOrFail();
    }

    // Display parking slots
    public function index($locationId)
    {
        $location = $this->checkOperatorAccess($locationId);

        $slots = $location->parkingSlots()
            ->orderBy('slot_number')
            ->get();

        return view('operator.slots.index', compact('location', 'slots'));
    }

    // Show create slot form
    public function create($locationId)
    {
        $location = $this->checkOperatorAccess($locationId);

        return view('operator.slots.create', compact('location'));
    }

    // Save new parking slot
    public function store(Request $request, $locationId)
    {
        $location = $this->checkOperatorAccess($locationId);

        $validated = $request->validate([
            'slot_number' => 'required|string|max:50',
            'vehicle_type' => 'required|in:car,bike,scooter',
            'price_per_hour' => 'required|numeric|min:0.01',
            'status' => 'required|in:available,occupied,reserved,maintenance',
        ]);

        $exists = $location->parkingSlots()
            ->where('slot_number', $validated['slot_number'])
            ->exists();

        if ($exists) {
            return back()->withInput()->withErrors([
                'slot_number' => 'This slot number already exists.'
            ]);
        }

        $location->parkingSlots()->create($validated);

        return redirect("/operator/locations/{$locationId}/slots")
            ->with('success', 'Parking slot added successfully!');
    }

    // Show edit slot form
    public function edit($locationId, $slotId)
    {
        $location = $this->checkOperatorAccess($locationId);

        $slot = $location->parkingSlots()->findOrFail($slotId);

        return view('operator.slots.edit', compact('location', 'slot'));
    }

    // Update parking slot
    public function update(Request $request, $locationId, $slotId)
    {
        $location = $this->checkOperatorAccess($locationId);

        $slot = $location->parkingSlots()->findOrFail($slotId);

        $validated = $request->validate([
            'slot_number' => 'required|string|max:50',
            'vehicle_type' => 'required|in:car,bike,scooter',
            'price_per_hour' => 'required|numeric|min:0.01',
            'status' => 'required|in:available,occupied,reserved,maintenance',
        ]);

        $exists = $location->parkingSlots()
            ->where('slot_number', $validated['slot_number'])
            ->where('id', '!=', $slotId)
            ->exists();

        if ($exists) {
            return back()->withInput()->withErrors([
                'slot_number' => 'This slot number already exists.'
            ]);
        }

        $slot->update($validated);

        return redirect("/operator/locations/{$locationId}/slots")
            ->with('success', 'Parking slot updated successfully!');
    }

    // Delete parking slot
    public function destroy($locationId, $slotId)
    {
        $location = $this->checkOperatorAccess($locationId);

        $slot = $location->parkingSlots()->findOrFail($slotId);

        if ($slot->bookings()->exists()) {
            return back()->with('error',
                'This slot cannot be deleted because it has booking records.');
        }

        $slot->delete();

        return redirect("/operator/locations/{$locationId}/slots")
            ->with('success', 'Parking slot deleted successfully!');
    }
}
