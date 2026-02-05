# POS Mobile App

Enterprise Mobile POS Application with offline-first architecture built with Flutter.

## Features

- 🔐 **Secure Authentication** - JWT-based auth with secure storage
- 📦 **Product Catalog** - Browse, search, and filter products
- 🛒 **Shopping Cart** - Full cart management with quantity controls
- 💳 **Multiple Payment Methods** - Cash, Card, E-Wallet support
- 📴 **Offline Support** - Full functionality without internet
- 🔄 **Auto Sync** - Automatic synchronization when online
- 📊 **Transaction History** - View and track all transactions
- 🖨️ **Receipt Printing** - Print receipts (future feature)

## Architecture

```
lib/
├── main.dart                 # App entry point
├── app.dart                  # App configuration
├── core/                     # Core utilities
│   ├── config/              # App & API configuration
│   ├── network/             # API client (Dio)
│   ├── services/            # Core services
│   │   ├── storage_service  # Secure storage
│   │   ├── database_service # SQLite database
│   │   ├── connectivity_srv # Network monitoring
│   │   └── service_locator  # Dependency injection
│   ├── theme/               # App theming
│   └── utils/               # Formatters, logger
├── features/                # Feature modules
│   ├── auth/                # Authentication
│   ├── products/            # Product catalog
│   ├── cart/                # Shopping cart
│   ├── checkout/            # Payment processing
│   ├── transactions/        # Transaction history
│   ├── sync/                # Offline sync
│   ├── home/                # Home/dashboard
│   ├── splash/              # Splash screen
│   └── settings/            # App settings
```

## Getting Started

### Prerequisites

- Flutter SDK >= 3.0.0
- Dart SDK >= 3.0.0
- Android Studio / VS Code
- Physical device or emulator

### Installation

1. **Navigate to mobile-app directory:**
   ```bash
   cd mobile-app
   ```

2. **Install dependencies:**
   ```bash
   flutter pub get
   ```

3. **Configure API endpoint:**
   Edit `lib/core/config/api_config.dart`:
   ```dart
   static const String baseUrl = 'http://YOUR_SERVER_IP:3000/api';
   ```

4. **Run the app:**
   ```bash
   flutter run
   ```

### Build for Production

**Android APK:**
```bash
flutter build apk --release
```

**Android App Bundle:**
```bash
flutter build appbundle --release
```

**iOS (requires Mac):**
```bash
flutter build ios --release
```

## Project Structure

### Core Layer

| Directory | Purpose |
|-----------|---------|
| `core/config/` | App and API configuration |
| `core/network/` | Dio HTTP client with interceptors |
| `core/services/` | Storage, database, connectivity |
| `core/theme/` | Material 3 theming |
| `core/utils/` | Currency/date formatters, logger |

### Feature Modules

Each feature follows a consistent structure:
```
feature/
├── models/         # Data models
├── providers/      # State management (Provider)
├── screens/        # UI screens
└── widgets/        # Reusable widgets
```

## Offline Capabilities

The app implements an **offline-first** architecture:

1. **Products** - Cached locally with delta sync
2. **Cart** - Persisted in local storage
3. **Transactions** - Stored in SQLite until synced
4. **Auto-sync** - Triggers when connectivity restored

### Sync Flow

```
[Create Transaction] 
      ↓
[Save to SQLite (status: PENDING)]
      ↓
[Check Connectivity]
      ↓
  ┌───────────────┐
  │   Online?     │
  └───────────────┘
      ↓ Yes           ↓ No
[Sync to Server]    [Queue for later]
      ↓
[Update status: SYNCED]
```

## State Management

Using **Provider** for state management:

- `AuthProvider` - Authentication state
- `ProductsProvider` - Product catalog
- `CartProvider` - Shopping cart
- `SyncProvider` - Offline sync status

## API Integration

The app integrates with the NestJS backend:

| Endpoint | Purpose |
|----------|---------|
| `POST /auth/login` | Authentication |
| `GET /products` | Product catalog |
| `GET /sync/catalog` | Full catalog sync |
| `GET /sync/delta` | Incremental sync |
| `POST /sync` | Batch transaction sync |

## Dependencies

### Core
- `provider` - State management
- `dio` - HTTP client
- `sqflite` - SQLite database
- `hive` - Fast key-value storage

### UI
- `google_fonts` - Typography
- `cached_network_image` - Image caching
- `shimmer` - Loading effects

### Utilities
- `connectivity_plus` - Network status
- `flutter_secure_storage` - Secure storage
- `uuid` - Unique identifiers
- `intl` - Formatting

## Contributing

1. Create feature branch
2. Follow existing code patterns
3. Write tests for new features
4. Submit pull request

## License

Proprietary - All rights reserved
