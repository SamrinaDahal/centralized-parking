<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">

    <title>Assign Parking Locations</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
</head>

<body class="bg-light">

<div class="container py-5">

    <div class="row justify-content-center">
        <div class="col-lg-8">

            <a href="/super-admin/operators" class="btn btn-outline-secondary mb-4">
                ← Back to Operators
            </a>

            <div class="card border-0 shadow-sm">

                <div class="card-body p-4">

                    <h3 class="fw-bold">Assign Parking Locations</h3>

                    <p class="text-muted">
                        Select the parking locations managed by this operator.
                    </p>

                    <div class="alert alert-info">
                        <strong>Operator:</strong> {{ $operator->name }}<br>
                        <strong>Email:</strong> {{ $operator->email }}
                    </div>

                    @if($errors->any())
                        <div class="alert alert-danger">
                            {{ $errors->first() }}
                        </div>
                    @endif

                    @if($locations->isEmpty())

                        <div class="alert alert-warning">
                            No approved parking locations are available.
                            Please approve a parking location first.
                        </div>

                    @else

                        <form action="/super-admin/operators/{{ $operator->id }}/assign-locations"
                              method="POST">

                            @csrf
                            @method('PUT')

                            <h5 class="fw-semibold mb-3">
                                Available Parking Locations
                            </h5>

                            @foreach($locations as $location)

                                <div class="card mb-3">
                                    <div class="card-body">

                                        <div class="form-check">

                                            <input
                                                class="form-check-input"
                                                type="checkbox"
                                                name="locations[]"
                                                value="{{ $location->id }}"
                                                id="location{{ $location->id }}"
                                                {{ in_array($location->id, $assignedLocationIds) ? 'checked' : '' }}
                                            >

                                            <label class="form-check-label"
                                                   for="location{{ $location->id }}">

                                                <strong>{{ $location->name }}</strong>

                                                <div class="text-muted small">
                                                    {{ $location->address }},
                                                    {{ $location->city }}
                                                </div>

                                            </label>

                                        </div>

                                    </div>
                                </div>

                            @endforeach

                            <button type="submit" class="btn btn-primary w-100 mt-3">
                                Save Parking Location Assignments
                            </button>

                        </form>

                    @endif

                </div>

            </div>

        </div>
    </div>

</div>

</body>
</html>
