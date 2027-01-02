<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Payment Management | Centralized Parking</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.css" rel="stylesheet">
</head>

<body class="bg-light">

<div class="container-fluid py-4 px-4">

    <!-- Header -->
    <div class="d-flex justify-content-between align-items-center mb-4">
        <div>
            <h2 class="fw-bold">Payment Management</h2>
            <p class="text-muted mb-0">Monitor all customer payments and transactions.</p>
        </div>

        <a href="/super-admin/dashboard" class="btn btn-dark">
            <i class="bi bi-arrow-left"></i> Back to Dashboard
        </a>
    </div>

    <!-- Success and Error Messages -->
    @if(session('success'))
        <div class="alert alert-success">
            {{ session('success') }}
        </div>
    @endif

    @if(session('error'))
        <div class="alert alert-danger">
            {{ session('error') }}
        </div>
    @endif

    <!-- Payment Statistics -->
    <div class="row g-3 mb-4">

        <div class="col-md-4 col-lg">
            <div class="card border-0 shadow-sm h-100">
                <div class="card-body">
                    <p class="text-muted mb-1">Total Payments</p>
                    <h3 class="fw-bold">{{ $totalPayments }}</h3>
                    <i class="bi bi-wallet2 text-primary"></i>
                </div>
            </div>
        </div>

        <div class="col-md-4 col-lg">
            <div class="card border-0 shadow-sm h-100">
                <div class="card-body">
                    <p class="text-muted mb-1">Successful</p>
                    <h3 class="fw-bold text-success">{{ $successfulPayments }}</h3>
                    <i class="bi bi-check-circle text-success"></i>
                </div>
            </div>
        </div>

        <div class="col-md-4 col-lg">
            <div class="card border-0 shadow-sm h-100">
                <div class="card-body">
                    <p class="text-muted mb-1">Pending</p>
                    <h3 class="fw-bold text-warning">{{ $pendingPayments }}</h3>
                    <i class="bi bi-clock-history text-warning"></i>
                </div>
            </div>
        </div>

        <div class="col-md-4 col-lg">
            <div class="card border-0 shadow-sm h-100">
                <div class="card-body">
                    <p class="text-muted mb-1">Failed</p>
                    <h3 class="fw-bold text-danger">{{ $failedPayments }}</h3>
                    <i class="bi bi-x-circle text-danger"></i>
                </div>
            </div>
        </div>

        <div class="col-md-4 col-lg">
            <div class="card border-0 shadow-sm h-100">
                <div class="card-body">
                    <p class="text-muted mb-1">Refunded</p>
                    <h3 class="fw-bold text-secondary">{{ $refundedPayments }}</h3>
                    <i class="bi bi-arrow-counterclockwise text-secondary"></i>
                </div>
            </div>
        </div>

    </div>

    <!-- Search and Filter -->
    <div class="card border-0 shadow-sm mb-4">
        <div class="card-body">

            <form method="GET" action="/super-admin/payments">
                <div class="row g-2">

                    <div class="col-md-7">
                        <input
                            type="text"
                            name="search"
                            class="form-control"
                            placeholder="Search customer, email, booking code or transaction ID"
                            value="{{ $search }}"
                        >
                    </div>

                    <div class="col-md-3">
                        <select name="status" class="form-select">
                            <option value="">All Payment Statuses</option>
                            <option value="successful" {{ $status === 'successful' ? 'selected' : '' }}>Successful</option>
                            <option value="pending" {{ $status === 'pending' ? 'selected' : '' }}>Pending</option>
                            <option value="failed" {{ $status === 'failed' ? 'selected' : '' }}>Failed</option>
                            <option value="refunded" {{ $status === 'refunded' ? 'selected' : '' }}>Refunded</option>
                        </select>
                    </div>

                    <div class="col-md-2 d-grid">
                        <button type="submit" class="btn btn-primary">
                            <i class="bi bi-search"></i> Search
                        </button>
                    </div>

                </div>
            </form>

        </div>
    </div>

    <!-- Payments Table -->
    <div class="card border-0 shadow-sm">
        <div class="card-body">

            <h5 class="fw-bold mb-3">All Payment Records</h5>

            <div class="table-responsive">

                <table class="table table-hover align-middle">

                    <thead class="table-dark">
                        <tr>
                            <th>#</th>
                            <th>Customer</th>
                            <th>Booking Code</th>
                            <th>Parking Location</th>
                            <th>Amount</th>
                            <th>Payment Method</th>
                            <th>Transaction ID</th>
                            <th>Payment Date</th>
                            <th>Status</th>
                        </tr>
                    </thead>

                    <tbody>

                        @forelse($payments as $payment)

                            <tr>
                                <td>{{ $payments->firstItem() + $loop->index }}</td>

                                <td>
                                    <strong>{{ $payment->booking?->user?->name ?? 'N/A' }}</strong>
                                    <br>
                                    <small class="text-muted">
                                        {{ $payment->booking?->user?->email ?? 'N/A' }}
                                    </small>
                                </td>

                                <td>
                                    {{ $payment->booking?->booking_code ?? 'N/A' }}
                                </td>

                                <td>
                                    {{ $payment->booking?->parkingSlot?->parkingLocation?->name ?? 'N/A' }}
                                    <br>
                                    <small class="text-muted">
                                        Slot:
                                        {{ $payment->booking?->parkingSlot?->slot_number ?? 'N/A' }}
                                    </small>
                                </td>

                                <td class="fw-bold">
                                    Rs. {{ number_format((float) $payment->amount, 2) }}
                                </td>

                                <td>
                                    {{ ucfirst($payment->payment_method) }}
                                </td>

                                <td>
                                    <small>{{ $payment->transaction_id ?? 'N/A' }}</small>
                                </td>

                                <td>
                                    {{ $payment->paid_at?->format('d M Y, h:i A') ?? 'N/A' }}
                                </td>

                                <td>
                                    @if($payment->status === 'successful')
                                        <span class="badge bg-success">Successful</span>
                                    @elseif($payment->status === 'pending')
                                        <span class="badge bg-warning text-dark">Pending</span>
                                    @elseif($payment->status === 'failed')
                                        <span class="badge bg-danger">Failed</span>
                                    @elseif($payment->status === 'refunded')
                                        <span class="badge bg-secondary">Refunded</span>
                                    @else
                                        <span class="badge bg-dark">{{ ucfirst($payment->status) }}</span>
                                    @endif
                                </td>

                            </tr>

                        @empty

                            <tr>
                                <td colspan="9" class="text-center py-4 text-muted">
                                    No payment records found.
                                </td>
                            </tr>

                        @endforelse

                    </tbody>

                </table>

            </div>

            <!-- Pagination -->
            <div class="mt-3">
                {{ $payments->links('pagination::bootstrap-5') }}
            </div>

        </div>
    </div>

    <div class="text-center text-muted mt-4">
        <small>Centralized Parking Management System</small>
    </div>

</div>

</body>
</html>
