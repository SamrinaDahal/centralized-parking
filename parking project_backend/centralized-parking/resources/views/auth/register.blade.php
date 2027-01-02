
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Register | Centralized Parking Management</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">

    <style>
        body {
            background: #f1f5f9;
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            padding: 25px;
            font-family: Arial, sans-serif;
        }

        .register-card {
            background: white;
            width: 100%;
            max-width: 450px;
            padding: 35px;
            border-radius: 15px;
            box-shadow: 0 8px 30px rgba(0,0,0,0.08);
        }

        .logo {
            font-size: 42px;
            color: #2563eb;
        }

        .btn-register {
            background: #2563eb;
            color: white;
            padding: 12px;
            border: none;
        }

        .btn-register:hover {
            background: #1d4ed8;
            color: white;
        }
    </style>
</head>

<body>

<div class="register-card">

    <div class="text-center mb-4">
        <div class="logo">🅿️</div>
        <h3 class="fw-bold">Create Account</h3>
        <p class="text-muted">Join our Centralized Parking System</p>
    </div>

    @if($errors->any())
        <div class="alert alert-danger">
            @foreach($errors->all() as $error)
                <div>{{ $error }}</div>
            @endforeach
        </div>
    @endif

    <form action="{{ url('/register') }}" method="POST">
        @csrf

        <div class="mb-3">
            <label class="form-label">Full Name</label>
            <input type="text" name="name"
                   class="form-control"
                   placeholder="Enter your full name"
                   value="{{ old('name') }}" required>
        </div>

        <div class="mb-3">
            <label class="form-label">Email Address</label>
            <input type="email" name="email"
                   class="form-control"
                   placeholder="Enter your email"
                   value="{{ old('email') }}" required>
        </div>

        <div class="mb-3">
            <label class="form-label">Password</label>
            <input type="password" name="password"
                   class="form-control"
                   placeholder="Minimum 8 characters"
                   required>
        </div>

        <div class="mb-3">
            <label class="form-label">Confirm Password</label>
            <input type="password" name="password_confirmation"
                   class="form-control"
                   placeholder="Confirm your password"
                   required>
        </div>

        <button type="submit" class="btn btn-register w-100">
            Create Account
        </button>
    </form>

    <p class="text-center mt-4 mb-0">
        Already have an account?
        <a href="{{ url('/login') }}">Login here</a>
    </p>

</div>

</body>
</html>
