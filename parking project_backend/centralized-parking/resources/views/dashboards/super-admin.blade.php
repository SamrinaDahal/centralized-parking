<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <meta name="csrf-token" content="{{ csrf_token() }}">

    <title>Super Admin Dashboard | Centralized Parking</title>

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
            padding: 20px 10px;
        }

        .sidebar h5 {
            font-weight: bold;
            margin-bottom: 30px;
        }

        .sidebar a {
            display: block;
            color: white;
            text-decoration: none;
            padding: 12px 10px;
            border-radius: 6px;
            margin-bottom: 8px;
            font-size: 14px;
        }

        .sidebar a:hover,
        .sidebar a.active {
            background: #3158b7;
        }

        .main-content {
            padding: 30px;
        }

        .dashboard-card {
            border: none;
            border-radius: 12px;
            box-shadow: 0 3px 12px rgba(0,0,0,0.05);
            height: 100%;
            transition: 0.2s;
        }

        .dashboard-card:hover {
            transform: translateY(-3px);
        }

        .dashboard-card i {
            font-size: 25px;
            margin-bottom: 15px;
        }

        .dashboard-card h6 {
            font-weight: bold;
        }

        .dashboard-card p {
            color: #6c757d;
            font-size: 13px;
        }

        .dashboard-card a {
            color: #172554;
            font-weight: bold;
            font-size: 13px;
            text-decoration: none;
        }

        .welcome-card {
            background: white;
            padding: 25px;
            border-radius: 12px;
            margin-bottom: 25px;
            box-shadow: 0 3px 12px rgba(0,0,0,0.04);
        }

        @media (max-width: 767px) {
            .sidebar {
                min-height: auto;
            }

            .main-content {
                padding: 20px 12px;
            }
        }
    </style>
</head>

<body>

<div class="container-fluid">
    <div class="row">

        <!-- Sidebar -->
        <div class="col-md-3 col-lg-3 col-xl-2 sidebar">

            <h5>
                <i class="bi bi-p-square-fill"></i>
                Parking Admin
            </h5>

            <a href="/super-admin/dashboard" class="active">
                <i class="bi bi-speedometer2"></i>
                Dashboard
            </a>

            <a href="/super-admin/locations">
                <i class="bi bi-geo-alt"></i>
                Parking Locations
            </a>

            <a href="/super-admin/operators">
                <i class="bi bi-person-badge"></i>
                Manage Operators
            </a>

            <a href="/super-admin/customers">
                <i class="bi bi-people"></i>
                Manage Customers
            </a>

            <a href="/super-admin/reports">
                <i class="bi bi-bar-chart-line"></i>
                Reports
            </a>

            <a href="/super-admin/payments">
                <i class="bi bi-credit-card"></i>
                Payment Management
            </a>

            <hr class="border-light">

            <form action="/logout" method="POST">
                @csrf
                <button type="submit" class="btn btn-danger w-100 text-start">
                    <i class="bi bi-box-arrow-right"></i>
                    Logout
                </button>
            </form>

        </div>

        <!-- Main Content -->
        <div class="col-md-9 col-lg-9 col-xl-10 main-content">

            <h2 class="fw-bold mb-1">Super Admin Dashboard</h2>

            <p class="text-muted mb-4">
                Welcome, Super Admin! Manage your entire parking management system.
            </p>

            <!-- Welcome Section -->
            <div class="welcome-card">
                <h5 class="fw-bold">
                    Welcome to Centralized Parking System
                </h5>

                <p class="text-muted mb-0">
                    From here, the Super Admin can manage parking locations,
                    operators, customers and view system reports and payments.
                </p>
            </div>

            <!-- Dashboard Cards -->
            <div class="row g-4">

                <!-- Parking Locations -->
                <div class="col-md-6 col-xl-4">
                    <div class="card dashboard-card">
                        <div class="card-body p-4">
                            <i class="bi bi-geo-alt text-primary"></i>

                            <h6>Parking Locations</h6>

                            <p>
                                Add, edit, approve and manage parking locations.
                            </p>

                            <a href="/super-admin/locations">
                                Manage Locations →
                            </a>
                        </div>
                    </div>
                </div>

                <!-- Operators -->
                <div class="col-md-6 col-xl-4">
                    <div class="card dashboard-card">
                        <div class="card-body p-4">
                            <i class="bi bi-person-vcard text-success"></i>

                            <h6>Manage Operators</h6>

                            <p>
                                Create operator accounts and assign parking locations.
                            </p>

                            <a href="/super-admin/operators">
                                Manage Operators →
                            </a>
                        </div>
                    </div>
                </div>

                <!-- Customers -->
                <div class="col-md-6 col-xl-4">
                    <div class="card dashboard-card">
                        <div class="card-body p-4">
                            <i class="bi bi-people text-info"></i>

                            <h6>Manage Customers</h6>

                            <p>
                                View registered customers and their booking details.
                            </p>

                            <a href="/super-admin/customers">
                                Manage Customers →
                            </a>
                        </div>
                    </div>
                </div>

                <!-- Reports -->
                <div class="col-md-6 col-xl-4">
                    <div class="card dashboard-card">
                        <div class="card-body p-4">
                            <i class="bi bi-bar-chart-line text-warning"></i>

                            <h6>System Reports</h6>

                            <p>
                                View customers, operators, bookings, slots and revenue.
                            </p>

                            <a href="/super-admin/reports">
                                View Reports →
                            </a>
                        </div>
                    </div>
                </div>

                <!-- Payment Management -->
                <div class="col-md-6 col-xl-4">
                    <div class="card dashboard-card">
                        <div class="card-body p-4">
                            <i class="bi bi-credit-card text-success"></i>

                            <h6>Payment Management</h6>

                            <p>
                                Monitor customer payments, transactions and refunds.
                            </p>

                            <a href="/super-admin/payments">
                                Manage Payments →
                            </a>
                        </div>
                    </div>
                </div>

            </div>

            <!-- System Overview -->
            <div class="welcome-card mt-4">
                <h6 class="fw-bold">System Overview</h6>

                <p class="text-muted mb-0">
                    The centralized system allows the Super Admin to monitor
                    parking operations, manage multiple parking locations
                    and review overall system performance.
                </p>
            </div>

            <div class="text-center text-muted mt-4">
                <small>Centralized Parking Management System</small>
            </div>

        </div>

    </div>
</div>

</body>
</html>
