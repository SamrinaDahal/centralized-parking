<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Customer Details | Centralized Parking</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.css" rel="stylesheet">
</head>

<body class="bg-light">

<div class="container py-4">

    <!-- Header -->
    <div class="d-flex justify-content-between align-items-center mb-4">
        <div>
            <h2 class="fw-bold">Customer Details</h2>
            <p class="text-muted">Customer information and booking history</p>
        </div>

        <a href="/super-admin/customers" class="btn btn-dark">
            <i class="bi bi-arrow-left"></i> Back to Customers
        </a>
    </div>

    <!-- Customer Information -->
    <div class="card border-0 shadow-sm mb-4">
        <div class="card-body p-4">

            <h5 class="fw-bold mb-3">
                <i class="bi bi-person-circle text-primary"></i>
                Personal Information
            </h5>

            <div class="row">
                <div class="col-md-4 mb-3">
                    <small class="text-muted">Customer ID</small>
                    <h6>{{ $customer->id }}</h6>
                </div>

                <div class="col-md-4 mb-3">
                    <small class="text-muted">Full Name</small>
                    <h6>{{ $customer->name }}</h6>
                </div>

                <div class="col-md-4 mb-3">
                    <small class="text-muted">Email Address</small>
                    <h6>{{ $customer->email }}</h6>
                </div>

                <div class="col-md-4 mb-3">
                    <small class="text-muted">Registered Date</small>
                    <h6>{{ $customer->created_at->format('d M Y') }}</h6>
                </div>

                <div class="col-md-4 mb-3">
                    <small class="text-muted">Total Bookings</small>
                    <h6>{{ $customer->bookings->count() }}</h6>
                </div>
            </div>

        </div>
    </div>

    <!-- Booking History -->
    <div class="card border-0 shadow-sm">
        <div class="card-body p-4">

            <h5 class="fw-bold mb-3">
                <i class="bi bi-calendar-check text-primary"></i>
                Booking History
            </h5>

            <div class="table-responsive">

                <table class="table table-hover align-middle">

                    <thead class="table-dark">
                        <tr>
                            <th>Booking Code</th>
                            <th>Parking Location</th>
                            <th>Slot</th>
                            <th>Vehicle</th>
                            <th>Date</th>
                            <th>Time</th>
                            <th>Amount</th>
                            <th>Booking Status</th>
                            <th>Payment Status</th>
                        </tr>
                    </thead>

                    <tbody>

                        @forelse($customer->bookings as $booking)

                            <tr>
                                <td class="fw-semibold">
                                    {{ $booking->booking_code }}
                                </td>

                                <td>
                                    {{ $booking->parkingSlot?->parkingLocation?->name ?? 'N/A' }}
                                </td>

                                <td>
                                    {{ $booking->parkingSlot?->slot_number ?? 'N/A' }}
                                </td>

                                <td>
                                    {{ $booking->vehicle_number }}
                                    <br>
                                    <small class="text-muted">
                                        {{ ucfirst($booking->vehicle_type) }}
                                    </small>
                                </td>

                                <td>
                                    {{ $booking->booking_date?->format('d M Y') ?? 'N/A' }}
                                </td>

                                <td>
                                    {{ $booking->start_time }} -
                                    {{ $booking->end_time }}
                                </td>

                                <td>
                                    Rs. {{ number_format((float) $booking->total_amount, 2) }}
                                </td>

                                <td>
                                    <span class="badge
                                        @if($booking->status === 'confirmed') bg-success
                                        @elseif($booking->status === 'cancelled') bg-danger
                                        @elseif($booking->status === 'completed') bg-primary
                                        @else bg-warning text-dark
                                        @endif">
                                        {{ ucfirst($booking->status) }}
                                    </span>
                                </td>

                                <td>
                                    @if($booking->payment)
                                        <span class="badge
                                            @if($booking->payment->status === 'successful') bg-success
                                            @elseif($booking->payment->status === 'refunded') bg-warning text-dark
                                            @else bg-secondary
                                            @endif">
                                            {{ ucfirst($booking->payment->status) }}
                                        </span>
                                    @else
                                        <span class="badge bg-secondary">Unpaid</span>
                                    @endif
                                </td>

                            </tr>

                        @empty

                            <tr>
                                <td colspan="9" class="text-center text-muted py-4">
                                    This customer has no booking history yet.
                                </td>
                            </tr>

                        @endforelse

                    </tbody>

                </table>

            </div>

        </div>
    </div>

    <div class="text-center text-muted mt-4">
        <small>Centralized Parking Management System</small>
    </div>

</div>

</body>
</html>
