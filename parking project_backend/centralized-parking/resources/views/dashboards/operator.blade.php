<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Operator Dashboard | Centralized Parking</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.css" rel="stylesheet">

    <style>
        body {
            background: #f4f6f9;
            font-family: Arial, sans-serif;
        }

        .sidebar {
            min-height: 100vh;
            background: #172554;
            color: white;
            padding: 25px 15px;
        }

        .sidebar h4 {
            font-weight: bold;
            margin-bottom: 30px;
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

        .stat-card,
        .location-card {
            border: none;
            border-radius: 12px;
            box-shadow: 0 3px 12px rgba(0,0,0,0.06);
        }

        @media (max-width: 767px) {
            .sidebar {
                min-height: auto;
            }

            .main-content {
                padding: 18px;
            }
        }
    </style>
</head>

<body>

<div class="container-fluid">
    <div class="row">

        <!-- Sidebar -->
        <div class="col-md-3 col-lg-2 sidebar">

            <h4>
                <i class="bi bi-p-square-fill"></i>
                Parking System
            </h4>

            <a href="{{ url('/operator/dashboard') }}" class="active">
                <i class="bi bi-speedometer2 me-2"></i>
                Dashboard
            </a>

            <a href="{{ url('/operator/locations') }}">
                <i class="bi bi-geo-alt me-2"></i>
                My Locations
            </a>

            <a href="{{ url('/operator/locations') }}">
                <i class="bi bi-grid me-2"></i>
                Parking Slots
            </a>

            <a href="{{ url('/operator/bookings') }}">
                <i class="bi bi-calendar-check me-2"></i>
                Bookings
            </a>

            <a href="{{ url('/operator/revenue') }}">
                <i class="bi bi-cash-stack me-2"></i>
                Revenue
            </a>

            <hr class="border-light">

            <!-- Logout -->
            <form action="{{ url('/logout') }}" method="POST">
                @csrf

                <button type="submit" class="btn btn-outline-light w-100">
                    <i class="bi bi-box-arrow-right me-2"></i>
                    Logout
                </button>
            </form>

        </div>

        <!-- Main Content -->
        <div class="col-md-9 col-lg-10 main-content">

            <!-- Header -->
            <div class="d-flex justify-content-between align-items-center mb-4 flex-wrap">

                <div>
                    <h2 class="fw-bold">Operator Dashboard</h2>

                    <p class="text-muted">
                        Welcome, {{ auth()->user()->name }}!
                    </p>
                </div>

                <span class="badge bg-primary fs-6">
                    Parking Operator
                </span>

            </div>

            <!-- Statistics -->
            <div class="row g-4 mb-4">

                <div class="col-md-6">
                    <div class="card stat-card p-4">

                        <div class="d-flex justify-content-between">

                            <div>
                                <p class="text-muted mb-1">
                                    Assigned Locations
                                </p>

                                <h2 class="fw-bold">
                                    {{ $locations->count() }}
                                </h2>
                            </div>

                            <i class="bi bi-geo-alt-fill text-primary fs-1"></i>

                        </div>

                    </div>
                </div>

                <div class="col-md-6">
                    <div class="card stat-card p-4">

                        <div class="d-flex justify-content-between">

                            <div>
                                <p class="text-muted mb-1">
                                    Total Parking Slots
                                </p>

                                <h2 class="fw-bold">
                                    {{ $locations->sum('parking_slots_count') }}
                                </h2>
                            </div>

                            <i class="bi bi-grid-3x3-gap-fill text-success fs-1"></i>

                        </div>

                    </div>
                </div>

            </div>

            <!-- Assigned Locations -->
            <div class="card location-card p-4">

                <div class="d-flex justify-content-between align-items-center mb-3 flex-wrap gap-2">

                    <div>
                        <h4 class="fw-bold mb-1">
                            My Assigned Parking Locations
                        </h4>

                        <p class="text-muted mb-0">
                            Overview of your assigned parking locations.
                        </p>
                    </div>

                    <a href="{{ url('/operator/locations') }}" class="btn btn-primary">
                        View All Locations
                    </a>

                </div>

                @forelse($locations as $location)

                    <div class="border rounded p-3 mb-3">

                        <div class="d-flex justify-content-between align-items-center flex-wrap gap-3">

                            <div>

                                <h5 class="fw-bold mb-1">
                                    {{ $location->name }}
                                </h5>

                                <p class="text-muted mb-1">
                                    <i class="bi bi-geo-alt"></i>
                                    {{ $location->address ?? 'Address not available' }}
                                </p>

                                <p class="mb-1">
                                    <strong>City:</strong>
                                    {{ $location->city ?? 'Not specified' }}
                                </p>

                                <p class="mb-1">
                                    <strong>Parking Slots:</strong>
                                    {{ $location->parking_slots_count ?? 0 }}
                                </p>

                                <span class="badge bg-success">
                                    {{ ucfirst($location->status ?? 'Approved') }}
                                </span>

                            </div>

                            <a href="{{ url('/operator/locations/'.$location->id.'/slots') }}"
                               class="btn btn-outline-primary">

                                <i class="bi bi-grid"></i>
                                Manage Parking Slots

                            </a>

                        </div>

                    </div>

                @empty

                    <div class="alert alert-info">
                        No parking locations have been assigned to you yet.
                    </div>

                @endforelse

            </div>

        </div>

    </div>
</div>

</body>
</html>
