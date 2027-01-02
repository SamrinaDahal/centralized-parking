<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Customer Dashboard | Centralized Parking</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">

    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">

    <style>
        body {
            background: #f1f5f9;
            font-family: Arial, sans-serif;
        }

        .sidebar {
            min-height: 100vh;
            background: #312e81;
            color: white;
            padding: 25px 18px;
        }

        .sidebar h4 {
            font-weight: bold;
            margin-bottom: 35px;
        }

        .sidebar a {
            display: block;
            color: #e0e7ff;
            text-decoration: none;
            padding: 12px;
            border-radius: 8px;
            margin-bottom: 8px;
        }

        .sidebar a:hover {
            background: #4338ca;
            color: white;
        }

        .main-content {
            padding: 30px;
        }

        .stat-card {
            border: none;
            border-radius: 12px;
            padding: 22px;
            box-shadow: 0 3px 12px rgba(0,0,0,0.05);
        }

        .search-card {
            background: white;
            border-radius: 12px;
            padding: 25px;
        }
    </style>
</head>

<body>

<div class="container-fluid">
    <div class="row">

        <!-- Sidebar -->
        <div class="col-md-3 col-lg-2 sidebar">

            <h4>🅿️ Parking</h4>

            <a href="{{ url('/customer/dashboard') }}">
                <i class="bi bi-speedometer2 me-2"></i> Dashboard
            </a>

            <a href="{{ url('/customer/parking-search') }}">
                <i class="bi bi-search me-2"></i> Find Parking
            </a>

            <a href="{{ url('/customer/bookings') }}">
                <i class="bi bi-calendar-check me-2"></i> My Bookings
            </a>

            <a href="{{ url('/customer/bookings') }}">
                <i class="bi bi-clock-history me-2"></i> Booking History
            </a>

            <a href="#" class="text-secondary" title="Profile feature coming soon">
                <i class="bi bi-person me-2"></i> My Profile
                <small>(Coming Soon)</small>
            </a>

            <form action="{{ url('/logout') }}" method="POST" class="mt-4">
                @csrf
                <button type="submit" class="btn btn-danger w-100">
                    <i class="bi bi-box-arrow-right me-2"></i> Logout
                </button>
            </form>

        </div>

        <!-- Main Content -->
        <div class="col-md-9 col-lg-10 main-content">

            <h2 class="fw-bold">Customer Dashboard</h2>

            <p class="text-muted">
                Welcome, {{ Auth::user()->name }}!
                Find and reserve your parking space easily.
            </p>

            <hr>

            <!-- Statistics -->
            <div class="row g-4 mt-2">

                <div class="col-md-6 col-xl-4">
                    <div class="card stat-card">
                        <h6 class="text-muted">Total Bookings</h6>
                        <h2 class="fw-bold text-primary">0</h2>
                        <small>Your parking reservations</small>
                    </div>
                </div>

                <div class="col-md-6 col-xl-4">
                    <div class="card stat-card">
                        <h6 class="text-muted">Active Bookings</h6>
                        <h2 class="fw-bold text-success">0</h2>
                        <small>Current reservations</small>
                    </div>
                </div>

                <div class="col-md-6 col-xl-4">
                    <div class="card stat-card">
                        <h6 class="text-muted">Completed Bookings</h6>
                        <h2 class="fw-bold text-warning">0</h2>
                        <small>Successfully completed</small>
                    </div>
                </div>

            </div>

            <!-- Find Parking -->
            <div class="search-card shadow-sm mt-4">

                <h4 class="fw-bold mb-2">Find Your Parking Space</h4>

                <p class="text-muted">
                    Search for available parking locations
                    and reserve your parking slot.
                </p>

                <div class="mt-3">
                    <a href="{{ url('/customer/parking-search') }}"
                       class="btn btn-primary btn-lg">

                        <i class="bi bi-search me-2"></i>
                        Search Parking

                    </a>
                </div>

            </div>

            <!-- Information -->
            <div class="card border-0 shadow-sm mt-4 p-4">

                <h5 class="fw-bold">How It Works</h5>

                <p class="text-muted mb-1">1. Search for available parking locations.</p>
                <p class="text-muted mb-1">2. Select your preferred parking slot.</p>
                <p class="text-muted mb-1">3. Book your parking space.</p>
                <p class="text-muted mb-0">4. Complete payment and get your digital pass.</p>

            </div>

        </div>
    </div>
</div>

</body>
</html>
