<?php

namespace App\Http\Controllers;

use App\Models\User;
use App\Models\ParkingLocation;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rules\Password;
use Illuminate\Validation\Rule;

class OperatorController extends Controller
{
    private function ensureSuperAdmin(): void
    {
        abort_unless(
            auth()->check() && auth()->user()->role === 'super_admin',
            403
        );
    }

    // Display all operators
    public function index()
    {
        $this->ensureSuperAdmin();

        $operators = User::where('role', 'operator')
            ->with('assignedParkingLocations')
            ->latest()
            ->get();

        return view('super-admin.operators.index', compact('operators'));
    }

    // Show create operator form
    public function create()
    {
        $this->ensureSuperAdmin();

        return view('super-admin.operators.create');
    }

    // Store new operator
    public function store(Request $request)
    {
        $this->ensureSuperAdmin();

        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'email' => 'required|email|unique:users,email',
            'password' => [
                'required',
                'confirmed',
                Password::min(8)->mixedCase()->numbers()->symbols(),
            ],
        ]);

        User::create([
            'name' => $validated['name'],
            'email' => $validated['email'],
            'password' => Hash::make($validated['password']),
            'role' => 'operator',
        ]);

        return redirect('/super-admin/operators')
            ->with('success', 'Operator account created successfully!');
    }

    // Show edit operator form
    public function edit($id)
    {
        $this->ensureSuperAdmin();

        $operator = User::where('role', 'operator')->findOrFail($id);

        return view('super-admin.operators.edit', compact('operator'));
    }

    // Update operator
    public function update(Request $request, $id)
    {
        $this->ensureSuperAdmin();

        $operator = User::where('role', 'operator')->findOrFail($id);

        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'email' => [
                'required',
                'email',
                Rule::unique('users', 'email')->ignore($operator->id),
            ],
        ]);

        $operator->update($validated);

        return redirect('/super-admin/operators')
            ->with('success', 'Operator updated successfully!');
    }

    // Delete operator
    public function destroy($id)
    {
        $this->ensureSuperAdmin();

        $operator = User::where('role', 'operator')->findOrFail($id);
        $operator->delete();

        return redirect('/super-admin/operators')
            ->with('success', 'Operator deleted successfully!');
    }

    // Show location assignment page
    public function assignLocations($id)
    {
        $this->ensureSuperAdmin();

        $operator = User::where('role', 'operator')->findOrFail($id);

        $locations = ParkingLocation::where('status', 'approved')
            ->orderBy('name')
            ->get();

        $assignedLocationIds = $operator->assignedParkingLocations()
            ->pluck('parking_locations.id')
            ->toArray();

        return view('super-admin.operators.assign-locations', compact(
            'operator',
            'locations',
            'assignedLocationIds'
        ));
    }

    // Save operator location assignments
    public function updateAssignments(Request $request, $id)
    {
        $this->ensureSuperAdmin();

        $operator = User::where('role', 'operator')->findOrFail($id);

        $validated = $request->validate([
            'locations' => 'nullable|array',
            'locations.*' => [
                'integer',
                Rule::exists('parking_locations', 'id')
                    ->where('status', 'approved'),
            ],
        ]);

        $operator->assignedParkingLocations()->sync(
            $validated['locations'] ?? []
        );

        return redirect('/super-admin/operators')
            ->with('success', 'Parking locations assigned successfully!');
    }
}
