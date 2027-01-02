# Centralized Parking Management System

A mobile-first parking management solution designed to help customers
find and reserve parking spaces while allowing parking operators and
administrators to manage locations, slots, bookings, and revenue.

The system consists of a **Laravel REST API backend** and a **Flutter
mobile application**. The mobile app is the primary user-facing
application; the Laravel backend provides the API and administrative
business logic.

## Project Overview

### Main objectives

-   Make it easier for customers to find parking locations and reserve
    available spaces.
-   Manage multiple parking locations from a centralized system.
-   Allow operators to manage only their assigned parking locations.
-   Give the Super Admin centralized control over locations, users,
    operators, and reports.
-   Reduce booking conflicts through time-based slot availability.

## Technology Stack

  Component                    Technology
  ---------------------------- -------------------------------------------
  Mobile application           Flutter and Dart
  Backend                      Laravel 12
  Backend language             PHP 8.2
  Database                     MySQL
  Local development database   XAMPP
  API authentication           Laravel Sanctum
  UI framework (backend)       Bootstrap 5 and Bootstrap Icons
  QR pass                      `qr_flutter` (Flutter)
  Payment integration          Payment flow with test/demo configuration

## System Architecture

``` text
                 Flutter Mobile Application
                            |
                     REST API Requests
                            |
                    Laravel REST API
                            |
                  Authentication (Sanctum)
                            |
                    Application Logic
                            |
                       MySQL Database
```

## User Roles and Modules

The system has three user roles.

### 1. Customer

Customers can:

-   Register and log in.
-   View available parking locations.
-   Browse parking slots by vehicle type.
-   Select a slot and enter vehicle and booking details.
-   Choose a booking date, start time, and parking duration.
-   View the calculated parking fee.
-   Complete the available payment flow.
-   Receive a booking confirmation and QR parking pass.
-   View booking history and cancel eligible bookings.
-   View and update profile information.

### 2. Operator

Operators can:

-   Log in to the operator dashboard.
-   View their assigned parking locations.
-   Manage parking slots at assigned locations.
-   View and manage customer bookings.
-   Monitor parking activity and booking status.
-   View revenue information for assigned locations.

Operators are restricted to the locations assigned to them.

### 3. Super Admin

The Super Admin can:

-   View and manage all parking locations.
-   Add parking locations.
-   Approve or reject submitted locations.
-   Manage customers and operator accounts.
-   Assign operators to parking locations.
-   View system-wide bookings and reports.
-   Monitor system-wide parking and revenue information.

## Booking and Parking Workflow

1.  A customer logs in to the mobile application.
2.  The customer selects a parking location.
3.  The customer chooses a vehicle category: bike, scooter, or car.
4.  Available slots are displayed.
5.  The customer selects a slot and enters the vehicle number, booking
    date, start time, and duration.
6.  The system checks availability for the requested time period.
7.  The parking fee is calculated using the applicable hourly rate.
8.  The customer proceeds through the configured payment flow.
9.  The booking is recorded and a QR parking pass is generated.
10. The operator can view and manage the booking from the operator
    module.

**Important:** Slot availability is time-based. A slot should not be
treated as unavailable for the entire day merely because it has a
booking; overlapping bookings for the same slot must be prevented.

## Pricing Configuration

The initial project pricing configuration is:

  Vehicle type     Hourly rate
  -------------- -------------
  Bike                  NPR 25
  Scooter               NPR 25
  Car                   NPR 50

The total fee is calculated as:

``` text
Total parking fee = Hourly rate × Parking duration
```

Rates should be managed consistently with the backend configuration and
database records.

## Project Structure

The backend and mobile app may be maintained as separate project
directories or placed together in one repository.

A combined repository can use this structure:

``` text
centralized-parking-system/
├── README.md
├── centralized-parking/       # Laravel backend
│   ├── app/
│   ├── bootstrap/
│   ├── config/
│   ├── database/
│   ├── routes/
│   ├── resources/
│   └── .env.example
│
└── parking_mobile_app/        # Flutter mobile application
    ├── android/
    ├── ios/
    ├── lib/
    ├── test/
    └── pubspec.yaml
```

If the two projects are stored in separate repositories, keep a copy of
the relevant documentation in each repository or link the repositories
from this README.

## Installation and Setup

### Requirements

Install the following tools before setting up the project:

-   PHP 8.2 or compatible version required by the Laravel project
-   Composer
-   MySQL and XAMPP (for local database development)
-   Flutter SDK
-   Dart SDK (included with Flutter)
-   Android Studio or Android SDK tools
-   Git

### 1. Set up the Laravel backend

Open a terminal in the Laravel project directory:

``` bash
cd centralized-parking
```

Install PHP dependencies:

``` bash
composer install
```

Create the environment file:

``` bash
copy .env.example .env
```

Generate the application key:

``` bash
php artisan key:generate
```

Create a MySQL database named:

``` text
centralized_parking
```

Update the database settings in `.env` to match your local MySQL
configuration:

``` env
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=centralized_parking
DB_USERNAME=root
DB_PASSWORD=
```

Run database migrations:

``` bash
php artisan migrate
```

If the project includes seeders and you intend to load development
sample data, run:

``` bash
php artisan db:seed
```

Clear cached Laravel configuration if needed:

``` bash
php artisan optimize:clear
```

Start the backend server:

``` bash
php artisan serve --host=0.0.0.0 --port=8000
```

The local backend is then available at:

``` text
http://127.0.0.1:8000
```

The API base URL used by the mobile application must point to a
reachable backend address. For a physical Android phone, use the
computer's reachable LAN IP address rather than `127.0.0.1`.

Example:

``` text
http://YOUR_COMPUTER_LAN_IP:8000/api
```

Make sure the phone and computer can communicate over the network and
that the computer firewall allows the development server connection.

### 2. Set up the Flutter mobile application

Open another terminal in the Flutter project directory:

``` bash
cd parking_mobile_app
```

Get Flutter dependencies:

``` bash
flutter pub get
```

Check connected devices:

``` bash
flutter devices
```

Update the API base URL in the Flutter application so it points to the
running Laravel backend.

Run the application:

``` bash
flutter run
```

To build a release APK:

``` bash
flutter build apk --release
```

The generated APK is normally located at:

``` text
build/app/outputs/flutter-apk/app-release.apk
```

Install it on a connected Android device using:

``` bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

## API and Authentication

The Laravel backend exposes REST API endpoints for authentication,
parking locations, slots, bookings, payments, operator operations, and
Super Admin operations.

Protected endpoints use Laravel Sanctum authentication. A user must
authenticate and provide a valid API token when accessing protected
resources.

The API route definitions are maintained in:

``` text
routes/api.php
```

Use the actual routes in that file as the source of truth for endpoint
paths and request formats.

## Payment and QR Code

The application includes a payment flow and QR-based booking pass.

-   Use test credentials and sandbox configuration during development.
-   Never commit secret API keys, access tokens, passwords, or
    production payment credentials.
-   Do not treat a test payment as a real financial transaction.
-   Verify payment status on the backend before marking a booking as
    paid or confirmed.
-   QR codes should identify a booking using a safe booking reference;
    sensitive customer or payment information should not be embedded in
    the QR code.

## Testing and Quality Checks

### Laravel

``` bash
php artisan test
php artisan route:list
```

### Flutter

``` bash
flutter analyze
flutter test
```

Build the release APK after resolving important errors:

``` bash
flutter build apk --release
```

Test the complete customer, operator, and Super Admin workflows before
demonstrating or submitting the project.

## Security Notes

-   Keep `.env` out of version control.
-   Keep payment API keys and other credentials private.
-   Use authentication and role-based authorization for protected
    operations.
-   Validate user input on the backend, even when the mobile app also
    validates it.
-   Ensure operators can access only their assigned locations.
-   Check slot availability on the server when creating a booking to
    prevent overlapping reservations.
-   Use HTTPS when deploying the application publicly.
-   Configure production database credentials and payment settings
    separately from local development.

## Current Development Notes

This project is being developed as an academic project. Local
development may use XAMPP/MySQL and a Laravel development server. The
Flutter application is intended to be the main application used by
customers, operators, and the Super Admin.

Some integrations and workflows may use test or demonstration settings.
Confirm the current backend configuration before using the system in a
production environment.