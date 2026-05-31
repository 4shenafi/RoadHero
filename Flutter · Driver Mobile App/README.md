<div align="center">

<img src="https://img.shields.io/badge/roadhero--driver--app-Flutter%20Mobile-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="roadhero-driver-app" />

<br />

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter)](https://flutter.dev/)
[![Dart](https://img.shields.io/badge/Dart-3.8.1-0175C2?style=flat-square&logo=dart)](https://dart.dev/)
[![Android](https://img.shields.io/badge/Android-API%2021+-34A853?style=flat-square&logo=android)](https://developer.android.com/)
[![iOS](https://img.shields.io/badge/iOS-13.0+-000000?style=flat-square&logo=apple)](https://developer.apple.com/)
[![State](https://img.shields.io/badge/State%20Management-BLoC%20%2F%20Cubit-blue?style=flat-square)](https://bloclibrary.dev/)

<br />

The driver-facing mobile application for RoadHero. Allows drivers to discover nearby service providers, request roadside assistance, track a technician in real time, review and approve itemized service quotes, pay via Chapa, and use an AI-powered vehicle diagnostic assistant.

<br />

[Features](#features) · [Architecture](#architecture) · [Screens](#screens) · [Setup](#local-development) · [Configuration](#configuration) · [Dependencies](#dependencies)

</div>

---

## Features

| Feature | Description |
|---------|-------------|
| Provider discovery | Find nearby garages on a map using GPS. Filter by service type, rating, and availability. |
| AI diagnostics | Describe vehicle symptoms in natural language; Gemini 2.5 Flash returns a diagnosis and repair suggestions directly in the app. Supports English and Amharic. |
| Real-time tracking | WebSocket connection tracks the assigned technician's status (EN_ROUTE → ARRIVED → DIAGNOSING → IN_PROGRESS → COMPLETED) and updates the map live. |
| Quote review | View an itemized breakdown of labor and parts before agreeing to pay. Accept or reject with an optional counter-offer amount. |
| Chapa payments | In-app Chapa payment flow via embedded WebView. Payment confirmation handled via backend webhook verification. |
| Vehicle management | Add and manage vehicles with make, model, year, and license plate. Vehicle is attached to service requests for technician reference. |
| Appointment booking | Schedule non-emergency service requests at a future date and time (minimum 2 hours ahead). |
| Favorites | Bookmark frequently used providers for quick access. |
| Support tickets | Create support threads and chat with the platform support team. |
| Notifications | In-app notification center for job updates, quote received, payment confirmed, and system messages. |
| Multi-language | English and Amharic. Language preference persisted to user settings on the backend. |

---

## Architecture

The app follows **Clean Architecture** with **BLoC/Cubit** for state management:

```
lib/
├── core/                   # Framework-level shared code (no feature logic)
│   ├── api/                # Dio HTTP client, auth interceptor, response wrapper
│   ├── config/             # AppConfig — base URL, WebSocket URL
│   ├── di/                 # GetIt dependency injection container
│   ├── error/              # Exception and Failure types
│   ├── localization/       # AppLocalizations — EN + AM strings
│   ├── routes/             # GoRouter configuration, route guards
│   ├── services/           # AiMechanicService, ConnectivityService, DeepLinkService
│   ├── theme/              # AppColors, AppTextStyles, AppDimensions, AppTheme
│   ├── utils/              # LocalStorage (SharedPreferences + SecureStorage), Logger
│   └── widgets/            # Reusable UI components (AppButton, AppCard, StatusBadge)
│
└── features/               # Feature modules — each follows data / domain / presentation
    ├── auth/
    ├── home/
    └── support/
```

### Data Flow

```
UI (Screen)
  └── Cubit / BLoC (presentation layer)
        └── RemoteSource / Repository (data layer)
              └── Dio HTTP client (core/api)
                    └── Backend REST API / WebSocket
```

State is held in Cubits and BLoCs. Screens listen via `BlocBuilder` / `BlocListener`. Repository implementations are registered with GetIt and injected at app startup via `injection_container.dart`.

### Feature: `auth`

Clean Architecture with explicit layer separation:

```
auth/
├── data/
│   ├── datasources/auth_remote_source.dart    # API calls (register, login, OTP, refresh)
│   ├── models/                                # AuthTokens, UserModel, RegisterResponse
│   └── repositories/auth_repository_impl.dart
├── domain/
│   ├── repositories/auth_repository.dart      # Interface
│   └── usecases/register_usecase.dart
└── presentation/
    ├── bloc/auth_bloc.dart
    └── screens/                               # 9 screens
```

### Feature: `home`

Handles the entire driver experience post-login:

```
home/
├── data/
│   ├── datasources/home_remote_source.dart    # All API calls
│   └── models/                               # ProviderModel, QuoteModel, ServiceRequestModel, VehicleModel
└── presentation/
    ├── bloc/                                  # HomeCubit, ProviderProfileCubit, ProvidersCubit,
    │                                          # RequestCubit, TrackingCubit
    └── screens/                               # 22 screens
```

### Feature: `support`

```
support/
├── data/
│   ├── datasources/support_remote_source.dart
│   └── models/support_models.dart
└── presentation/
    ├── bloc/support_cubit.dart
    └── screens/                               # Create thread, thread list, thread detail
```

---

## Screens

### Auth Flow

| Screen | Description |
|--------|-------------|
| `splash_screen.dart` | App entry — checks token validity, routes to home or login |
| `language_selection_screen.dart` | Pick English or Amharic before onboarding |
| `onboarding_screen.dart` | 3-page onboarding carousel |
| `auth_entry_screen.dart` | Login / Sign Up toggle |
| `login_screen.dart` | Phone + password login |
| `signup_screen.dart` | Registration form |
| `otp_verification_screen.dart` | 6-digit OTP input |
| `forgot_password_screen.dart` | Request password reset OTP |
| `reset_password_screen.dart` | Set new password with OTP |

### Home Flow

| Screen | Description |
|--------|-------------|
| `home_screen.dart` | Bottom nav container — Home, Activity, Profile tabs |
| `home_tab.dart` | Map with nearby providers, service category selector, request button |
| `explore_screen.dart` | Full provider list with search and filters |
| `garage_profile_screen.dart` | Provider detail — services, pricing, reviews, gallery |
| `confirm_request_screen.dart` | Confirm request details before submitting |
| `tracking_screen.dart` | Real-time job tracking map + status timeline |
| `appointment_booking_screen.dart` | Date/time picker for scheduled requests |
| `appointment_tracking_screen.dart` | Tracking view for scheduled appointments |
| `request_details_screen.dart` | Active request detail with quote review panel |
| `request_history_detail_screen.dart` | Completed request detail with review option |
| `chapa_payment_screen.dart` | Embedded Chapa checkout WebView |
| `payment_success_screen.dart` | Payment confirmation screen |
| `ai_diagnostic_screen.dart` | Symptom input + Gemini AI response chat UI |
| `rating_review_sheet.dart` | Post-job rating and tag selection |
| `rejection_recovery_sheet.dart` | Options when a provider rejects a request |
| `activity_tab.dart` | Request history list |
| `notifications_screen.dart` | Notification center |
| `favorites_screen.dart` | Saved providers list |
| `vehicle_management_screen.dart` | Add / edit / delete vehicles |
| `edit_profile_screen.dart` | Update name, email, profile photo |
| `profile_tab.dart` | Profile summary + settings shortcuts |
| `settings_screen.dart` | Language, notifications, password change, logout |

### Support Flow

| Screen | Description |
|--------|-------------|
| `support_list_screen.dart` | List of open and resolved support threads |
| `create_support_screen.dart` | Create a new support ticket |
| `support_thread_screen.dart` | Message thread with support team |

---

## Local Development

### Prerequisites

- Flutter SDK 3.x (Dart 3.8.1+) — install via [flutter.dev](https://docs.flutter.dev/get-started/install)
- Android Studio or Xcode (for device/emulator)
- A running instance of the backend (`roadhero-backend`)

### Setup

```bash
git clone https://github.com/your-org/roadhero.git
cd roadhero/roadhero-driver-app

flutter pub get
```

### Run on Device / Emulator

The app uses `--dart-define` for runtime configuration. Never hardcode secrets in source code.

```bash
flutter run \
  --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1 \
  --dart-define=WS_BASE_URL=ws://10.0.2.2:8000/ws \
  --dart-define=GEMINI_API_KEY=your_gemini_api_key
```

> `10.0.2.2` is the Android emulator's alias for `localhost`. Use your machine's IP for a physical device.

### Build

**Android APK (debug):**

```bash
flutter build apk --debug \
  --dart-define=API_BASE_URL=https://roadhero.online/api/v1 \
  --dart-define=WS_BASE_URL=wss://roadhero.online/ws \
  --dart-define=GEMINI_API_KEY=your_gemini_api_key
```

**Android APK (release):**

```bash
flutter build apk --release \
  --dart-define=API_BASE_URL=https://roadhero.online/api/v1 \
  --dart-define=WS_BASE_URL=wss://roadhero.online/ws \
  --dart-define=GEMINI_API_KEY=your_gemini_api_key
```

**iOS:**

```bash
flutter build ios --release \
  --dart-define=API_BASE_URL=https://roadhero.online/api/v1 \
  --dart-define=WS_BASE_URL=wss://roadhero.online/ws \
  --dart-define=GEMINI_API_KEY=your_gemini_api_key
```

### Run Tests

```bash
flutter test
flutter analyze
```

---

## Configuration

### `lib/core/config/app_config.dart`

Runtime configuration is injected at build time via `--dart-define`. The `AppConfig` class reads these values:

```dart
class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000/api/v1',
  );
  static const String wsBaseUrl = String.fromEnvironment(
    'WS_BASE_URL',
    defaultValue: 'ws://localhost:8000/ws',
  );
}
```

### `lib/core/services/ai_mechanic_service.dart`

The AI mechanic calls Google Gemini directly from the client (not via the backend). The API key must be injected at build time:

```dart
static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');
```

> **Security note:** Never commit a Gemini API key to source code. Always pass it via `--dart-define` in CI/CD with a secret variable, not a hardcoded `defaultValue`.

---

## Dependency Injection

All services, repositories, and cubits are registered in `lib/core/di/injection_container.dart` using GetIt:

```dart
// Example registrations
sl.registerLazySingleton(() => Dio());
sl.registerLazySingleton(() => AuthRemoteSource(sl<Dio>()));
sl.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()));
sl.registerFactory(() => AuthBloc(sl()));
sl.registerLazySingleton(() => AiMechanicService());
```

---

## Dependencies

| Package | Version | Purpose |
|---------|---------|---------|
| `flutter_bloc` | ^8.1.3 | BLoC and Cubit state management |
| `get_it` | ^7.6.4 | Dependency injection container |
| `dio` | ^5.4.0 | HTTP client |
| `web_socket_channel` | ^3.0.1 | WebSocket connection (real-time tracking) |
| `go_router` | ^14.8.1 | Declarative navigation with route guards |
| `shared_preferences` | ^2.2.2 | Persistent key-value storage |
| `flutter_secure_storage` | ^9.2.4 | Secure token storage (Keychain / Keystore) |
| `flutter_map` | ^8.3.0 | OpenStreetMap tiles + markers |
| `geolocator` | ^14.0.2 | GPS location access |
| `latlong2` | ^0.9.1 | LatLng coordinate type |
| `google_generative_ai` | ^0.4.7 | Gemini AI client for diagnostics |
| `webview_flutter` | ^4.10.0 | Embedded WebView for Chapa checkout |
| `image_picker` | ^1.2.1 | Camera / gallery image selection |
| `cached_network_image` | ^3.3.1 | Network image caching |
| `google_fonts` | ^6.1.0 | Custom typography |
| `flutter_svg` | ^2.0.9 | SVG rendering |
| `shimmer` | ^3.0.0 | Loading skeleton animations |
| `connectivity_plus` | ^6.0.3 | Network connectivity detection |
| `app_links` | ^6.3.2 | Deep link handling |
| `intl` | ^0.19.0 | Internationalization and date formatting |
| `equatable` | ^2.0.5 | Value equality for BLoC states |
| `url_launcher` | ^6.2.5 | Open URLs in browser |
| `flutter_markdown` | ^0.7.3 | Render Markdown in AI response chat |

---

## License

MIT — see [LICENSE](../LICENSE)
