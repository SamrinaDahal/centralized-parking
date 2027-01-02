<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Booking Management | Centralized Parking</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">

    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.css" rel="stylesheet">

    <style>
        body {
            background: #f4f6fb;
            font-family: Arial, sans-serif;
        }

        .navbar {
            background: #172b5c;
        }

        .page-title {
            font-weight: bold;
            color: #172b5c;
        }

        .booking-card {
            border: none;
            border-radius: 12px;
            box-shadow: 0 3px 15px rgba(0,0,0,0.05);
        }

        .table th {
            white-space: nowrap;
            font-size: 13px;
        }

        .table td {
            font-size: 13px;
            vertical-align: middle;
        }
    </style>
</head>

<body>

<!-- NAVBAR -->
<nav class="navbar navbar-dark px-4 py-3">

    <a class="navbar-brand fw-bold" href="/operator/dashboard">
        <i class="bi bi-p-square-fill"></i>
        Centralized Parking
    </a>

    <form action="/logout" method="POST">
        @csrf
        <button type="submit" class="btn btn-outline-light btn-sm">
            <i class="bi bi-box-arrow-right"></i> Logout
        </button>
    </form>

</nav>


<!-- MAIN CONTENT -->
<div class="container-fluid px-4 py-4">

    <!-- HEADER -->
    <div class="d-flex justify-content-between align-items-center flex-wrap gap-3 mb-4">

        <div>
            <h3 class="page-title">Booking Management</h3>

            <p class="text-muted mb-0">
                Manage bookings from your assigned parking locations.
            </p>
        </div>

        <a href="/operator/dashboard" class="btn btn-secondary">
            <i class="bi bi-arrow-left"></i>
            Back to Dashboard
        </a>

    </div>


    <!-- SUCCESS MESSAGE -->
    @if(session('success'))
        <div class="alert alert-success">
            {{ session('success') }}
        </div>
    @endif


    <!-- BOOKING TABLE -->
    <div class="card booking-card">

        <div class="card-body p-4">

            <div class="d-flex justify-content-between align-items-center mb-4">

                <h5 class="fw-bold mb-0">
                    <i class="bi bi-calendar-check text-primary"></i>
                    All Bookings
                </h5>

                <span class="badge bg-primary fs-6">
                    Total: {{ $bookings->count() }}
                </span>

            </div>


            <div class="table-responsive">

                <table class="table table-hover align-middle">

                    <thead class="table-dark">

                        <tr>
                            <th>Booking Code</th>
                            <th>Customer</th>
                            <th>Parking Location</th>
                            <th>Slot</th>
                            <th>Vehicle</th>
                            <th>Date</th>
                            <th>Time</th>
                            <th>Duration</th>
                            <th>Amount</th>
                            <th>Status</th>
                        </tr>

                    </thead>


                    <tbody>

                        @forelse($bookings as $booking)

                            <tr>

                                <!-- BOOKING CODE -->
                                <td class="fw-bold">
                                    {{ $booking->booking_code }}
                                </td>


                                <!-- CUSTOMER -->
                                <td>
                                    {{ $booking->user->name ?? 'N/A' }}

                                    <br>

                                    <small class="text-muted">
                                        {{ $booking->user->email ?? '' }}
                                    </small>
                                </td>


                                <!-- LOCATION -->
                                <td>
                                    {{ $booking->parkingSlot->parkingLocation->name ?? 'N/A' }}
                                </td>


                                <!-- SLOT -->
                                <td>
                                    {{ $booking->parkingSlot->slot_number ?? 'N/A' }}
                                </td>


                                <!-- VEHICLE -->
                                <td>
                                    <strong>
                                        {{ $booking->vehicle_number }}
                                    </strong>

                                    <br>

                                    <small class="text-muted">
                                        {{ ucfirst($booking->vehicle_type) }}
                                    </small>
                                </td>


                                <!-- DATE -->
                                <td>
                                    {{ \Carbon\Carbon::parse($booking->booking_date)->format('d M Y') }}
                                </td>


                                <!-- TIME -->
                                <td>
                                    {{ \Carbon\Carbon::parse($booking->start_time)->format('h:i A') }}

                                    <br>

                                    <small class="text-muted">
                                        to
                                        {{ \Carbon\Carbon::parse($booking->end_time)->format('h:i A') }}
                                    </small>
                                </td>


                                <!-- DURATION -->
                                <td>
                                    {{ $booking->duration_hours }} hours
                                </td>


                                <!-- AMOUNT -->
                                <td class="fw-bold">
                                    Rs. {{ number_format($booking->total_amount, 2) }}
                                </td>


                                <!-- STATUS -->
                                <td>

                                    @if($booking->status === 'confirmed')

                                        <span class="badge bg-success">
                                            Confirmed
                                        </span>

                                    @elseif($booking->status === 'pending')

                                        <span class="badge bg-warning text-dark">
                                            Pending
                                        </span>

                                    @elseif($booking->status === 'cancelled')

                                        <span class="badge bg-danger">
                                            Cancelled
                                        </span>

                                    @elseif($booking->status === 'completed')

                                        <span class="badge bg-primary">
                                            Completed
                                        </span>

                                    @else

                                        <span class="badge bg-secondary">
                                            {{ ucfirst($booking->status) }}
                                        </span>

                                    @endif

                                </td>

                            </tr>

                        @empty

                            <tr>

                                <td colspan="10" class="text-center py-5">

                                    <i class="bi bi-calendar-x fs-1 text-muted"></i>

                                    <h6 class="mt-3 fw-bold">
                                        No Bookings Found
                                    </h6>

                                    <p class="text-muted mb-0">
                                        No customers have booked parking
                                        at your assigned locations yet.
                                    </p>

                                </td>

                            </tr>

                        @endforelse

                    </tbody>

                </table>

            </div>

        </div>

    </div>

</div>

</body>
</html>
