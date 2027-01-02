<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Parking Locations | Centralized Parking</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.css" rel="stylesheet">
</head>

<body class="bg-light">

<div class="container-fluid">
    <div class="row">

        <!-- Sidebar -->
        <div class="col-md-2 bg-dark text-white min-vh-100 p-4">
            <h5 class="mb-4"> <i class="bi bi-p-square-fill"></i> Parking Admin</h5>

            <a href="/super-admin/dashboard" class="text-white text-decoration-none d-block mb-3">
                <i class="bi bi-speedometer2"></i> Dashboard
            </a>

            <a href="/super-admin/locations" class="text-warning text-decoration-none d-block mb-3">
                <i class="bi bi-geo-alt"></i> Parking Locations
            </a>

            <a href="#" class="text-white text-decoration-none d-block mb-3">
                <i class="bi bi-people"></i> Manage Operators
            </a>

            <a href="#" class="text-white text-decoration-none d-block mb-3">
                <i class="bi bi-calendar-check"></i> Bookings
            </a>

            <hr>

            <form action="/logout" method="POST">
                @csrf
                <button class="btn btn-outline-light w-100">
                    <i class="bi bi-box-arrow-right"></i> Logout
                </button>
            </form>
        </div>

        <!-- Main Content -->
        <div class="col-md-10 p-4">

            <div class="d-flex justify-content-between align-items-center mb-4">
                <div>
                    <h3 class="fw-bold">Parking Locations</h3>
                    <p class="text-muted">Manage all parking locations in the system.</p>
                </div>

                <a href="/super-admin/locations/create" class="btn btn-primary">
                    <i class="bi bi-plus-circle"></i> Add New Location
                </a>
            </div>

            <!-- Success Message -->
            @if(session('success'))
                <div class="alert alert-success alert-dismissible fade show">
                    {{ session('success') }}
                    <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
                </div>
            @endif

            <!-- Location Table -->
            <div class="card shadow-sm border-0">
                <div class="card-body">

                    <div class="table-responsive">
                        <table class="table table-hover align-middle">

                            <thead class="table-dark">
                                <tr>
                                    <th>#</th>
                                    <th>Location Name</th>
                                    <th>Address</th>
                                    <th>City</th>
                                    <th>Contact</th>
                                    <th>Status</th>
                                    <th>Actions</th>
                                </tr>
                            </thead>

                            <tbody>

                                @forelse($locations as $location)

                                    <tr>
                                        <td>{{ $loop->iteration }}</td>

                                        <td class="fw-semibold">
                                            {{ $location->name }}
                                        </td>

                                        <td>{{ $location->address }}</td>

                                        <td>{{ $location->city }}</td>

                                        <td>{{ $location->contact_number ?? 'N/A' }}</td>

                                        <td>
                                            @if($location->status == 'approved')
                                                <span class="badge bg-success">Approved</span>
                                            @elseif($location->status == 'rejected')
                                                <span class="badge bg-danger">Rejected</span>
                                            @elseif($location->status == 'inactive')
                                                <span class="badge bg-secondary">Inactive</span>
                                            @else
                                                <span class="badge bg-warning text-dark">Pending</span>
                                            @endif
                                        </td>

                                        <td>
                                            <div class="d-flex gap-2">

                                                <a href="/super-admin/locations/{{ $location->id }}/edit"
                                                   class="btn btn-sm btn-warning">
                                                    <i class="bi bi-pencil"></i>
                                                </a>

                                                @if($location->status != 'approved')
                                                    <form action="/super-admin/locations/{{ $location->id }}/approve"
                                                          method="POST">
                                                        @csrf
                                                        @method('PATCH')
                                                        <button class="btn btn-sm btn-success">
                                                            <i class="bi bi-check-lg"></i>
                                                        </button>
                                                    </form>
                                                @endif

                                                @if($location->status != 'rejected')
                                                    <form action="/super-admin/locations/{{ $location->id }}/reject"
                                                          method="POST">
                                                        @csrf
                                                        @method('PATCH')
                                                        <button class="btn btn-sm btn-secondary">
                                                            <i class="bi bi-x-lg"></i>
                                                        </button>
                                                    </form>
                                                @endif

                                                <form action="/super-admin/locations/{{ $location->id }}"
                                                      method="POST"
                                                      onsubmit="return confirm('Are you sure you want to delete this location?')">
                                                    @csrf
                                                    @method('DELETE')
                                                    <button class="btn btn-sm btn-danger">
                                                        <i class="bi bi-trash"></i>
                                                    </button>
                                                </form>

                                            </div>
                                        </td>
                                    </tr>

                                @empty

                                    <tr>
                                        <td colspan="7" class="text-center text-muted py-5">
                                            <i class="bi bi-geo-alt fs-1"></i>
                                            <p class="mt-2">No parking locations found.</p>
                                            <p>Add your first parking location to get started.</p>
                                        </td>
                                    </tr>

                                @endforelse

                            </tbody>
                        </table>
                    </div>

                </div>
            </div>

        </div>
    </div>
</div>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>

</body>
</html>
