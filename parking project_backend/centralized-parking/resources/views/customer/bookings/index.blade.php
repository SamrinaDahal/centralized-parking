<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>My Bookings | Centralized Parking</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.css" rel="stylesheet">

    <style>
        body {
            background: #f4f6fa;
            font-family: Arial, sans-serif;
        }

        .main-content {
            padding: 35px;
        }

        .content-card {
            border: none;
            border-radius: 14px;
            box-shadow: 0 3px 12px rgba(0,0,0,0.05);
        }
    </style>
</head>

<body>

<div class="container-fluid main-content">

    <div class="d-flex justify-content-between align-items-center mb-4 flex-wrap gap-3">

        <div>
            <h2 class="fw-bold">My Bookings</h2>
            <p class="text-muted mb-0">View your parking reservation history.</p>
        </div>

        <div>
            <a href="/customer/dashboard" class="btn btn-outline-secondary me-2">
                <i class="bi bi-arrow-left"></i> Dashboard
            </a>

            <a href="/customer/parking-search" class="btn btn-primary">
                <i class="bi bi-plus-circle"></i> Find Parking
            </a>
        </div>

    </div>

    @if(session('success'))
        <div class="alert alert-success alert-dismissible fade show">
            {{ session('success') }}
            <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
        </div>
    @endif

    @if(session('error'))
        <div class="alert alert-danger alert-dismissible fade show">
            {{ session('error') }}
            <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
        </div>
    @endif

    <div class="card content-card p-4">

        <h5 class="fw-bold mb-3">
            <i class="bi bi-calendar-check text-primary me-2"></i>
            Booking History
        </h5>

        <div class="table-responsive">

            <table class="table table-hover align-middle">

                <thead class="table-light">
                    <tr>
                        <th>#</th>
                        <th>Booking Code</th>
                        <th>Parking Location</th>
                        <th>Slot</th>
                        <th>Vehicle Number</th>
                        <th>Date</th>
                        <th>Time</th>
                        <th>Duration</th>
                        <th>Total Amount</th>
                        <th>Status</th>
                        <th>Payment</th>
                        <th>Action</th>
                    </tr>
                </thead>

                <tbody>

                    @forelse($bookings as $booking)

                        <tr>

                            <td>{{ $loop->iteration }}</td>

                            <td class="fw-bold text-primary">
                                {{ $booking->booking_code }}
                            </td>

                            <td>
                                {{ $booking->parkingSlot->parkingLocation->name }}
                            </td>

                            <td>
                                {{ $booking->parkingSlot->slot_number }}
                            </td>

                            <td>
                                {{ $booking->vehicle_number }}
                            </td>

                            <td>
                                {{ $booking->booking_date->format('d M Y') }}
                            </td>

                            <td>
                                {{ \Carbon\Carbon::parse($booking->start_time)->format('h:i A') }}
                                -
                                {{ \Carbon\Carbon::parse($booking->end_time)->format('h:i A') }}
                            </td>

                            <td>
                                {{ $booking->duration_hours }} Hours
                            </td>

                            <td class="fw-semibold">
                                Rs. {{ number_format($booking->total_amount, 2) }}
                            </td>

                            <td>
                                @if($booking->status === 'confirmed')
                                    <span class="badge bg-success">Confirmed</span>

                                @elseif($booking->status === 'pending')
                                    <span class="badge bg-warning text-dark">Pending</span>

                                @elseif($booking->status === 'cancelled')
                                    <span class="badge bg-danger">Cancelled</span>

                                @else
                                    <span class="badge bg-secondary">Completed</span>
                                @endif
                            </td>

                            <td>
                                @if($booking->payment && $booking->payment->status === 'successful')
                                    <span class="badge bg-success">
                                        <i class="bi bi-check-circle"></i> Paid
                                    </span>

                                @elseif($booking->payment && $booking->payment->status === 'refunded')
                                    <span class="badge bg-info text-dark">
                                        Refunded
                                    </span>

                                @else
                                    <span class="badge bg-warning text-dark">Unpaid</span>
                                @endif
                            </td>

                            <td>

                                @if(in_array($booking->status, ['confirmed', 'pending']))

                                    @if($booking->payment && $booking->payment->status === 'successful')
                                        <button class="btn btn-sm btn-success mb-1" disabled>
                                            <i class="bi bi-check-circle"></i> Paid
                                        </button>
                                    @else
                                        <a href="{{ url('/customer/payments/' . $booking->id) }}"
                                           class="btn btn-sm btn-primary mb-1">
                                            <i class="bi bi-credit-card"></i> Pay Now
                                        </a>
                                    @endif

                                    <a href="{{ url('/customer/passes/' . $booking->id) }}"
                                       class="btn btn-sm btn-info text-white mb-1">
                                        <i class="bi bi-qr-code"></i> View Pass
                                    </a>

                                    <form action="{{ url('/customer/bookings/' . $booking->id . '/cancel') }}"
                                          method="POST"
                                          onsubmit="return confirm('Are you sure you want to cancel this booking?');">

                                        @csrf

                                        <button type="submit" class="btn btn-sm btn-danger">
                                            <i class="bi bi-x-circle"></i> Cancel
                                        </button>

                                    </form>

                                @elseif($booking->status === 'cancelled')

                                    <span class="text-danger fw-semibold">
                                        Cancelled
                                    </span>

                                @else

                                    <span class="text-muted">No action</span>

                                @endif

                            </td>

                        </tr>

                    @empty

                        <tr>
                            <td colspan="12" class="text-center py-5 text-muted">

                                <i class="bi bi-calendar-x fs-1 d-block mb-3"></i>

                                <h5>No bookings found</h5>

                                <p>You haven't booked any parking slots yet.</p>

                                <a href="/customer/parking-search" class="btn btn-primary">
                                    Find Parking Now
                                </a>

                            </td>
                        </tr>

                    @endforelse

                </tbody>

            </table>

        </div>

    </div>

</div>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>

</body>
</html>
