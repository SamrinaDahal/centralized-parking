<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>My Locations | Parking Management</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.css" rel="stylesheet">
</head>
<body class="bg-light">

<div class="container py-5">

    <div class="d-flex justify-content-between align-items-center mb-4">
        <div>
            <h2 class="fw-bold mb-1">My Assigned Locations</h2>
            <p class="text-muted mb-0">Manage your assigned parking locations.</p>
        </div>

        <a href="{{ url('/operator/dashboard') }}" class="btn btn-outline-primary">
            <i class="bi bi-arrow-left"></i> Back to Dashboard
        </a>
    </div>

    @if(session('success'))
        <div class="alert alert-success">
            {{ session('success') }}
        </div>
    @endif

    @forelse($locations as $location)
        <div class="card border-0 shadow-sm mb-3">
            <div class="card-body p-4">

                <div class="d-flex justify-content-between align-items-start flex-wrap gap-3">

                    <div>
                        <h4 class="fw-bold">{{ $location->name }}</h4>

                        <p class="text-muted mb-2">
                            <i class="bi bi-geo-alt"></i>
                            {{ $location->address ?? 'Address not available' }}
                        </p>

                        <p class="mb-2">
                            <strong>City:</strong>
                            {{ $location->city ?? 'Not specified' }}
                        </p>

                        <p class="mb-2">
                            <strong>Parking Slots:</strong>
                            {{ $location->parking_slots_count ?? 0 }}
                        </p>

                        <span class="badge bg-success">
                            {{ ucfirst($location->status ?? 'Assigned') }}
                        </span>
                    </div>

                    <div>
                        <a href="{{ url('/operator/locations/'.$location->id.'/slots') }}"
                           class="btn btn-primary">
                            <i class="bi bi-grid"></i> Manage Parking Slots
                        </a>
                    </div>

                </div>

            </div>
        </div>
    @empty
        <div class="alert alert-info">
            No parking locations have been assigned to you yet.
        </div>
    @endforelse

</div>

</body>
</html>
