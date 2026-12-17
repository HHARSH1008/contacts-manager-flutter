# Contacts Manager – Flutter

An offline-first Contacts Manager application built with Flutter. The application fetches contacts from the DummyJSON Users API, stores them locally using Drift and SQLite, and supports contact management with a queued synchronization mechanism.

## Features

- **Contacts Listing:** Fetch and display contacts with name, email, phone number and avatar.
- **Pagination:** Load contacts incrementally using API pagination.
- **Search:** Search locally stored contacts by name and email with debouncing.
- **Contact Details:** View individual contact information.
- **Create Contact:** Add new contacts with form validation.
- **Edit Contact:** Update existing contact information.
- **Delete Contact:** Delete contacts with confirmation.
- **Offline-First Storage:** Store and retrieve contacts using a local SQLite database.
- **Sync Queue:** Queue offline create, update and delete operations.
- **Automatic Sync Trigger:** Attempt synchronization when network connectivity becomes available.
- **Retry Mechanism:** Failed operations use exponential backoff.

## Tech Stack

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform UI |
| Dart | Programming language |
| Riverpod | State management and dependency injection |
| Drift | Local database |
| SQLite | Persistent local storage |
| Dio | HTTP networking |
| go_router | Navigation |
| connectivity_plus | Network connectivity monitoring |
| Mocktail | Unit test mocking |
| DummyJSON | Contacts API |

## Architecture

The project follows a layered architecture inspired by Clean Architecture.

```text
lib/
├── core/
│   ├── constants/
│   ├── errors/
│   ├── network/
│   └── router/
│
├── database/
│   ├── app_database.dart
│   ├── app_database.g.dart
│   └── database_provider.dart
│
├── features/
│   └── contacts/
│       ├── data/
│       │   ├── datasources/
│       │   ├── models/
│       │   └── repositories/
│       │
│       ├── domain/
│       │   ├── entities/
│       │   └── repositories/
│       │
│       └── presentation/
│           ├── providers/
│           ├── screens/
│           └── widgets/
│
└── services/
```

### Architecture Layers

- **Presentation:** Flutter screens, widgets and Riverpod providers.
- **Domain:** Contact entities and repository contracts.
- **Data:** Local and remote data sources, API models and repository implementation.
- **Database:** Drift-based SQLite persistence.
- **Core:** Networking and application routing.

The presentation layer accesses contact operations through the repository provider.

## API Integration

API: https://dummyjson.com/users

Documentation: https://dummyjson.com/docs/users

The application uses the following endpoints:

| Method | Endpoint | Purpose |
|---|---|---|
| GET | `/users` | Fetch contacts |
| POST | `/users/add` | Simulate contact creation |
| PUT | `/users/{id}` | Simulate contact update |
| DELETE | `/users/{id}` | Simulate contact deletion |

DummyJSON simulates write operations and does not permanently persist created, updated or deleted users on its server. The application maintains its local contact state independently.

## Offline-First Strategy

Drift and SQLite provide local persistence.

The application reads contact data from the local database. Remote API responses are saved locally before the updated data is reflected through database streams.

### Synchronization Workflow

1. A contact operation is saved locally.
2. A corresponding operation is added to the sync queue.
3. When connectivity becomes available, the application attempts to process queued operations.
4. Successful operations are removed from the queue.
5. Failed operations are retained with an updated retry count and next retry time.

### Queue Operations

- `create`
- `update`
- `delete`

### Retry Strategy

Failed synchronization operations use exponential backoff.

Example retry delays:

- 2 seconds
- 4 seconds
- 8 seconds
- 16 seconds

The delay increases up to a maximum of 3600 seconds.

### Conflict and Ordering Considerations

The local data source handles several offline mutation cases:

- Multiple edits to a pending local creation are coalesced.
- Editing a contact with a pending deletion is prevented.
- Deleting a contact that has never been synchronized removes its local queued operations.
- Pending updates are removed when a synchronized contact is deleted.

The sync service also checks for newer pending updates before marking a contact as synchronized.

## Installation and Setup

### Prerequisites

- Flutter SDK
- Dart SDK
- Android Studio or VS Code
- Android emulator or physical device

### Clone Repository

```bash
git clone YOUR_GITHUB_REPOSITORY_URL
cd contacts_manager
```

### Install Dependencies

```bash
flutter pub get
```

### Generate Drift Database Code

```bash
dart run build_runner build --delete-conflicting-outputs
```

### Run Application

```bash
flutter run
```

## Testing

Run static analysis:

```bash
flutter analyze
```

Run all tests:

```bash
flutter test
```

Generate test coverage:

```bash
flutter test --coverage
```

### Current Test Coverage

The project currently includes:

- Local data source tests.
- Sync service tests.
- Repository unit tests using Mocktail.
- Contacts Manager application widget test.

**Latest verified test result:** 14 tests passed.

Coverage percentage should be generated and reported from the latest `coverage/lcov.info` file.

## Known Limitations

- DummyJSON does not permanently save write operations on its server.
- Synchronization retries are triggered by the application's sync mechanism; a guaranteed background retry scheduler is not implemented.
- The sync queue does not yet provide full crash-safe idempotency for every possible network interruption.
- Network connectivity status does not guarantee that the internet or API server is reachable.
- Automated tests cover important local database, repository and sync service scenarios, but do not cover every possible edge case.

## Assumptions

- The local database is the primary source of truth for displayed contacts.
- Remote contact changes are fetched through the DummyJSON API.
- Local mutations should remain available even when the device is offline.
- DummyJSON write responses are treated as simulated server acknowledgements.

## Author

**Harsh Poriya**

MCA Student | Flutter Developer

GitHub: https://github.com/HHARSH1008

---

Built as an offline-first Flutter Contacts Manager project.


## 📸 Application Screenshots

### 1. Contacts List
Displays all contacts with their names, email addresses and profile avatars.

![Contacts List](screenshots/contacts-list.webp)

### 2. Search Contacts
Search contacts by name or email address.

![Search Contacts](screenshots/search-contacts.webp)

### 3. Create Contact
Add a new contact with name, email and phone number.

![Create Contact](screenshots/create-contact.webp)

### 4. Edit Contact
Update the information of an existing contact.

![Edit Contact](screenshots/edit-contact.webp)
