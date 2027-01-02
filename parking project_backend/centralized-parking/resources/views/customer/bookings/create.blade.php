<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Book Parking | Centralized Parking</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.css" rel="stylesheet">
    <style>
        body {
            background: #f4f6fa;
            font-family: Arial, sans-serif;
        }
        .main-content {
            max-width: 850px;
            margin: 40px auto;
        }
        .booking-card {
            border: none;
            border-radius: 15px;
            box-shadow: 0 3px 15px rgba(0,0,0,0.06);
        }
    </style>
</head>
<body>

<div class="container main-content">

    <div class="mb-4">
        <a href="/customer/parking-search" class="btn btn-outline-secondary">
            <i class="bi bi-arrow-left"></i> Back to Parking Search
        </a>
    </div>

    <div class="card booking-card p-4">

        <h2 class="fw-bold mb-2">Book Your Parking Slot</h2>
        <p class="text-muted">Enter your vehicle and booking details.</p>

        <hr>

        <div class="bg-light rounded p-3 mb-4">
            <h5 class="fw-bold">{{ $slot->parkingLocation->name }}</h5>
            <p class="text-muted mb-2">
                <i class="bi bi-geo-alt"></i>
                {{ $slot->parkingLocation->address }},
                {{ $slot->parkingLocation->city }}
            </p>

            <div class="row">
                <div class="col-md-4">
                    <strong>Slot:</strong> {{ $slot->slot_number }}
                </div>
                <div class="col-md-4">
                    <strong>Vehicle:</strong> {{ ucfirst($slot->vehicle_type) }}
                </div>
                <div class="col-md-4">
                    <strong>Price:</strong>
                    Rs. {{ number_format($slot->price_per_hour, 2) }}/hour
                </div>
            </div>
        </div>

        @if($errors->any())
            <div class="alert alert-danger">
                <ul class="mb-0">
                    @foreach($errors->all() as $error)
                        <li>{{ $error }}</li>
                    @endforeach
                </ul>
            </div>
        @endif

        <form action="/customer/bookings/store/{{ $slot->id }}" method="POST">
            @csrf

            <div class="mb-3">
                <label class="form-label fw-semibold">Vehicle Number</label>
                <input
                    type="text"
                    name="vehicle_number"
                    class="form-control"
                    placeholder="Example: BA 1 PA 1234"
                    value="{{ old('vehicle_number') }}"
                    maxlength="30"
                    required
                >
            </div>

            <div class="mb-3">
                <label class="form-label fw-semibold">Booking Date</label>
                <input
                    type="date"
                    name="booking_date"
                    class="form-control"
                    min="{{ date('Y-m-d') }}"
                    value="{{ old('booking_date') }}"
                    required
                >
            </div>

            <div class="mb-3">
                <label class="form-label fw-semibold">Starting Time</label>
                <input
                    type="time"
                    name="start_time"
                    class="form-control"
                    value="{{ old('start_time') }}"
                    required
                >
            </div>

            <div class="mb-4">
                <label class="form-label fw-semibold">Parking Duration (Hours)</label>
                <input
                    type="number"
                    name="duration_hours"
                    class="form-control"
                    min="1"
                    max="24"
                    step="0.5"
                    value="{{ old('duration_hours', 1) }}"
                    required
                >
                <small class="text-muted">Minimum 1 hour, maximum 24 hours.</small>
            </div>

            <div class="bg-primary-subtle rounded p-3 mb-4">
                <div class="d-flex justify-content-between">
                    <span>Price per hour</span>
                    <strong>Rs. {{ number_format($slot->price_per_hour, 2) }}</strong>
                </div>
                <div class="d-flex justify-content-between mt-2">
                    <span>Selected duration</span>
                    <strong id="durationDisplay">1 hour</strong>
                </div>
                <hr>
                <div class="d-flex justify-content-between">
                    <strong>Estimated Total</strong>
                    <h4 class="fw-bold text-primary mb-0" id="totalDisplay">
                        Rs. {{ number_format($slot->price_per_hour, 2) }}
                    </h4>
                </div>
            </div>

            <div class="d-grid">
                <button type="submit" class="btn btn-primary btn-lg">
                    <i class="bi bi-check-circle me-2"></i>
                    Confirm Booking
                </button>
            </div>

        </form>
    </div>
</div>

<script>
    const pricePerHour = {{ (float) $slot->price_per_hour }};
    const durationInput = document.querySelector('[name="duration_hours"]');
    const durationDisplay = document.getElementById('durationDisplay');
    const totalDisplay = document.getElementById('totalDisplay');

    function updateTotal() {
        const duration = parseFloat(durationInput.value) || 0;
        const total = duration * pricePerHour;

        durationDisplay.textContent = duration + (duration === 1 ? ' hour' : ' hours');

        totalDisplay.textContent = 'Rs. ' + total.toFixed(2);
    }

    durationInput.addEventListener('input', updateTotal);
    updateTotal();
</script>

</body>
</html>
