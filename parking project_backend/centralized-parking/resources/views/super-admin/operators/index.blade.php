<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">

    <title>Manage Operators | Centralized Parking</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.css" rel="stylesheet">
</head>

<body class="bg-light">

<div class="container py-5">

    <div class="d-flex justify-content-between align-items-center mb-4">

        <div>
            <h2 class="fw-bold">Manage Operators</h2>
            <p class="text-muted mb-0">
                Create and manage parking operator accounts.
            </p>
        </div>

        <a href="/super-admin/operators/create" class="btn btn-primary">
            <i class="bi bi-plus-circle"></i> Add New Operator
        </a>

    </div>

    <a href="/super-admin/dashboard" class="btn btn-outline-secondary mb-4">
        <i class="bi bi-arrow-left"></i> Back to Dashboard
    </a>

    @if(session('success'))
        <div class="alert alert-success alert-dismissible fade show">
            {{ session('success') }}

            <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
        </div>
    @endif

    @if($errors->any())
        <div class="alert alert-danger">
            {{ $errors->first() }}
        </div>
    @endif

    <div class="card border-0 shadow-sm">

        <div class="card-body">

            <div class="table-responsive">

                <table class="table table-hover align-middle">

                    <thead class="table-dark">
                        <tr>
                            <th>#</th>
                            <th>Operator Name</th>
                            <th>Email Address</th>
                            <th>Assigned Locations</th>
                            <th>Account Created</th>
                            <th>Actions</th>
                        </tr>
                    </thead>

                    <tbody>

                        @forelse($operators as $operator)

                            <tr>

                                <td>{{ $loop->iteration }}</td>

                                <td class="fw-semibold">
                                    {{ $operator->name }}
                                </td>

                                <td>
                                    {{ $operator->email }}
                                </td>

                                <td>
                                    @forelse($operator->assignedParkingLocations as $location)
                                        <span class="badge bg-success mb-1">
                                            {{ $location->name }}
                                        </span>
                                    @empty
                                        <span class="text-muted">
                                            Not assigned
                                        </span>
                                    @endforelse
                                </td>

                                <td>
                                    {{ $operator->created_at->format('d M Y') }}
                                </td>

                                <td>

                                    <div class="d-flex flex-wrap gap-2">

                                        <a href="/super-admin/operators/{{ $operator->id }}/assign-locations"
                                           class="btn btn-sm btn-info text-white">
                                            <i class="bi bi-geo-alt"></i> Assign
                                        </a>

                                        <a href="/super-admin/operators/{{ $operator->id }}/edit"
                                           class="btn btn-sm btn-warning">
                                            <i class="bi bi-pencil-square"></i> Edit
                                        </a>

                                        <form action="/super-admin/operators/{{ $operator->id }}"
                                              method="POST"
                                              onsubmit="return confirm('Are you sure you want to delete this operator?')">

                                            @csrf
                                            @method('DELETE')

                                            <button type="submit" class="btn btn-sm btn-danger">
                                                <i class="bi bi-trash"></i> Delete
                                            </button>

                                        </form>

                                    </div>

                                </td>

                            </tr>

                        @empty

                            <tr>
                                <td colspan="6" class="text-center text-muted py-4">
                                    No operators found. Click "Add New Operator" to create one.
                                </td>
                            </tr>

                        @endforelse

                    </tbody>

                </table>

            </div>

        </div>

    </div>

</div>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>

</body>
</html>
