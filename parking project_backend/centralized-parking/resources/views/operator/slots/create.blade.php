<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Add Parking Slot | Centralized Parking</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.css" rel="stylesheet">

    <style>
        body {
            background: #f4f6fa;
            font-family: Arial, sans-serif;
        }

        .main-content {
            max-width: 750px;
            margin: 50px auto;
        }

        .form-card {
            background: white;
            border: none;
            border-radius: 15px;
            box-shadow: 0 3px 15px rgba(0,0,0,0.06);
        }

        .form-label {
            font-weight: 600;
        }
    </style>
</head>

<body>

<div class="container main-content">

    <div class="card form-card p-4 p-md-5">

        <div class="mb-4">
            <h2 class="fw-bold">
                <i class="bi bi-plus-circle text-primary"></i>
                Add New Parking Slot
            </h2>

            <p class="text-muted mb-0">
                Parking Location: <strong>{{ $location->name }}</strong>
            </p>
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

        <form action="/operator/locations/{{ $location->id }}/slots" method="POST">

            @csrf

            <!-- Slot Number -->
            <div class="mb-3">
                <label class="form-label">Slot Number</label>

                <input
                    type="text"
                    name="slot_number"
                    class="form-control"
                    placeholder="Example: A01, A02, B01"
                    value="{{ old('slot_number') }}"
                    required
                >
            </div>

            <!-- Vehicle Type -->
            <div class="mb-3">
                <label class="form-label">Vehicle Type</label>

                <select name="vehicle_type" class="form-select" required>
                    <option value="">Select Vehicle Type</option>
                    <option value="car" {{ old('vehicle_type') == 'car' ? 'selected' : '' }}>Car</option>
                    <option value="bike" {{ old('vehicle_type') == 'bike' ? 'selected' : '' }}>Bike</option>
                    <option value="scooter" {{ old('vehicle_type') == 'scooter' ? 'selected' : '' }}>Scooter</option>
                </select>
            </div>

            <!-- Price -->
            <div class="mb-3">
                <label class="form-label">Price Per Hour (Rs.)</label>

                <input
                    type="number"
                    name="price_per_hour"
                    class="form-control"
                    placeholder="Example: 50"
                    min="0.01"
                    step="0.01"
                    value="{{ old('price_per_hour') }}"
                    required
                >
            </div>

            <!-- Status -->
            <div class="mb-4">
                <label class="form-label">Slot Status</label>

                <select name="status" class="form-select" required>
                    <option value="available" {{ old('status', 'available') == 'available' ? 'selected' : '' }}>Available</option>
                    <option value="occupied" {{ old('status') == 'occupied' ? 'selected' : '' }}>Occupied</option>
                    <option value="reserved" {{ old('status') == 'reserved' ? 'selected' : '' }}>Reserved</option>
                    <option value="maintenance" {{ old('status') == 'maintenance' ? 'selected' : '' }}>Maintenance</option>
                </select>
            </div>

            <!-- Buttons -->
            <div class="d-flex gap-2">

                <button type="submit" class="btn btn-primary px-4">
                    <i class="bi bi-check-circle"></i>
                    Save Parking Slot
                </button>

                <a href="/operator/locations/{{ $location->id }}/slots"
                   class="btn btn-outline-secondary px-4">
                    Cancel
                </a>

            </div>

        </form>

    </div>

</div>

</body>
</html>
