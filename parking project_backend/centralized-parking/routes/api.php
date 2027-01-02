<?php

use Illuminate\Support\Facades\Route;

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\ParkingController;
use App\Http\Controllers\Api\BookingController;
use App\Http\Controllers\Api\PaymentController;
use App\Http\Controllers\Api\OperatorController;
use App\Http\Controllers\Api\SuperAdminController;

Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);

Route::post('/forgot-password', [AuthController::class, 'forgotPassword']);
Route::post('/reset-password', [AuthController::class, 'resetPassword']);

Route::middleware('auth:sanctum')->group(function () {

    // Authentication and profile
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::get('/user', [AuthController::class, 'user']);
    Route::put('/change-password', [AuthController::class, 'changePassword']);
    Route::put('/profile', [AuthController::class, 'updateProfile']);

    // Parking locations and slots
    Route::get('/parking-locations', [ParkingController::class, 'locations']);
    Route::get('/parking-locations/{id}', [ParkingController::class, 'locationDetails']);
    Route::get('/parking-locations/{locationId}/slots', [ParkingController::class, 'slots']);
    Route::post('/parking-locations/{locationId}/slots', [ParkingController::class, 'storeSlot']);
    Route::put('/parking-slots/{slotId}', [ParkingController::class, 'updateSlot']);

    // Customer bookings
    Route::post('/bookings/{slotId}', [BookingController::class, 'store']);
    Route::get('/my-bookings', [BookingController::class, 'myBookings']);
    Route::post('/bookings/{bookingId}/cancel', [BookingController::class, 'cancel']);

    // Payments
    Route::post('/bookings/{bookingId}/payment', [PaymentController::class, 'store']);
    Route::get('/payments/{paymentId}/status', [PaymentController::class, 'status']);

    // Operator
    Route::prefix('operator')->group(function () {
        Route::get('/dashboard', [OperatorController::class, 'dashboard']);
        Route::get('/locations', [OperatorController::class, 'locations']);
        Route::get('/bookings', [OperatorController::class, 'bookings']);
        Route::get('/revenue', [OperatorController::class, 'revenue']);
    });

    // Super Admin
    Route::prefix('super-admin')->group(function () {
        Route::get('/dashboard', [SuperAdminController::class, 'dashboard']);
        Route::get('/locations', [SuperAdminController::class, 'locations']);
        Route::get('/customers', [SuperAdminController::class, 'customers']);
        Route::get('/operators', [SuperAdminController::class, 'operators']);
        Route::get('/bookings', [SuperAdminController::class, 'bookings']);
        Route::get('/revenue', [SuperAdminController::class, 'revenue']);

        // Create new parking locations and operators from mobile
        Route::post('/locations', [SuperAdminController::class, 'storeLocation']);
        Route::post('/operators', [SuperAdminController::class, 'storeOperator']);

        Route::post('/locations/{id}/approve', [SuperAdminController::class, 'approveLocation']);
        Route::post('/locations/{id}/reject', [SuperAdminController::class, 'rejectLocation']);
        Route::post('/operators/{id}/assign-locations', [SuperAdminController::class, 'assignLocations']);
    });
});
