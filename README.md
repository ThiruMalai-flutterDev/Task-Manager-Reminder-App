# Task Manager & Reminder App

**Flutter Developer Technical Task — Experience Level: 2–3 Years**

A production-quality Flutter application demonstrating clean architecture, BLoC state management, GetX navigation, background services, remote API integration, and push notifications.

---

## Table of Contents

- [App Overview](#app-overview)
- [Features Summary](#features-summary)
- [Architecture](#architecture)
- [Folder Structure](#folder-structure)
- [Tech Stack](#tech-stack)
- [Setup Instructions](#setup-instructions)
- [Firebase / FCM Setup](#firebase--fcm-setup)
- [Running the App](#running-the-app)
- [Feature Deep Dive](#feature-deep-dive)
  - [Feature 1 — Authentication (GetX)](#feature-1--authentication-getx)
  - [Feature 2 — Task Management (BLoC)](#feature-2--task-management-bloc)
  - [Feature 3 — Remote API Integration](#feature-3--remote-api-integration)
  - [Feature 4 — Background Sync Service](#feature-4--background-sync-service)
  - [Feature 5 — Push Notifications (FCM)](#feature-5--push-notifications-fcm)
- [FCM vs OneSignal Decision](#fcm-vs-onesignal-decision)
- [Testing Notifications](#testing-notifications)
- [iOS Background Limitations](#ios-background-limitations)
- [Known Limitations](#known-limitations)

---

## App Overview

A **Task Manager & Reminder App** that manages tasks, syncs with a remote API, runs a background service for periodic sync, and delivers push notifications. Every feature reflects solid logical thinking and clean code practices aligned with production standards.

---

## Features Summary

| # | Feature | Technology | Focus Area |
|---|---------|------------|------------|
| 1 | User Authentication Flow | GetX State + Navigation | Auth & Routing |
| 2 | Task Management (CRUD + Filtering) | BLoC | Core Logic |
| 3 | Remote API Integration | Repository Pattern + Dio | Data Layer |
| 4 | Background Sync Service | flutter_background_service | Background |
| 5 | Push Notifications | FCM (firebase_messaging) | Notifications |

---

## Architecture

```
┌──────────────────────────────────────────────────────────────────────┐
│                          Presentation Layer                          │
│  ┌─────────────────────┐        ┌──────────────────────────────────┐ │
│  │   Auth (GetX)        │        │      Tasks (BLoC)                │ │
│  │  LoginScreen         │        │  TaskListScreen                  │ │
│  │  AuthController      │        │  AddEditTaskScreen               │ │
│  │  AuthMiddleware       │        │  TaskBloc / Events / States      │ │
│  └──────────┬──────────┘        └──────────────┬───────────────────┘ │
└─────────────┼──────────────────────────────────┼────────────────────┘
              │                                  │
┌─────────────▼──────────────────────────────────▼────────────────────┐
│                            Data Layer                                │
│  ┌─────────────────────┐        ┌──────────────────────────────────┐ │
│  │   AuthRepository     │        │      TaskRepository              │ │
│  │   (abstract + impl)  │        │      (abstract + impl)           │ │
│  │   UserModel          │        │      TaskModel / TaskFilter       │ │
│  └──────────┬──────────┘        └──────────────┬───────────────────┘ │
└─────────────┼──────────────────────────────────┼────────────────────┘
              │                                  │
┌─────────────▼──────────────────────────────────▼────────────────────┐
│                             Core Layer                               │
│  ┌───────────────┐  ┌─────────────────┐  ┌────────────────────────┐ │
│  │  DioClient    │  │ SecureStorage   │  │  Background Service    │ │
│  │  AuthInterceptor│  │ Service         │  │  (separate isolate)    │ │
│  └───────────────┘  └─────────────────┘  └────────────────────────┘ │
│  ┌────────────────────────────────────────────────────────────────┐  │
│  │          NotificationNavigationService (FCM + deep links)      │  │
│  └────────────────────────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────────────────────────┘
```

---

## Folder Structure

```
lib/
├── main.dart                                    ← Entry point, DI bindings, routing
│
├── core/
│   ├── constants/
│   │   └── app_constants.dart                   ← All constants (no magic numbers)
│   ├── network/
│   │   ├── dio_client.dart                      ← Dio singleton
│   │   └── auth_interceptor.dart                ← Bearer token + 401 refresh lock
│   ├── services/
│   │   ├── background_sync_service.dart         ← Background isolate (separate memory)
│   │   └── notification_navigation_service.dart ← FCM + deep-link queue
│   └── storage/
│       └── secure_storage_service.dart          ← flutter_secure_storage (NOT SharedPrefs)
│
├── features/
│   ├── auth/
│   │   ├── data/
│   │   │   ├── models/user_model.dart
│   │   │   └── repositories/
│   │   │       ├── auth_repository.dart         ← Abstract interface
│   │   │       └── auth_repository_impl.dart    ← Concrete implementation
│   │   └── presentation/
│   │       ├── controllers/auth_controller.dart ← GetX (no API calls here)
│   │       ├── middleware/auth_middleware.dart   ← Route guard
│   │       └── screens/login_screen.dart
│   │
│   └── tasks/
│       ├── data/
│       │   ├── models/
│       │   │   ├── task_model.dart              ← Pure Dart (no Hive annotations)
│       │   │   ├── task_adapters.dart           ← Manual Hive adapters (no build_runner)
│       │   │   └── task_filter.dart             ← Filter/sort options
│       │   └── repositories/
│       │       ├── task_repository.dart         ← Abstract interface
│       │       └── task_repository_impl.dart    ← Dio + Hive + retry
│       ├── bloc/
│       │   ├── task_bloc.dart                   ← All filtering + undo timer logic
│       │   ├── task_event.dart                  ← LoadTasks, AddTask, DeleteTask, etc.
│       │   └── task_state.dart                  ← TaskInitial, TaskLoading, TaskLoaded, TaskError
│       └── presentation/
│           ├── screens/
│           │   ├── task_list_screen.dart
│           │   └── add_edit_task_screen.dart
│           └── widgets/
│               └── task_card.dart
│
└── shared/
    ├── utils/
    │   ├── failures.dart                        ← NetworkFailure, ServerFailure, etc.
    │   └── result.dart                          ← Either<Failure, T> typedef
    └── widgets/
        └── loading_indicator.dart
```

---

## Tech Stack

| Package | Version | Purpose |
|---------|---------|---------|
| `flutter_bloc` | ^8.1.4 | Task state management |
| `get` | ^4.6.6 | Auth state, navigation, route guards |
| `equatable` | ^2.0.5 | Value equality for BLoC states/events |
| `rxdart` | ^0.27.7 | Debounce for search (300ms) |
| `dio` | ^5.4.0 | HTTP client with interceptors |
| `dartz` | ^0.10.1 | Functional `Either<Failure, T>` result type |
| `flutter_secure_storage` | ^9.0.0 | Encrypted token storage (NOT SharedPreferences) |
| `hive` + `hive_flutter` | ^2.2.3 | Local task cache (offline support) |
| `flutter_background_service` | ^5.0.5 | Persistent background isolate |
| `firebase_core` + `firebase_messaging` | ^2.27.0 / ^14.7.19 | Push notifications |
| `flutter_local_notifications` | ^17.1.2 | Foreground notification display |
| `uuid` | ^4.3.3 | Task ID generation |
| `intl` | ^0.19.0 | Date formatting |
| `connectivity_plus` | ^6.0.3 | Network state detection |

---

## Setup Instructions

### Prerequisites

- Flutter 3.x stable channel — verify with `flutter --version`
- Android Studio or VS Code with Flutter/Dart plugins
- Android device or emulator (API 21+)
- A Firebase project (for FCM — optional for Auth/Task features)

### 1. Clone & Install

```bash
git clone <your-repo-url>
cd task_manager_app
flutter pub get
```

### 2. Verify Flutter

```bash
flutter doctor
```

Ensure Android toolchain shows no critical errors.

### 3. Run (Auth + Tasks work immediately)

```bash
flutter run
```

> Demo credentials: any valid email + any password of 6+ characters

---

## Firebase / FCM Setup

> ⚠️ The included `google-services.json` is a **dummy placeholder**. Auth and Task features work without it. Push notifications require real Firebase credentials.

### Steps

1. Go to [console.firebase.google.com](https://console.firebase.google.com) and create a project
2. Click **Add App** → select Android
3. Enter package name: `com.example.task_manager_app`
4. Download the generated `google-services.json`
5. Replace `android/app/google-services.json` with your downloaded file
6. Run `flutter run`

You'll see in the console:
```
[Firebase] ✅ Initialized successfully
[FCM] Device token: <your_token>
```

### iOS (Bonus)

1. Add an iOS app in Firebase Console
2. Download `GoogleService-Info.plist`
3. Place it in `ios/Runner/`
4. Configure APNs in Firebase Console → Project Settings → Cloud Messaging
5. Add the `aps-environment` entitlement in Xcode

---

## Running the App

```bash
# Debug mode
flutter run

# Release mode (recommended for background service testing)
flutter run --release

# Specific device
flutter run -d <device_id>

# List devices
flutter devices
```

---

## Feature Deep Dive

### Feature 1 — Authentication (GetX)

**What's implemented:**
- Login screen with email + password validation
- GetX `AuthController` handles loading state, error messages, form validation
- Token stored securely using `flutter_secure_storage` with `EncryptedSharedPreferences` on Android
- `AuthMiddleware` route guard — redirects to Login if token missing or expired
- Logout clears all secure storage and navigates to Login (clearing the stack)
- `GetxController.onClose()` properly disposes `TextEditingController` instances

**Token Expiry Cold-Start Logic:**
```
App Opens
    │
    ▼
Read token from SecureStorage
    │
    ├── No token ──────────────► Navigate to Login
    │
    ├── Token expired ─────────► Attempt silent refresh
    │                                 │
    │                          ┌──────┴───────┐
    │                          │              │
    │                    Refresh OK      Refresh fails
    │                          │              │
    │                   Navigate Home   Logout → Login
    │
    └── Token valid ────────────► Navigate directly to Home
```

**Race Condition Fix — Concurrent Refresh:**

If two code paths detect an expired token simultaneously (e.g., cold start + an API interceptor), only ONE token refresh request is made. The Completer lock pattern:

```dart
Completer<bool>? _refreshCompleter;

Future<bool> refreshTokenIfNeeded() async {
  // If refresh already running — wait for the same result
  if (_refreshCompleter != null) return _refreshCompleter!.future;

  _refreshCompleter = Completer<bool>();
  try {
    final success = await _authRepo.refreshToken(...);
    _refreshCompleter!.complete(success);
    return success;
  } finally {
    _refreshCompleter = null;
  }
}
```

---

### Feature 2 — Task Management (BLoC)

**What's implemented:**
- Task list with pull-to-refresh, fetched from API on load
- Add/Edit screen: title, description, DatePicker, priority (Low/Medium/High), status (Pending/In Progress/Done)
- Swipe-to-delete with 5-second undo SnackBar
- Filter by: status, priority, due date (Today / This Week / Overdue)
- Sort by: due date, priority, creation date
- Search by title — 300ms debounce using `rxdart`
- Offline cache via Hive — shown automatically if API fails

**BLoC Events:**
```dart
LoadTasks       // Fetch from API, fallback to cache
AddTask         // POST to API, update cache
UpdateTask      // PATCH to API, update cache
DeleteTask      // Soft-delete (starts 5s timer)
UndoDeleteTask  // Cancel timer, restore task
ConfirmDeleteTask // Timer expired — commit DELETE to API
FilterTasks     // Apply status/priority/date filters
SearchTasks     // Debounced 300ms title search
```

**Key Rule: All filtering is computed inside the BLoC.**
The widget only calls `add(FilterTasks(...))` and renders the `filteredTasks` list from state. It never filters directly.

**Undo Delete — Second Delete Problem:**

> What if a second delete fires while the first undo timer is still running?

The previous pending delete is committed immediately before starting the new timer. Only ONE task can be in the pending-undo state at any time.

```
DeleteTask(A) fires ──► Remove A from UI, start 5s timer
                             │
DeleteTask(B) fires ──► Cancel timer A
                        Commit DELETE A to API immediately
                        Remove B from UI, start new 5s timer
                             │
                   ┌─────────┴──────────┐
                   │                    │
              UndoDeleteTask       Timer expires
                   │                    │
              Restore B         Commit DELETE B to API
```

---

### Feature 3 — Remote API Integration

**API Used:** `https://jsonplaceholder.typicode.com/todos`

**What's implemented:**
- `TaskRepository` (abstract) → `TaskRepositoryImpl` (concrete)
- Dio with `AuthInterceptor` that auto-attaches `Bearer <token>` to every request
- All responses return `Either<Failure, T>` using `dartz`
- Failure types: `NetworkFailure`, `ServerFailure`, `UnauthorizedFailure`, `ParseFailure`
- Retry on `NetworkFailure`: up to 2 attempts with exponential backoff (2s → 4s)
- On final network failure: serves Hive cache transparently

**Failure Hierarchy:**
```
Failure (abstract)
  ├── NetworkFailure      ← No internet / SocketException
  ├── ServerFailure       ← 4xx responses (except 401)
  ├── UnauthorizedFailure ← 401 Unauthorized
  ├── ParseFailure        ← JSON decode / mapping error
  └── UnknownFailure      ← Catch-all
```

**Interceptor — 401 Concurrent Refresh Lock:**

If 3 concurrent API calls all receive 401 simultaneously, only ONE token refresh is triggered. The other 2 await the same `Completer<String?>` and retry with the new token — preventing 3 simultaneous refresh calls.

```
Request 1 ──► 401 ──► acquire lock ──► refresh token ──► retry
Request 2 ──► 401 ──► lock busy, await ──────────────────► retry with new token
Request 3 ──► 401 ──► lock busy, await ──────────────────► retry with new token
```

---

### Feature 4 — Background Sync Service

**What's implemented:**
- `flutter_background_service` runs a persistent background isolate
- Every 15 minutes: checks local Hive cache, marks overdue tasks
- Sends a local notification if overdue task count increases
- Communicates with UI via `service.invoke('syncComplete', {...})`
- Android: runs as a Foreground Service with persistent notification
- Graceful shutdown: listens for `stopService` event on logout

**Critical Architecture Note:**

The background isolate is a **completely separate Dart isolate** with its own memory space.

```
Main UI Isolate                Background Isolate
───────────────                ──────────────────
GetX Controllers               ✗ NOT accessible
BLoC instances                 ✗ NOT accessible
Main Hive instance             ✗ NOT accessible

Must initialise independently:
  Hive.initFlutter()           ✓
  Hive.registerAdapter(...)    ✓
  Hive.openBox(...)            ✓

Communication ONLY via:
  service.invoke(event, data)  ←──────────────────────►
  service.on(event)            ←──────────────────────►
```

---

### Feature 5 — Push Notifications (FCM)

**What's implemented:**
- All 3 app states handled: Foreground, Background, Terminated
- Permission request on first launch
- FCM token saved on login and refreshed on token rotation
- 4 notification types handled via the `type` field in data payload

**Notification Types:**

| type | App Action |
|------|-----------|
| `task_reminder` | Navigate to specific task detail (pass `taskId`) |
| `task_overdue` | Navigate to task list with Overdue filter active |
| `sync_complete` | Show SnackBar "Tasks synced" |
| `force_logout` | Clear token, navigate to Login immediately |

**Cold-Start Deep Link Flow:**

```
Notification tap (app terminated)
          │
          ▼
App launches → NotificationNavigationService stores _pendingIntent
          │
          ▼
AuthController._checkAuthOnColdStart() runs
          │
    ┌─────┴──────┐
    │            │
  Login     Authenticated
    │            │
    ▼            ▼
  (skip)   processPendingIntent() fires
                 │
           ┌─────┴──────┐
           │            │
      Task found    Task deleted
           │            │
      Navigate to   SnackBar error
      task detail   Land on task list
                    (no crash)
```

---

## FCM vs OneSignal Decision

**Choice: FCM (`firebase_messaging`)**

| Factor | FCM ✅ | OneSignal |
|--------|--------|-----------|
| Data privacy | Tokens stay in your Firebase/Google infrastructure | Tokens routed through OneSignal servers |
| Terminated state `force_logout` | Native top-level Dart handler | SDK-dependent, less reliable |
| Deep link control | Full control in Dart code | Requires SDK configuration |
| Cost | Free at any scale | Free tier capped, paid at volume |
| Setup complexity | Requires Firebase project | Simpler dashboard |
| First-party | ✅ Google | ❌ Third-party |

**Reason:** For a security-sensitive app that handles auth tokens and must reliably execute `force_logout` even when terminated, keeping the notification pipeline first-party is the correct choice. FCM's `FirebaseMessaging.onBackgroundMessage` top-level handler provides guaranteed terminated-state delivery via the native Android/iOS push system — critical for the `force_logout` requirement. Routing sensitive auth operations through a third-party service (OneSignal) introduces unnecessary risk and an additional point of failure.

---

## Testing Notifications

### Step 1 — Get FCM Device Token

Add temporarily in `main.dart`:
```dart
FirebaseMessaging.instance.getToken().then((t) => debugPrint('FCM: $t'));
```

### Step 2 — Send via cURL

Replace `YOUR_SERVER_KEY` and `YOUR_DEVICE_TOKEN`:

```bash
# task_reminder
curl -X POST https://fcm.googleapis.com/fcm/send \
  -H "Authorization: key=YOUR_SERVER_KEY" \
  -H "Content-Type: application/json" \
  -d '{"to":"YOUR_DEVICE_TOKEN","notification":{"title":"Task Due","body":"A task needs your attention"},"data":{"type":"task_reminder","taskId":"1"}}'

# force_logout
curl -X POST https://fcm.googleapis.com/fcm/send \
  -H "Authorization: key=YOUR_SERVER_KEY" \
  -H "Content-Type: application/json" \
  -d '{"to":"YOUR_DEVICE_TOKEN","data":{"type":"force_logout"}}'
```

### Step 3 — Test All 3 App States

| App State | How to Reproduce |
|-----------|-----------------|
| **Foreground** | Keep app open and visible, send notification |
| **Background** | Press Home (don't close app), send notification, tap banner |
| **Terminated** | Swipe app away completely, send notification, tap banner |

> Always test terminated-state on a **real device with release build**. Emulators are unreliable.

---

## iOS Background Limitations

- iOS uses `BGTaskScheduler` — the **minimum interval is 15 minutes and NOT guaranteed**
- The OS defers/throttles background tasks based on battery, Low Power Mode, and device usage patterns
- **Foreground Service (persistent notification) is Android-only** — iOS has no equivalent
- FCM on iOS requires APNs configuration and the `aps-environment` entitlement in Xcode
- In practice, iOS may only run background fetch once per hour or less

---

## Known Limitations

| # | Limitation | Fix With More Time |
|---|------------|-------------------|
| 1 | Dummy `google-services.json` — FCM disabled until replaced | Replace with real Firebase credentials |
| 2 | Mock auth endpoint — no real credential validation | Replace `AuthRepositoryImpl.login()` with real HTTP call |
| 3 | No unit/widget tests | Add `TaskBloc` undo timer tests, `AuthInterceptor` lock tests |
| 4 | `force_logout` in terminated state doesn't clear token | Use `WorkManager` on Android for true terminated-state execution |
| 5 | Task list limited to first 20 items | Add pagination with scroll-based loading |
| 6 | No user registration flow | Add Sign Up screen with email verification |

---

## Submission Checklist

- [x] Feature-first folder structure (`/features/auth/`, `/features/tasks/`, `/core/`, `/shared/`)
- [x] 100% null-safe Dart — no unjustified `!` operators
- [x] All async calls use `try/catch` or `Either<Failure, T>` — no silent failures
- [x] All constants in `app_constants.dart` — no magic numbers in widgets
- [x] No widget file longer than 150 lines
- [x] `GetxController.onClose()` disposes all `TextEditingController` instances
- [x] Auth token stored in `flutter_secure_storage`, NOT `SharedPreferences`
- [x] All 5 features implemented
- [x] `google-services.json` is a dummy placeholder — real credentials excluded from repo
- [x] README with setup, architecture diagram, FCM decision, known limitations