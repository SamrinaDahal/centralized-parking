<?php

namespace App\Http\Controllers;

use App\Models\ParkingLocation;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;

class ParkingLocationController extends Controller
{
    // Allow only Super Admin
    private function ensureSuperAdmin(): void
    {
        abort_unless(
            Auth::check() && Auth::user()->role === 'super_admin',
            403
        );
    }

    // Display all locations
    public function index()
    {
        $this->ensureSuperAdmin();

        $locations = ParkingLocation::latest()->get();

        return view('super-admin.locations.index', compact('locations'));
    }

    // Show create form
    public function create()
    {
        $this->ensureSuperAdmin();

        return view('super-admin.locations.create');
    }

    // Save new location
    public function store(Request $request)
    {
        $this->ensureSuperAdmin();

        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'address' => 'required|string|max:255',
            'city' => 'required|string|max:100',
            'contact_number' => 'nullable|string|max:20',
            'description' => 'nullable|string',
        ]);

        $validated['created_by'] = Auth::id();
        $validated['status'] = 'pending';

        ParkingLocation::create($validated);

        return redirect('/super-admin/locations')
            ->with('success', 'Parking location added successfully!');
    }

    // Show edit form
    public function edit($id)
    {
        $this->ensureSuperAdmin();

        $location = ParkingLocation::findOrFail($id);

        return view('super-admin.locations.edit', compact('location'));
    }

    // Update location
    public function update(Request $request, $id)
    {
        $this->ensureSuperAdmin();

        $location = ParkingLocation::findOrFail($id);

        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'address' => 'required|string|max:255',
            'city' => 'required|string|max:100',
            'contact_number' => 'nullable|string|max:20',
            'description' => 'nullable|string',
        ]);

        $location->update($validated);

        return redirect('/super-admin/locations')
            ->with('success', 'Parking location updated successfully!');
    }

    // Delete location
    public function destroy($id)
    {
        $this->ensureSuperAdmin();

        $location = ParkingLocation::findOrFail($id);
        $location->delete();

        return redirect('/super-admin/locations')
            ->with('success', 'Parking location deleted successfully!');
    }

    // Approve location
    public function approve($id)
    {
        $this->ensureSuperAdmin();

        $location = ParkingLocation::findOrFail($id);
        $location->update(['status' => 'approved']);

        return back()->with('success', 'Parking location approved!');
    }

    // Reject location
    public function reject($id)
    {
        $this->ensureSuperAdmin();

        $location = ParkingLocation::findOrFail($id);
        $location->update(['status' => 'rejected']);

        return back()->with('success', 'Parking location rejected!');
    }
}
