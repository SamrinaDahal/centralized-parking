<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Payment | Centralized Parking</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
</head>
<body class="bg-light">

<div class="container py-5">
    <div class="card shadow mx-auto" style="max-width: 650px;">
        <div class="card-header bg-primary text-white">
            <h4 class="mb-0">Parking Payment</h4>
        </div>

        <div class="card-body">

            <h5 class="mb-3">Booking Details</h5>

            <p><strong>Booking Code:</strong> {{ $booking->booking_code }}</p>
            <p><strong>Parking Location:</strong> {{ $booking->parkingSlot->parkingLocation->name }}</p>
            <p><strong>Parking Slot:</strong> {{ $booking->parkingSlot->slot_number }}</p>
            <p><strong>Vehicle Number:</strong> {{ $booking->vehicle_number }}</p>

            <hr>

            <h4 class="text-success mb-4">
                Total Amount: Rs. {{ number_format($booking->total_amount, 2) }}
            </h4>

            <form action="{{ url('/customer/payments/' . $booking->id) }}" method="POST">
                @csrf

                <label class="form-label fw-bold">Select Payment Method</label>

                <div class="form-check border rounded p-3 mb-2">
                    <input class="form-check-input" type="radio"
                        name="payment_method" value="esewa" required>
                    <label class="form-check-label">eSewa</label>
                </div>

                <div class="form-check border rounded p-3 mb-2">
                    <input class="form-check-input" type="radio"
                        name="payment_method" value="khalti">
                    <label class="form-check-label">Khalti</label>
                </div>

                <div class="form-check border rounded p-3 mb-2">
                    <input class="form-check-input" type="radio"
                        name="payment_method" value="card">
                    <label class="form-check-label">Debit / Credit Card</label>
                </div>

                <div class="form-check border rounded p-3 mb-4">
                    <input class="form-check-input" type="radio"
                        name="payment_method" value="cash">
                    <label class="form-check-label">Cash at Parking Counter</label>
                </div>

                @if ($errors->any())
                    <div class="alert alert-danger">
                        @foreach ($errors->all() as $error)
                            <p class="mb-0">{{ $error }}</p>
                        @endforeach
                    </div>
                @endif

                <button type="submit" class="btn btn-success w-100">
                    Confirm Demo Payment
                </button>

                <a href="{{ url('/customer/bookings') }}"
                   class="btn btn-outline-secondary w-100 mt-2">
                    Back to My Bookings
                </a>

            </form>

            <p class="text-muted small mt-3 mb-0">
                Note: This is a simulated payment for project demonstration.
                No real money will be charged.
            </p>

        </div>
    </div>
</div>

</body>
</html>
