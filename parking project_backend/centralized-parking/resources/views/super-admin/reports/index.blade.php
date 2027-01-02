<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>System Reports | Centralized Parking</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.css" rel="stylesheet">
</head>
<body class="bg-light">

<div class="container py-4">

    <div class="d-flex justify-content-between align-items-center mb-4">
        <div>
            <h2 class="fw-bold">System Reports</h2>
            <p class="text-muted">Centralized Parking Management System Overview</p>
        </div>
        <a href="/super-admin/dashboard" class="btn btn-dark">
            <i class="bi bi-arrow-left"></i> Dashboard
        </a>
    </div>

    @php
        $cards = [
            ['Customers', $totalCustomers, 'bi-people', 'primary'],
            ['Operators', $totalOperators, 'bi-person-badge', 'success'],
            ['Total Locations', $totalLocations, 'bi-geo-alt', 'warning'],
            ['Approved Locations', $approvedLocations, 'bi-check-circle', 'success'],
            ['Total Parking Slots', $totalSlots, 'bi-p-square', 'info'],
            ['Total Bookings', $totalBookings, 'bi-calendar-check', 'primary'],
            ['Confirmed Bookings', $confirmedBookings, 'bi-check2-circle', 'success'],
            ['Cancelled Bookings', $cancelledBookings, 'bi-x-circle', 'danger'],
        ];
    @endphp

    <div class="row g-4 mb-4">
        @foreach($cards as $card)
            <div class="col-md-3 col-sm-6">
                <div class="card border-0 shadow-sm h-100">
                    <div class="card-body">
                        <div class="d-flex justify-content-between align-items-center">
                            <div>
                                <p class="text-muted mb-2">{{ $card[0] }}</p>
                                <h3 class="fw-bold mb-0">{{ $card[1] }}</h3>
                            </div>
                            <i class="bi {{ $card[2] }} fs-1 text-{{ $card[3] }}"></i>
                        </div>
                    </div>
                </div>
            </div>
        @endforeach
    </div>

    <h4 class="fw-bold mb-3">Revenue Summary</h4>

    <div class="row g-4">
        <div class="col-md-4">
            <div class="card border-0 shadow-sm bg-dark text-white">
                <div class="card-body p-4">
                    <p class="mb-2">Total Revenue</p>
                    <h2 class="fw-bold">Rs. {{ number_format($totalRevenue, 2) }}</h2>
                    <small>All successful payments</small>
                </div>
            </div>
        </div>

        <div class="col-md-4">
            <div class="card border-0 shadow-sm">
                <div class="card-body p-4">
                    <p class="text-muted mb-2">Today's Revenue</p>
                    <h2 class="fw-bold text-success">
                        Rs. {{ number_format($todayRevenue, 2) }}
                    </h2>
                    <small class="text-muted">Successful payments today</small>
                </div>
            </div>
        </div>

        <div class="col-md-4">
            <div class="card border-0 shadow-sm">
                <div class="card-body p-4">
                    <p class="text-muted mb-2">This Month's Revenue</p>
                    <h2 class="fw-bold text-primary">
                        Rs. {{ number_format($monthlyRevenue, 2) }}
                    </h2>
                    <small class="text-muted">Successful payments this month</small>
                </div>
            </div>
        </div>
    </div>

    <div class="text-center text-muted mt-5">
        <small>Centralized Parking Management System | Admin Reports</small>
    </div>

</div>

</body>
</html>
