<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\AuthController;
use App\Http\Controllers\ParkingLocationController;
use App\Http\Controllers\OperatorController;
use App\Http\Controllers\ParkingSlotController;
use App\Http\Controllers\BookingController;
use App\Http\Controllers\OperatorBookingController;
use App\Http\Controllers\PaymentController;
use App\Http\Controllers\ParkingPassController;
use App\Http\Controllers\RevenueController;
use App\Http\Controllers\ReportController;
use App\Http\Controllers\CustomerManagementController;
use App\Http\Controllers\SuperAdminPaymentController;

// Home
Route::get('/', function () {
    return redirect('/login');
});

// Guest Routes
Route::middleware('guest')->group(function () {

    Route::get('/register', [AuthController::class, 'showRegister']);
    Route::post('/register', [AuthController::class, 'register']);

    Route::get('/login', [AuthController::class, 'showLogin'])->name('login');
    Route::post('/login', [AuthController::class, 'login']);

    Route::get('/forgot-password', [AuthController::class, 'showForgotPassword'])
        ->name('password.request');

    Route::post('/forgot-password', [AuthController::class, 'sendResetLink'])
        ->name('password.email');

    Route::get('/reset-password/{token}', [AuthController::class, 'showResetPassword'])
        ->name('password.reset');

    Route::post('/reset-password', [AuthController::class, 'resetPassword'])
        ->name('password.update');
});

// Authenticated Routes
Route::middleware('auth')->group(function () {

    // Common Dashboard Redirect
    Route::get('/dashboard', function () {

        $role = auth()->user()->role;

        if ($role === 'super_admin') {
            return redirect('/super-admin/dashboard');
        }

        if ($role === 'operator') {
            return redirect('/operator/dashboard');
        }

        return redirect('/customer/dashboard');
    });

    // ==========================================
    // SUPER ADMIN DASHBOARD
    // ==========================================

    Route::get('/super-admin/dashboard', function () {

        abort_unless(auth()->user()->role === 'super_admin', 403);

        return view('dashboards.super-admin');

    });

    // Super Admin Routes
    Route::prefix('super-admin')->group(function () {

        // Reports
        Route::get('/reports', [ReportController::class, 'index']);

        // Parking Location Management
        Route::get('/locations', [ParkingLocationController::class, 'index']);
        Route::get('/locations/create', [ParkingLocationController::class, 'create']);
        Route::post('/locations', [ParkingLocationController::class, 'store']);
        Route::get('/locations/{id}/edit', [ParkingLocationController::class, 'edit']);
        Route::put('/locations/{id}', [ParkingLocationController::class, 'update']);
        Route::delete('/locations/{id}', [ParkingLocationController::class, 'destroy']);
        Route::patch('/locations/{id}/approve', [ParkingLocationController::class, 'approve']);
        Route::patch('/locations/{id}/reject', [ParkingLocationController::class, 'reject']);

        // Operator Management
        Route::get('/operators', [OperatorController::class, 'index']);
        Route::get('/operators/create', [OperatorController::class, 'create']);
        Route::post('/operators', [OperatorController::class, 'store']);
        Route::get('/operators/{id}/edit', [OperatorController::class, 'edit']);
        Route::put('/operators/{id}', [OperatorController::class, 'update']);
        Route::delete('/operators/{id}', [OperatorController::class, 'destroy']);
        Route::get('/operators/{id}/assign-locations', [OperatorController::class, 'assignLocations']);
        Route::put('/operators/{id}/assign-locations', [OperatorController::class, 'updateAssignments']);

        // Customer Management
        Route::get('/customers', [CustomerManagementController::class, 'index']);
        Route::get('/customers/{id}', [CustomerManagementController::class, 'show']);
        Route::delete('/customers/{id}', [CustomerManagementController::class, 'destroy']);

        // Payment Management
        Route::get('/payments', [SuperAdminPaymentController::class, 'index']);

    });


    // ==========================================
    // OPERATOR DASHBOARD
    // ==========================================

    Route::get('/operator/dashboard', function () {

        abort_unless(auth()->user()->role === 'operator', 403);

        $locations = auth()->user()
            ->assignedParkingLocations()
            ->withCount('parkingSlots')
            ->orderBy('name')
            ->get();

        return view('dashboards.operator', compact('locations'));

    });


    // ==========================================
    // OPERATOR ROUTES
    // ==========================================

    Route::prefix('operator')->group(function () {

        // My Assigned Locations
        Route::get('/locations', function () {

            abort_unless(auth()->user()->role === 'operator', 403);

            $locations = auth()->user()
                ->assignedParkingLocations()
                ->withCount('parkingSlots')
                ->orderBy('name')
                ->get();

            return view('dashboards.operator-locations', compact('locations'));

        });

        // Slot Management
        Route::get('/locations/{locationId}/slots', [ParkingSlotController::class, 'index']);
        Route::get('/locations/{locationId}/slots/create', [ParkingSlotController::class, 'create']);
        Route::post('/locations/{locationId}/slots', [ParkingSlotController::class, 'store']);
        Route::get('/locations/{locationId}/slots/{slotId}/edit', [ParkingSlotController::class, 'edit']);
        Route::put('/locations/{locationId}/slots/{slotId}', [ParkingSlotController::class, 'update']);
        Route::delete('/locations/{locationId}/slots/{slotId}', [ParkingSlotController::class, 'destroy']);

        // Booking Management
        Route::get('/bookings', [OperatorBookingController::class, 'index']);

        // Revenue Management
        Route::get('/revenue', [RevenueController::class, 'index']);

    });


    // ==========================================
    // CUSTOMER DASHBOARD
    // ==========================================

    Route::get('/customer/dashboard', function () {

        abort_unless(auth()->user()->role === 'customer', 403);

        return view('dashboards.customer');

    });


    // ==========================================
    // CUSTOMER ROUTES
    // ==========================================

    Route::prefix('customer')->group(function () {

        // Parking Search
        Route::get('/parking-search', [BookingController::class, 'search']);

        // Booking Management
        Route::get('/bookings', [BookingController::class, 'myBookings']);
        Route::get('/bookings/create/{slotId}', [BookingController::class, 'create']);
        Route::post('/bookings/store/{slotId}', [BookingController::class, 'store']);
        Route::post('/bookings/{bookingId}/cancel', [BookingController::class, 'cancel']);

        // Payment
        Route::get('/payments/{bookingId}', [PaymentController::class, 'create']);
        Route::post('/payments/{bookingId}', [PaymentController::class, 'store']);

        // Digital Parking Pass
        Route::get('/passes/{bookingId}', [ParkingPassController::class, 'show']);

    });


    // ==========================================
    // LOGOUT
    // ==========================================

    Route::post('/logout', [AuthController::class, 'logout']);

});
