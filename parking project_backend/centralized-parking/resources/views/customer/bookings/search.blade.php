<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Find Parking | Centralized Parking</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.css" rel="stylesheet">
    <style>
        body { background: #f4f6fa; font-family: Arial, sans-serif; }
        .main-content { padding: 35px; }
        .parking-card {
            border: none;
            border-radius: 14px;
            box-shadow: 0 3px 12px rgba(0,0,0,0.05);
            transition: 0.2s;
        }
        .parking-card:hover { transform: translateY(-3px); }
        .slot-card {
            border: 1px solid #e5e7eb;
            border-radius: 10px;
            padding: 15px;
        }
    </style>
</head>
<body>

<div class="container-fluid main-content">

    <div class="d-flex justify-content-between align-items-center mb-4 flex-wrap gap-3">
        <div>
            <h2 class="fw-bold">Find Parking</h2>
            <p class="text-muted mb-0">Find available parking spaces near your destination.</p>
        </div>

        <div>
            <a href="/customer/dashboard" class="btn btn-outline-secondary me-2">
                <i class="bi bi-arrow-left"></i> Dashboard
            </a>

            <a href="/customer/bookings" class="btn btn-primary">
                <i class="bi bi-calendar-check"></i> My Bookings
            </a>
        </div>
    </div>

    @if(session('success'))
        <div class="alert alert-success">{{ session('success') }}</div>
    @endif

    <div class="row g-4">

        @forelse($locations as $location)

            <div class="col-md-6 col-lg-4">

                <div class="card parking-card h-100 p-3">

                    <div class="d-flex align-items-center mb-3">
                        <div class="bg-primary-subtle text-primary rounded p-3 me-3">
                            <i class="bi bi-building fs-3"></i>
                        </div>

                        <div>
                            <h5 class="fw-bold mb-1">{{ $location->name }}</h5>
                            <span class="badge bg-success">Approved</span>
                        </div>
                    </div>

                    <p class="text-muted mb-2">
                        <i class="bi bi-geo-alt me-2"></i>
                        {{ $location->address }}, {{ $location->city }}
                    </p>

                    <hr>

                    <h6 class="fw-bold mb-3">
                        <i class="bi bi-car-front text-primary me-2"></i>
                        Available Parking Slots
                    </h6>

                    @forelse($location->parkingSlots as $slot)

                        <div class="slot-card mb-3">

                            <div class="d-flex justify-content-between align-items-center mb-2">
                                <strong>{{ $slot->slot_number }}</strong>
                                <span class="badge bg-success">Available</span>
                            </div>

                            <p class="mb-2 text-muted">
                                Vehicle: {{ ucfirst($slot->vehicle_type) }}
                            </p>

                            <p class="mb-3 fw-semibold">
                                Rs. {{ number_format($slot->price_per_hour, 2) }}/hour
                            </p>

                            <div class="d-grid">
                                <a href="/customer/bookings/create/{{ $slot->id }}"
                                   class="btn btn-primary btn-sm">
                                    <i class="bi bi-calendar-plus me-1"></i>
                                    Book This Slot
                                </a>
                            </div>

                        </div>

                    @empty

                        <div class="alert alert-warning mb-0">
                            No available parking slots at this location.
                        </div>

                    @endforelse

                </div>

            </div>

        @empty

            <div class="col-12">
                <div class="alert alert-info text-center p-4">
                    <i class="bi bi-info-circle fs-2 d-block mb-2"></i>
                    No approved parking locations are currently available.
                </div>
            </div>

        @endforelse

    </div>

</div>

</body>
</html>
