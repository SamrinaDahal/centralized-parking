<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Parking Slots | Centralized Parking</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.css" rel="stylesheet">

    <style>
        body {
            background: #f4f6fa;
            font-family: Arial, sans-serif;
        }

        .main-content {
            padding: 35px;
        }

        .content-card {
            background: white;
            border: none;
            border-radius: 14px;
            box-shadow: 0 3px 12px rgba(0,0,0,0.05);
        }
    </style>
</head>

<body>

<div class="container-fluid main-content">

    <div class="d-flex justify-content-between align-items-center mb-4 flex-wrap gap-3">
        <div>
            <h2 class="fw-bold">Parking Slot Management</h2>
            <p class="text-muted mb-0">
                Manage slots for {{ $location->name }}
            </p>
        </div>

        <div>
            <a href="/operator/dashboard" class="btn btn-outline-secondary me-2">
                <i class="bi bi-arrow-left"></i> Dashboard
            </a>

            <a href="/operator/locations/{{ $location->id }}/slots/create"
               class="btn btn-primary">
                <i class="bi bi-plus-circle"></i> Add New Slot
            </a>
        </div>
    </div>

    @if(session('success'))
        <div class="alert alert-success">
            {{ session('success') }}
        </div>
    @endif

    @if($errors->any())
        <div class="alert alert-danger">
            <ul class="mb-0">
                @foreach($errors->all() as $error)
                    <li>{{ $error }}</li>
                @endforeach
            </ul>
        </div>
    @endif

    <div class="card content-card p-4">

        <h5 class="fw-bold mb-3">
            <i class="bi bi-car-front-fill text-primary"></i>
            All Parking Slots
        </h5>

        <div class="table-responsive">
            <table class="table table-hover align-middle">

                <thead class="table-light">
                    <tr>
                        <th>#</th>
                        <th>Slot Number</th>
                        <th>Vehicle Type</th>
                        <th>Price Per Hour</th>
                        <th>Status</th>
                        <th>Actions</th>
                    </tr>
                </thead>

                <tbody>

                    @forelse($slots as $slot)

                        <tr>
                            <td>{{ $loop->iteration }}</td>

                            <td class="fw-bold">
                                {{ $slot->slot_number }}
                            </td>

                            <td>
                                {{ ucfirst($slot->vehicle_type) }}
                            </td>

                            <td>
                                Rs. {{ number_format($slot->price_per_hour, 2) }}
                            </td>

                            <td>
                                @if($slot->status === 'available')
                                    <span class="badge bg-success">Available</span>
                                @elseif($slot->status === 'occupied')
                                    <span class="badge bg-danger">Occupied</span>
                                @elseif($slot->status === 'reserved')
                                    <span class="badge bg-warning text-dark">Reserved</span>
                                @else
                                    <span class="badge bg-secondary">Maintenance</span>
                                @endif
                            </td>

                            <td>
                                <a href="/operator/locations/{{ $location->id }}/slots/{{ $slot->id }}/edit"
                                   class="btn btn-sm btn-outline-primary">
                                    <i class="bi bi-pencil"></i> Edit
                                </a>

                                <form action="/operator/locations/{{ $location->id }}/slots/{{ $slot->id }}"
                                      method="POST"
                                      class="d-inline"
                                      onsubmit="return confirm('Are you sure you want to delete this slot?')">

                                    @csrf
                                    @method('DELETE')

                                    <button type="submit" class="btn btn-sm btn-outline-danger">
                                        <i class="bi bi-trash"></i> Delete
                                    </button>
                                </form>
                            </td>
                        </tr>

                    @empty

                        <tr>
                            <td colspan="6" class="text-center py-4 text-muted">
                                <i class="bi bi-inbox fs-2 d-block mb-2"></i>
                                No parking slots added yet.
                            </td>
                        </tr>

                    @endforelse

                </tbody>

            </table>
        </div>

    </div>

</div>

</body>
</html>
