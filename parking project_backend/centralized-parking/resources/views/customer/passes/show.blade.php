<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Digital Parking Pass | Centralized Parking</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.css" rel="stylesheet">

    <style>
        body {
            background: #f4f6fa;
            font-family: Arial, sans-serif;
        }

        .pass-card {
            max-width: 650px;
            margin: 40px auto;
            border: none;
            border-radius: 18px;
            overflow: hidden;
            box-shadow: 0 5px 20px rgba(0,0,0,0.08);
        }

        .pass-header {
            background: #0d6efd;
            color: white;
            padding: 25px;
            text-align: center;
        }

        .pass-body {
            padding: 30px;
        }

        .detail-row {
            display: flex;
            justify-content: space-between;
            gap: 15px;
            padding: 12px 0;
            border-bottom: 1px solid #eee;
        }

        .detail-label {
            color: #6c757d;
        }

        .detail-value {
            font-weight: bold;
            text-align: right;
        }

        .booking-code {
            background: #eaf2ff;
            padding: 15px;
            border-radius: 10px;
            text-align: center;
            margin-bottom: 20px;
        }

        .pass-footer {
            background: #f8f9fa;
            padding: 18px;
            text-align: center;
        }

        @media print {
            body {
                background: white;
            }

            .no-print {
                display: none !important;
            }

            .pass-card {
                box-shadow: none;
                margin: 0 auto;
            }
        }
    </style>
</head>

<body>

<div class="container">

    <div class="card pass-card">

        <div class="pass-header">
            <i class="bi bi-p-circle-fill fs-1"></i>
            <h3 class="fw-bold mt-2">CENTRALIZED PARKING</h3>
            <p class="mb-0">Digital Parking Pass</p>
        </div>

        <div class="pass-body">

            <div class="text-center mb-3">
                <span class="badge bg-success fs-6">
                    <i class="bi bi-check-circle"></i> Booking Confirmed
                </span>
            </div>

            <div class="booking-code">
                <small class="text-muted">BOOKING CODE</small>
                <h4 class="fw-bold text-primary mb-0">
                    {{ $booking->booking_code }}
                </h4>
            </div>

            <h5 class="fw-bold mb-3">Customer Details</h5>

            <div class="detail-row">
                <span class="detail-label">Customer Name</span>
                <span class="detail-value">{{ $booking->user->name }}</span>
            </div>

            <div class="detail-row">
                <span class="detail-label">Email</span>
                <span class="detail-value">{{ $booking->user->email }}</span>
            </div>

            <hr>

            <h5 class="fw-bold mb-3">Parking Details</h5>

            <div class="detail-row">
                <span class="detail-label">Parking Location</span>
                <span class="detail-value">
                    {{ $booking->parkingSlot->parkingLocation->name }}
                </span>
            </div>

            <div class="detail-row">
                <span class="detail-label">Address</span>
                <span class="detail-value">
                    {{ $booking->parkingSlot->parkingLocation->address }}
                </span>
            </div>

            <div class="detail-row">
                <span class="detail-label">Parking Slot</span>
                <span class="detail-value">
                    {{ $booking->parkingSlot->slot_number }}
                </span>
            </div>

            <div class="detail-row">
                <span class="detail-label">Vehicle Number</span>
                <span class="detail-value">
                    {{ $booking->vehicle_number }}
                </span>
            </div>

            <div class="detail-row">
                <span class="detail-label">Vehicle Type</span>
                <span class="detail-value">
                    {{ ucfirst($booking->vehicle_type) }}
                </span>
            </div>

            <div class="detail-row">
                <span class="detail-label">Booking Date</span>
                <span class="detail-value">
                    {{ $booking->booking_date->format('d M Y') }}
                </span>
            </div>

            <div class="detail-row">
                <span class="detail-label">Parking Time</span>
                <span class="detail-value">
                    {{ \Carbon\Carbon::parse($booking->start_time)->format('h:i A') }}
                    -
                    {{ \Carbon\Carbon::parse($booking->end_time)->format('h:i A') }}
                </span>
            </div>

            <div class="detail-row">
                <span class="detail-label">Duration</span>
                <span class="detail-value">
                    {{ $booking->duration_hours }} Hours
                </span>
            </div>

            <div class="detail-row">
                <span class="detail-label">Total Amount</span>
                <span class="detail-value text-success">
                    Rs. {{ number_format($booking->total_amount, 2) }}
                </span>
            </div>

            <div class="text-center mt-4">
                <div id="qrcode" class="d-inline-block"></div>

                <p class="text-muted small mt-2">
                    Scan this QR code to view booking details.
                </p>
            </div>

        </div>

        <div class="pass-footer">

            <p class="small text-muted mb-2">
                Please show this digital pass to the parking operator.
            </p>

            <button onclick="window.print()" class="btn btn-primary no-print">
                <i class="bi bi-printer"></i> Print Parking Pass
            </button>

            <a href="/customer/bookings" class="btn btn-outline-secondary no-print">
                Back to My Bookings
            </a>

        </div>

    </div>

</div>

<script src="https://cdnjs.cloudflare.com/ajax/libs/qrcodejs/1.0.0/qrcode.min.js"></script>

<script>
    const bookingData = {{ Illuminate\Support\Js::from([
        'booking_code' => $booking->booking_code,
        'customer' => $booking->user->name,
        'vehicle' => $booking->vehicle_number,
        'slot' => $booking->parkingSlot->slot_number,
        'date' => $booking->booking_date->format('Y-m-d'),
    ]) }};

    new QRCode(document.getElementById("qrcode"), {
        text: JSON.stringify(bookingData),
        width: 150,
        height: 150
    });
</script>

</body>
</html>
