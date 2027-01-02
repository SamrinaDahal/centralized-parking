
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Reset Password | Centralized Parking</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">

    <style>
        body {
            background: #f1f5f9;
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            padding: 20px;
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
        <h3 class="fw-bold">Create New Password</h3>
        <p class="text-muted">
            Enter your new secure password.
        </p>
    </div>

    @if($errors->any())
        <div class="alert alert-danger">
            {{ $errors->first() }}
        </div>
    @endif

    <form action="{{ route('password.update') }}" method="POST">
        @csrf

        <input type="hidden" name="token" value="{{ $token }}">

        <div class="mb-3">
            <label class="form-label">Email Address</label>
            <input type="email"
                   name="email"
                   class="form-control"
                   value="{{ old('email', $email) }}"
                   required>
        </div>

        <div class="mb-3">
            <label class="form-label">New Password</label>
            <input type="password"
                   name="password"
                   class="form-control"
                   placeholder="Enter new password"
                   required>
        </div>

        <div class="mb-3">
            <label class="form-label">Confirm New Password</label>
            <input type="password"
                   name="password_confirmation"
                   class="form-control"
                   placeholder="Confirm new password"
                   required>
        </div>

        <p class="small text-muted">
            Password must contain at least 8 characters,
            uppercase and lowercase letters, a number,
            and a special symbol.
        </p>

        <button type="submit" class="btn btn-reset w-100">
            Reset Password
        </button>
    </form>

</div>

</body>
</html>
