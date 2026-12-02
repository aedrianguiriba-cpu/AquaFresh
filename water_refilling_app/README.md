# AquaFresh — Water Refilling System

A Flutter application for managing a water refilling and delivery business: customers, delivery routes, riders, orders, inventory, billing, payroll, and reporting — all running fully offline against a local SQLite database.

- **Package name:** `water_refilling_app`
- **Android application ID:** `com.aquafresh.water_refilling_app`
- **Version:** 1.0.0+1
- **Platforms:** Android, iOS, Windows (desktop). No macOS, Linux, or Web project is currently scaffolded.

---

## 1. Overview

AquaFresh is a single-business, single-device management app for a water refilling station. It supports two live user roles:

- **Admin / Owner** — manages customers, routes, riders, cleaners, inventory, pricing, billing/sales, payroll, and the activity log.
- **Rider** — views their delivery schedule, fulfills orders (pickup → deliver), and collects payments in the field.

There is **no backend/cloud service and no network calls** anywhere in the app. All data lives in a local SQLite database on the device, so the app works fully offline and each installation is its own independent dataset.

A third role, **Customer** (self-service ordering), exists in the data model (`UserRole.customer`) and has partially built screens (`lib/features/customer/`), but it is **not wired into the live navigation** — nothing in `main.dart` routes to it. Treat it as an unfinished/disabled feature, not a working part of the app.

---

## 2. Tech stack

| Concern | Library |
|---|---|
| Framework | Flutter (Dart SDK `^3.11.0`) |
| State management | [`provider`](https://pub.dev/packages/provider) (`^6.1.2`) — single app-wide `ChangeNotifier` |
| Local database | [`sqflite`](https://pub.dev/packages/sqflite) (mobile) + [`sqflite_common_ffi`](https://pub.dev/packages/sqflite_common_ffi) / [`sqlite3_flutter_libs`](https://pub.dev/packages/sqlite3_flutter_libs) (Windows/desktop) |
| Filesystem paths | `path_provider`, `path` |
| Formatting | `intl` |
| Icons | `cupertino_icons` |
| Linting | `flutter_lints` |

There is no routing package, no DI framework, and no ORM — persistence is hand-written SQL in a single helper class.

---

## 3. Project structure

```
lib/
├── main.dart                     # App entry point, bootstrap/splash flow
├── core/
│   ├── database/
│   │   └── database_helper.dart  # Singleton SQLite wrapper — all raw SQL lives here
│   ├── models/                   # Plain Dart data classes (toMap/fromMap/copyWith)
│   │   ├── activity_log.dart
│   │   ├── app_settings.dart
│   │   ├── cleaner.dart
│   │   ├── container_model.dart
│   │   ├── customer.dart
│   │   ├── expense.dart
│   │   ├── inventory_item.dart
│   │   ├── order_model.dart
│   │   ├── rider.dart
│   │   ├── route_model.dart
│   │   ├── salary_payment.dart
│   │   ├── schedule_entry.dart
│   │   ├── user_model.dart
│   │   └── wage_period.dart
│   └── providers/
│       └── app_provider.dart     # The single ChangeNotifier — state + business logic
├── features/
│   ├── auth/
│   │   ├── splash_screen.dart       # Animated water-fill splash
│   │   ├── login_screen.dart        # Username/password login
│   │   └── role_selection_screen.dart   # LEGACY — unreachable
│   ├── admin/
│   │   ├── admin_home.dart          # Admin shell (bottom nav + "More" grid)
│   │   └── screens/
│   │       ├── dashboard_screen.dart
│   │       ├── orders_screen.dart
│   │       ├── customers_screen.dart
│   │       ├── routes_screen.dart
│   │       ├── inventory_screen.dart
│   │       ├── billing_screen.dart
│   │       ├── expenses_screen.dart   # defines SalesScreen
│   │       ├── pricing_screen.dart    # app Settings screen
│   │       ├── schedule_screen.dart   # AdminScheduleScreen
│   │       ├── users_screen.dart      # Accounts + Remittance
│   │       └── activity_screen.dart
│   ├── rider/
│   │   ├── rider_home.dart           # Rider shell (dashboard/schedule/order tabs)
│   │   └── rider_selection_screen.dart   # LEGACY — unreachable
│   └── customer/                     # LEGACY / unfinished — not wired into main.dart
│       ├── customer_home.dart
│       └── customer_selection_screen.dart
└── shared/
    ├── theme/
    │   └── app_theme.dart            # Single ThemeData (no dark theme)
    └── widgets/
        ├── gradient_header.dart      # Blue gradient "hero" header used on every screen
        ├── order_tracker.dart        # Pending → Picked Up → Delivered stepper
        ├── status_chip.dart          # OrderStatusChip / PaymentChip
        ├── schedule_view.dart        # Shared weekly schedule UI (admin + rider)
        ├── stat_card.dart            # Generic KPI card
        ├── water_fab.dart            # Animated water-wave FAB
        └── water_refresh_indicator.dart  # Custom pull-to-refresh
```

There is no named-route table — navigation is done imperatively (`Navigator.push` / `pushReplacement` / `MaterialPageRoute`) from within each screen.

---

## 4. App startup flow (`main.dart`)

1. `main()` initializes Flutter bindings and, on Windows, sets up the `sqflite_common_ffi` database factory so SQLite works on desktop.
2. `runApp` wraps the app in a single `ChangeNotifierProvider<AppProvider>`.
3. `AquaFreshApp` builds a `MaterialApp` (title "AquaFresh", `AppTheme.theme`) whose `home` is `_Bootstrapper`.
4. `_Bootstrapper`:
   - Shows the animated `SplashScreen` (minimum 5 seconds) while concurrently calling `AppProvider.loadAll()` (15s timeout) to hydrate all in-memory collections from SQLite, then `AppProvider.tryAutoLogin()` to check for a persisted session file.
   - If a session is restored, routes straight to `RiderHome` or `AdminHome` depending on role.
   - Otherwise shows `LoginScreen`.
   - On load failure, shows a "Failed to start" screen with Retry.

---

## 5. Core layer

### `AppProvider` (`lib/core/providers/app_provider.dart`)

The entire app's state and business logic lives in this one `ChangeNotifier` (~900 lines), consumed via `context.watch<AppProvider>()` (reactive) / `context.read<AppProvider>()` (one-shot writes). Responsibilities:

- Holds in-memory lists for every entity (customers, orders, riders, cleaners, routes, inventory, expenses, users, activity logs, settings) and reloads + `notifyListeners()` after every mutation.
- **Auth**: `login()`, `logout()`, `saveSession()`, `tryAutoLogin()`.
- **CRUD**: `add*/update*/delete*` methods per entity, each writing through `DatabaseHelper` then refreshing in-memory state.
- **Derived reporting data**: total sales, sales-by-source, sales-by-container-type, top customers, weekly billing buckets, net profit, low-stock alerts.
- **Scheduling engine**: `getScheduleForDay`, `getTodaySchedule`, `generateScheduleOrders`, `forceGenerateOrder` — computes which customers are due for pickup/delivery on a given weekday based on their route's `days`/`pickup_days`, and creates `Order` rows for them.
- **Delivery fulfillment**: `deliverMultiple` — marks the base order delivered and creates extra `delivered` orders for additional container types picked up in the same stop, decrementing safety-seal inventory per unit.
- **Payroll**: `remitRiderSalary` / `remitCleanerSalary` — logs an `Expense` (category `wages`) + a `SalaryPayment` row and stamps `lastPaidAt`.
- Defines `enum UserRole { admin, rider, customer }` — `customer` is unused in the live app.

### `DatabaseHelper` (`lib/core/database/database_helper.dart`)

A singleton (`DatabaseHelper.instance`) wrapping one SQLite `Database`. All raw SQL (`insert*/get*/update*/delete*` per entity) lives here — there is no repository/ORM layer between this class and `AppProvider`.

- DB file: `aquafresh.db`, stored in `getApplicationSupportDirectory()` (Windows/macOS/Linux) or `getDatabasesPath()` (Android/iOS).
- Current schema version: **16**, with incremental `_onUpgrade` migrations from v2 → v16 preserved in code.

---

## 6. Data model / database schema

| Table | Key columns | Notes |
|---|---|---|
| `customers` | `id`, `name`, `is_new`, `created_at`, `route_id`, `address` | `is_new` auto-expires after 7 days |
| `containers` | `id`, `type` (`bottle`\|`roundDispenser`\|`slimGallon`), `customer_id` | A customer can own multiple container types |
| `riders` | `id`, `name`, `wage`, `wage_period` (`daily`\|`weekly`\|`monthly`), `last_paid_at` | |
| `cleaners` | same shape as `riders` | |
| `routes` | `id`, `name`, `days`, `pickup_days` | Comma-separated weekday numbers, 1=Mon..7=Sun |
| `route_riders` | `route_id`, `rider_id` | Join table, composite PK |
| `orders` | `id`, `customer_id`, `rider_id`, `route_id`, `status` (`pending`\|`inTransit`\|`delivered`), `payment_status` (`paid`\|`pending`), `container_type`, `date`, `created_at`, `is_biglaang` (unscheduled/walk-in flag), `quantity`, `unit_price`, `source` (`route`\|`unscheduled`\|`newCustomer`\|`manual`\|`customerPortal`) | Legacy status value `pickup` is mapped to `inTransit` on read |
| `inventory_items` | `id`, `type` (seeded: `safetySeal`, `waterFilter`), `stock`, `restock_threshold`, `last_restocked` | Custom items can be added with arbitrary type strings |
| `salary_payments` | `id`, `employee_type` (`rider`\|`cleaner`), `employee_id`, `employee_name`, `amount`, `wage_period`, `paid_at` | Payroll/remittance audit trail |
| `users` | `id`, `username` (unique), `password` (**plain text**), `role` (`admin`\|`rider`), `rider_id` | Seeded: `admin` / `admin1234` |
| `activity_logs` | `id`, `action`, `description`, `category`, `created_at`, `user_id` | Powers the Activity screen |
| `expenses` | `id`, `description`, `amount`, `category` (`gas`\|`maintenance`\|`electricity`\|`wages`\|`materials`), `date` | |
| `settings` | `key`, `value` | Key-value store: per-container refill price, new-gallon price, min order qty |

A separate **session file** `aquafresh_session.dat` (plain text, containing a user id) is stored alongside the DB for "stay logged in" auto-login — this is not part of SQLite and is an unencrypted login token.

---

## 7. Authentication

- Plain username/password check against the `users` table (`AppProvider.login()` — direct string comparison, **no hashing/salting**).
- Two live roles: `admin` and `rider`. Rider accounts are 1:1 linked to a `riders` row via `rider_id`; creating a rider in the Users screen auto-generates both rows, keeping the username in sync with the rider's name.
- Default seed account: **`admin` / `admin1234`**.
- "Stay logged in" writes the user id to `aquafresh_session.dat`; app start reads it back for silent auto-login. `logout()` deletes the file.
- No password reset, no token expiry, no biometric lock — acceptable for a single-business offline app, but a known limitation if the app is ever network-exposed or multi-tenant.

---

## 8. Features by role

### 8.1 Admin

`AdminHome` is the shell: a floating bottom nav with **Dashboard, Orders, Schedule, Customers**, and **More** (a grid leading to the remaining screens). The Orders tab shows a badge with the pending-order count.

| Screen | Purpose |
|---|---|
| **Dashboard** | KPIs (net profit, total sales, total expenses, today's order count), status chips, low-stock + unpaid-order alerts, 7-day order bar chart, recent orders, sales-by-container donut chart, business overview, inventory status bars. Read-only, pull-to-refresh. |
| **Orders** | Tabbed list (All/Pending/Picked Up/Delivered) with expandable cards (tracker, source badge, payment chip). FAB opens a sheet to manually create an order (pick customer → auto-fills route/rider, container type, optional overrides, "Unscheduled Pickup" flag). |
| **Customers** | Searchable/filterable (All/New/Old), paginated list. Add/Edit dialogs set name, address, container types + initial quantities, route assignment, new/old flag. |
| **Routes** | CRUD for delivery routes: name, delivery days, pickup days, assigned riders. |
| **Inventory** | Stock levels vs. threshold, "Use 1" / "Restock" (creates a `materials` expense) actions, restock history. |
| **Billing** | Per-customer or all-customers billing. All-customers mode shows delivered/unpaid totals; single-customer mode groups orders into weekly buckets with a "Pay" action per unpaid line. |
| **Sales** (`expenses_screen.dart` → `SalesScreen`) | Month/year navigable: Transactions tab (day-grouped delivered orders) and Breakdown tab (sales/expenses/profit KPIs, sales-by-source, sales-by-container, top 5 customers, expense-by-category). "Expense" button records a manual expense. |
| **Settings** (`pricing_screen.dart` → `PricingScreen`) | Pricing tab (per-container refill price, min order qty, new-gallon price, per-rider wage) and General tab (inventory thresholds, add item, quick restock). |
| **Schedule** (`AdminScheduleScreen`) | Rider picker + shared weekly schedule view; includes a "Force Generate Order" action to bypass the one-order-per-day guard. |
| **Users** | Accounts tab (admin/rider login accounts + cleaners, with Add/Edit/Delete) and Remittance tab ("Remit" button logs an expense + salary payment, with full remittance history). |
| **Activity** | Paginated, infinite-scroll audit log grouped by date, filterable by category, with a "Clear history" action. |

### 8.2 Rider

`RiderHome` is the shell: gradient header (rider name + logout) and a 5-tab nav — **Dashboard, Schedule, Pending, Picked Up, Delivered**.

- **Dashboard**: today's pending/picked-up/delivered counts, delivery progress bar, today's earnings (total/collected/uncollected), today's route customer list, 5 most recent deliveries.
- **Schedule**: the shared weekly schedule view in non-admin mode.
- **Order lists**: tap a card to toggle paid/unpaid; "Mark Picked Up" transitions `pending → inTransit`; from Picked Up, "Deliver" opens a dialog to confirm final per-container-type quantities and calls `deliverMultiple` (updates the base order, creates extra delivered orders for additional container types, decrements inventory).

### 8.3 Customer (unfinished, not live)

`customer_home.dart` / `customer_selection_screen.dart` implement a self-service ordering flow (place an order, view history, tagged `OrderSource.customerPortal`) but nothing in `main.dart` routes to them. Treat as a future/disabled feature, not part of the supported app.

---

## 9. Shared UI (`lib/shared/`)

- **`app_theme.dart`** — single `ThemeData` (Material 3), color palette: primary `#0277BD`, accent `#00BCD4`, success `#43A047`, warning `#FB8C00`, danger `#E53935`, surface `#F5F9FC`. No dark theme defined.
- **`gradient_header.dart`** — the blue gradient "hero" header used atop nearly every screen, with optional back button, action icons, and a bottom slot for tabs/filters.
- **`order_tracker.dart`** — horizontal Pending → Picked Up → Delivered stepper.
- **`status_chip.dart`** — `OrderStatusChip`, `PaymentChip`.
- **`schedule_view.dart`** — `ScheduleTabView` / `ScheduleDayView`, the weekly schedule UI shared by admin and rider.
- **`stat_card.dart`** — generic KPI card.
- **`water_fab.dart`** — animated water-wave FAB.
- **`water_refresh_indicator.dart`** — custom pull-to-refresh styled as a water droplet.

---

## 10. Known limitations / things to be aware of

- **No network layer at all** — purely local/offline, single device. There is no sync between an admin's device and a rider's device; each install has its own database.
- **Passwords are stored and compared in plain text.**
- **Session token is an unencrypted file** containing a raw user id.
- Several files are dead code left from an earlier "pick a role / pick a profile" UX (`role_selection_screen.dart`, `customer_selection_screen.dart`, `customer_home.dart`, `rider_selection_screen.dart`) — not reachable from the live navigation graph.
- `is_biglaang` (order column) is a legacy name (Tagalog) for the "unscheduled/walk-in order" flag.
- `macos/`, `linux/`, and `web/` platform folders don't exist yet, even though some defensive `Platform.isLinux`/`Platform.isMacOS` branches exist in code — those are currently dead paths.
- `test/widget_test.dart` is the default Flutter smoke test only; there is no real test suite.

---

## 11. Getting started

### Prerequisites
- Flutter SDK compatible with Dart `^3.11.0`.
- For Windows desktop builds: Visual Studio with the "Desktop development with C++" workload.

### Run
```bash
flutter pub get
flutter run            # pick a connected device/emulator, or -d windows
```

### Build
```bash
flutter build apk        # Android
flutter build ios        # iOS (requires macOS + Xcode)
flutter build windows     # Windows desktop
```

### Default login
```
username: admin
password: admin1234
```
