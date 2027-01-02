<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Add Parking Location | Centralized Parking</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.css" rel="stylesheet">
</head>

<body class="bg-light">

<div class="container py-5">

    <div class="row justify-content-center">
        <div class="col-lg-8">

            <div class="mb-4">
                <a href="/super-admin/locations" class="text-decoration-none">
                    <i class="bi bi-arrow-left"></i> Back to Parking Locations
                </a>
            </div>

            <div class="card border-0 shadow-sm">

                <div class="card-header bg-primary text-white p-4">
                    <h4 class="mb-1">
                        <i class="bi bi-geo-alt-fill"></i>
                        Add New Parking Location
                    </h4>
                    <p class="mb-0">Enter the details of your parking facility.</p>
                </div>

                <div class="card-body p-4">

                    <form action="/super-admin/locations" method="POST">
                        @csrf

                        <div class="mb-3">
                            <label class="form-label fw-semibold">Parking Location Name *</label>
                            <input type="text"
                                   name="name"
                                   class="form-control"
                                   placeholder="e.g. Kathmandu Mall Parking"
                                   value="{{ old('name') }}"
                                   required>
                            @error('name')
                                <small class="text-danger">{{ $message }}</small>
                            @enderror
                        </div>

                        <div class="mb-3">
                            <label class="form-label fw-semibold">Full Address *</label>
                            <input type="text"
                                   name="address"
                                   class="form-control"
                                   placeholder="e.g. Sundhara, Kathmandu"
                                   value="{{ old('address') }}"
                                   required>
                            @error('address')
                                <small class="text-danger">{{ $message }}</small>
                            @enderror
                        </div>

                        <div class="mb-3">
                            <label class="form-label fw-semibold">City *</label>
                            <input type="text"
                                   name="city"
                                   class="form-control"
                                   placeholder="e.g. Kathmandu"
                                   value="{{ old('city') }}"
                                   required>
                            @error('city')
                                <small class="text-danger">{{ $message }}</small>
                            @enderror
                        </div>

                        <div class="mb-3">
                            <label class="form-label fw-semibold">Contact Number</label>
                            <input type="text"
                                   name="contact_number"
                                   class="form-control"
                                   placeholder="e.g. 9800000000"
                                   value="{{ old('contact_number') }}">
                            @error('contact_number')
                                <small class="text-danger">{{ $message }}</small>
                            @enderror
                        </div>

                        <div class="mb-4">
                            <label class="form-label fw-semibold">Description</label>
                            <textarea name="description"
                                      class="form-control"
                                      rows="4"
                                      placeholder="Write a short description of this parking location...">{{ old('description') }}</textarea>
                            @error('description')
                                <small class="text-danger">{{ $message }}</small>
                            @enderror
                        </div>

                        <div class="alert alert-info">
                            <i class="bi bi-info-circle"></i>
                            Newly added parking locations will have Pending status until approved by the Super Admin.
                        </div>

                        <div class="d-flex justify-content-between">
                            <a href="/super-admin/locations" class="btn btn-outline-secondary">
                                Cancel
                            </a>

                            <button type="submit" class="btn btn-primary">
                                <i class="bi bi-plus-circle"></i>
                                Save Location
                            </button>
                        </div>

                    </form>

                </div>
            </div>

        </div>
    </div>

</div>

</body>
</html>
