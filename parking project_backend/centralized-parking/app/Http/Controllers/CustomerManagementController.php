<?php

namespace App\Http\Controllers;

use App\Models\User;
use Illuminate\Http\Request;

class CustomerManagementController extends Controller
{
    // Display all customers
    public function index(Request $request)
    {
        abort_unless(auth()->user()->role === 'super_admin', 403);

        $search = $request->input('search');

        $customers = User::where('role', 'customer')
            ->when($search, function ($query) use ($search) {
                $query->where(function ($q) use ($search) {
                    $q->where('name', 'like', "%{$search}%")
                      ->orWhere('email', 'like', "%{$search}%");
                });
            })
            ->withCount('bookings')
            ->latest()
            ->orderByDesc('id') // stable pages when timestamps are equal
            ->paginate(10)
            ->withQueryString();

        return view('super-admin.customers.index', compact(
            'customers',
            'search'
        ));
    }

    // Display customer details and booking history
    public function show($id)
    {
        abort_unless(auth()->user()->role === 'super_admin', 403);

        $customer = User::where('role', 'customer')
            ->with([
                'bookings.parkingSlot.parkingLocation',
                'bookings.payment'
            ])
            ->findOrFail($id);

        return view('super-admin.customers.show', compact('customer'));
    }

    // Delete customer account only when no bookings exist
    public function destroy($id)
    {
        abort_unless(auth()->user()->role === 'super_admin', 403);

        $customer = User::where('role', 'customer')->findOrFail($id);

        if ($customer->bookings()->exists()) {
            return back()->with(
                'error',
                'This customer has booking records and cannot be deleted.'
            );
        }

        $customer->delete();

        return redirect('/super-admin/customers')
            ->with('success', 'Customer account deleted successfully!');
    }
}
