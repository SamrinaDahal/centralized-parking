<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Revenue Management | Centralized Parking</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.css" rel="stylesheet">

    <style>
        body {
            background: #f4f6fa;
            font-family: Arial, sans-serif;
        }

        .sidebar {
            min-height: 100vh;
            background: #172554;
            color: white;
            padding: 25px 15px;
        }

        .sidebar a {
            display: block;
            color: #dbeafe;
            text-decoration: none;
            padding: 12px 15px;
            margin-bottom: 8px;
            border-radius: 8px;
        }

        .sidebar a:hover,
        .sidebar a.active {
            background: #2563eb;
            color: white;
        }

        .main-content {
            padding: 30px;
        }

        .revenue-card {
            border: none;
            border-radius: 14px;
            box-shadow: 0 3px 12px rgba(0,0,0,0.05);
            height: 100%;
        }

        .revenue-icon {
            width: 48px;
            height: 48px;
            display: flex;
            align-items: center;
            justify-content: center;
            border-radius: 12px;
            font-size: 23px;
        }

        .table-card {
            border: none;
            border-radius: 14px;
            box-shadow: 0 3px 12px rgba(0,0,0,0.05);
        }
    </style>
</head>

<body>

<div class="container-fluid">
    <div class="row">

        <!-- Sidebar -->
        <div class="col-md-2 sidebar">

            <h4 class="fw-bold mb-4">
                <i class="bi bi-p-circle-fill"></i> Parking
            </h4>

            <a href="{{ url('/operator/dashboard') }}">
                <i class="bi bi-speedometer2 me-2"></i> Dashboard
            </a>

            <a href="{{ url('/operator/bookings') }}">
                <i class="bi bi-calendar-check me-2"></i> Bookings
            </a>

            <a href="{{ url('/operator/revenue') }}" class="active">
                <i class="bi bi-currency-rupee me-2"></i> Revenue
            </a>

            <hr>

            <form action="{{ url('/logout') }}" method="POST">
                @csrf
                <button class="btn btn-outline-light w-100" type="submit">
                    <i class="bi bi-box-arrow-right me-2"></i> Logout
                </button>
            </form>

        </div>

        <!-- Main Content -->
        <div class="col-md-10 main-content">

            <div class="mb-4">
                <h2 class="fw-bold">Revenue Management</h2>
                <p class="text-muted">
                    Monitor parking revenue from your assigned locations.
                </p>
            </div>

            <!-- Revenue Summary Cards -->
            <div class="row g-4 mb-4">

                <!-- Total Revenue -->
                <div class="col-md-4">
                    <div class="card revenue-card">
                        <div class="card-body d-flex justify-content-between align-items-center">
                            <div>
                                <p class="text-muted mb-1">Total Revenue</p>
                                <h3 class="fw-bold text-success mb-0">
                                    Rs. {{ number_format($totalRevenue, 2) }}
                                </h3>
                            </div>

                            <div class="revenue-icon bg-success-subtle text-success">
                                <i class="bi bi-wallet2"></i>
                            </div>
                        </div>
                    </div>
                </div>

                <!-- Today's Revenue -->
                <div class="col-md-4">
                    <div class="card revenue-card">
                        <div class="card-body d-flex justify-content-between align-items-center">
                            <div>
                                <p class="text-muted mb-1">Today's Revenue</p>
                                <h3 class="fw-bold text-primary mb-0">
                                    Rs. {{ number_format($todayRevenue, 2) }}
                                </h3>
                            </div>

                            <div class="revenue-icon bg-primary-subtle text-primary">
                                <i class="bi bi-calendar-day"></i>
                            </div>
                        </div>
                    </div>
                </div>

                <!-- Monthly Revenue -->
                <div class="col-md-4">
                    <div class="card revenue-card">
                        <div class="card-body d-flex justify-content-between align-items-center">
                            <div>
                                <p class="text-muted mb-1">This Month's Revenue</p>
                                <h3 class="fw-bold text-warning mb-0">
                                    Rs. {{ number_format($monthlyRevenue, 2) }}
                                </h3>
                            </div>

                            <div class="revenue-icon bg-warning-subtle text-warning">
                                <i class="bi bi-graph-up-arrow"></i>
                            </div>
                        </div>
                    </div>
                </div>

            </div>

            <!-- Location-wise Revenue -->
            <div class="card table-card">
                <div class="card-header bg-white py-3">
                    <h5 class="fw-bold mb-0">
                        <i class="bi bi-geo-alt me-2 text-primary"></i>
                        Location-wise Revenue
                    </h5>
                </div>

                <div class="card-body">

                    <div class="table-responsive">
                        <table class="table table-hover align-middle">

                            <thead class="table-light">
                                <tr>
                                    <th>S.N.</th>
                                    <th>Parking Location</th>
                                    <th>Total Revenue</th>
                                </tr>
                            </thead>

                            <tbody>

                                @forelse ($locationRevenue as $index => $location)
                                    <tr>
                                        <td>{{ $index + 1 }}</td>

                                        <td class="fw-semibold">
                                            {{ $location->location_name }}
                                        </td>

                                        <td class="text-success fw-bold">
                                            Rs. {{ number_format($location->revenue, 2) }}
                                        </td>
                                    </tr>
                                @empty
                                    <tr>
                                        <td colspan="3" class="text-center text-muted py-4">
                                            No successful payments recorded yet.
                                        </td>
                                    </tr>
                                @endforelse

                            </tbody>

                        </table>
                    </div>

                </div>
            </div>

            <p class="text-muted small mt-4">
                <i class="bi bi-info-circle"></i>
                Revenue is calculated from successful payments only.
            </p>

        </div>

    </div>
</div>

</body>
</html>
