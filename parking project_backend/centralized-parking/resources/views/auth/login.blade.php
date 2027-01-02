
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Login | Centralized Parking Management</title>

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

        .login-card {
            background: white;
            width: 100%;
            max-width: 420px;
            padding: 35px;
            border-radius: 15px;
            box-shadow: 0 8px 30px rgba(0,0,0,0.08);
        }

        .logo {
            font-size: 42px;
            color: #2563eb;
        }

        .btn-login {
            background: #2563eb;
            color: white;
            padding: 12px;
            border: none;
        }

        .btn-login:hover {
            background: #1d4ed8;
            color: white;
        }
    </style>
</head>

<body>

<div class="login-card">

    <div class="text-center mb-4">
        <div class="logo">🅿️</div>
        <h3 class="fw-bold">Welcome Back!</h3>
        <p class="text-muted">Login to your parking account</p>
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

    <form action="{{ url('/login') }}" method="POST">
        @csrf

        <div class="mb-3">
            <label class="form-label">Email Address</label>
            <input type="email" name="email"
                   class="form-control"
                   placeholder="Enter your email"
                   value="{{ old('email') }}"
                   required>
        </div>

        <div class="mb-3">
            <label class="form-label">Password</label>
            <input type="password" name="password"
                   class="form-control"
                   placeholder="Enter your password"
                   required>
        </div>

        <!-- Forgot Password Link -->
        <div class="text-end mb-3">
            <a href="{{ route('password.request') }}"
               class="text-decoration-none">
                Forgot Password?
            </a>
        </div>

        <button type="submit" class="btn btn-login w-100">
            Login
        </button>
    </form>

    <p class="text-center mt-4 mb-0">
        Don't have an account?
        <a href="{{ url('/register') }}">Register here</a>
    </p>

</div>

</body>
</html>
