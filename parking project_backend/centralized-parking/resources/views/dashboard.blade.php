
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Dashboard | Centralized Parking</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">

    <style>
        body {
            background: #f1f5f9;
            font-family: Arial, sans-serif;
        }

        .navbar {
            background: #1e3a8a;
        }

        .dashboard-card {
            background: white;
            border: none;
            border-radius: 15px;
            padding: 25px;
            box-shadow: 0 4px 15px rgba(0,0,0,0.05);
            height: 100%;
        }

        .card-icon {
            font-size: 35px;
        }

        .btn-primary {
            background: #2563eb;
            border: none;
        }
    </style>
</head>

<body>

<nav class="navbar navbar-dark px-4 py-3">
    <span class="navbar-brand fw-bold">🅿️ Centralized Parking</span>

    <form action="{{ url('/logout') }}" method="POST">
        @csrf
        <button type="submit" class="btn btn-light btn-sm">
            Logout
        </button>
    </form>
</nav>

<div class="container py-5">

    <h2 class="fw-bold">Welcome, {{ Auth::user()->name }}!</h2>
    <p class="text-muted">Manage your parking activities from here.</p>

    <div class="row g-4 mt-3">

        <div class="col-md-4">
            <div class="dashboard-card">
                <div class="card-icon">🔍</div>
                <h5 class="mt-3">Search Parking</h5>
                <p class="text-muted">Find available parking locations and slots.</p>
                <button class="btn btn-primary" disabled>
                    Coming Soon
                </button>
            </div>
        </div>

        <div class="col-md-4">
            <div class="dashboard-card">
                <div class="card-icon">🚗</div>
                <h5 class="mt-3">My Bookings</h5>
                <p class="text-muted">View and manage your parking bookings.</p>
                <button class="btn btn-primary" disabled>
                    Coming Soon
                </button>
            </div>
        </div>

        <div class="col-md-4">
            <div class="dashboard-card">
                <div class="card-icon">📋</div>
                <h5 class="mt-3">Booking History</h5>
                <p class="text-muted">Check your previous parking records.</p>
                <button class="btn btn-primary" disabled>
                    Coming Soon
                </button>
            </div>
        </div>

    </div>

</div>

</body>
