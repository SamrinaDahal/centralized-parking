<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Edit Parking Location | Centralized Parking</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.css" rel="stylesheet">
</head>

<body class="bg-light">

<div class="container py-5">

    <div class="d-flex justify-content-between align-items-center mb-4">
        <div>
            <h2 class="fw-bold">Edit Parking Location</h2>
            <p class="text-muted">Update parking location information.</p>
        </div>

        <a href="/super-admin/locations" class="btn btn-dark">
            <i class="bi bi-arrow-left"></i> Back to Locations
        </a>
    </div>

    <div class="card border-0 shadow-sm">
        <div class="card-body p-4">

            @if($errors->any())
                <div class="alert alert-danger">
                    <ul class="mb-0">
                        @foreach($errors->all() as $error)
                            <li>{{ $error }}</li>
                        @endforeach
                    </ul>
                </div>
            @endif

            <form action="/super-admin/locations/{{ $location->id }}" method="POST">

                @csrf
                @method('PUT')

                <div class="mb-3">
                    <label class="form-label fw-semibold">Location Name</label>
                    <input
                        type="text"
                        name="name"
                        class="form-control"
                        value="{{ old('name', $location->name) }}"
                        required
                    >
                </div>

                <div class="mb-3">
                    <label class="form-label fw-semibold">Address</label>
                    <input
                        type="text"
                        name="address"
                        class="form-control"
                        value="{{ old('address', $location->address) }}"
                        required
                    >
                </div>

                <div class="mb-3">
                    <label class="form-label fw-semibold">City</label>
                    <input
                        type="text"
                        name="city"
                        class="form-control"
                        value="{{ old('city', $location->city) }}"
                        required
                    >
                </div>

                <div class="mb-3">
                    <label class="form-label fw-semibold">Contact Number</label>
                    <input
                        type="text"
                        name="contact_number"
                        class="form-control"
                        value="{{ old('contact_number', $location->contact_number) }}"
                    >
                </div>

                <div class="mb-3">
                    <label class="form-label fw-semibold">Description</label>
                    <textarea
                        name="description"
                        class="form-control"
                        rows="4"
                    >{{ old('description', $location->description) }}</textarea>
                </div>

                <div class="mb-4">
                    <label class="form-label fw-semibold">Status</label>
                    <select name="status" class="form-select" required>
                        <option value="pending" {{ old('status', $location->status) === 'pending' ? 'selected' : '' }}>Pending</option>
                        <option value="approved" {{ old('status', $location->status) === 'approved' ? 'selected' : '' }}>Approved</option>
                        <option value="rejected" {{ old('status', $location->status) === 'rejected' ? 'selected' : '' }}>Rejected</option>
                        <option value="inactive" {{ old('status', $location->status) === 'inactive' ? 'selected' : '' }}>Inactive</option>
                    </select>
                </div>

                <button type="submit" class="btn btn-primary px-4">
                    <i class="bi bi-save"></i> Update Location
                </button>

                <a href="/super-admin/locations" class="btn btn-secondary px-4">
                    Cancel
                </a>

            </form>

        </div>
    </div>

</div>

</body>
</html>
