
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Forgot Password | Centralized Parking</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">

    <style>
        body {
            background: #f1f5f9;
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            font-family: Arial, sans-serif;
        }

        .reset-card {
            background: white;
            width: 100%;
            max-width: 430px;
            padding: 35px;
            border-radius: 15px;
            box-shadow: 0 8px 30px rgba(0,0,0,0.08);
        }

        .logo {
            font-size: 42px;
        }

        .btn-reset {
            background: #2563eb;
            color: white;
            padding: 12px;
        }

        .btn-reset:hover {
            background: #1d4ed8;
            color: white;
        }
    </style>
</head>

<body>

<div class="reset-card">

    <div class="text-center mb-4">
        <div class="logo">🔐</div>
        <h3 class="fw-bold">Forgot Password?</h3>
        <p class="text-muted">
            Enter your email to receive a password reset link.
        </p>
    </div>

    @if(session('success'))
        <div class="alert alert-success">
            {{ session('success') }}
        </div>
    @endif

    @if($errors->any())
        <div class="alert alert-danger">
            {{ $errors->first() }}
        </div>
    @endif

    <form action="{{ route('password.email') }}" method="POST">
        @csrf

        <div class="mb-3">
            <label class="form-label">Email Address</label>
            <input type="email"
                   name="email"
                   class="form-control"
                   placeholder="Enter your registered email"
                   value="{{ old('email') }}"
                   required>
        </div>

        <button type="submit" class="btn btn-reset w-100">
            Send Reset Link
        </button>
    </form>

    <p class="text-center mt-4 mb-0">
        <a href="{{ url('/login') }}">Back to Login</a>
    </p>

</div>

</body>
</html>
