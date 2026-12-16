# MoodDrop Courier 🛵

The delivery side of **MoodCart**. A courier picks up new orders, delivers them
with a **photo + GPS proof**, and **every order whose number ends with 5
(#5, #15, #25 …) is completely free for the customer** — the courier sees
"FREE — don't collect cash".

> Demo account: **`student@narxoz.kz` / `123456`** (or sign up — stored in SQLite).

## Screenshots

| New orders | Order page (#5 is free) | Free tab | Map |
|---|---|---|---|
| <img src="docs/screenshots/orders_free.jpg" width="200" alt="New orders with a green banner: next order #5 is free"> | <img src="docs/screenshots/order_free.jpg" width="200" alt="Order from MoodCart: accept it and it becomes order #5, free"> | <img src="docs/screenshots/free_tab.jpg" width="200" alt="Free tab with a stamp card"> | <img src="docs/screenshots/map.jpg" width="200" alt="Map of orders around Almaty"> |

| My deliveries | Live order from MoodCart |
|---|---|
| <img src="docs/screenshots/active.jpg" width="200" alt="My deliveries: five accepted orders, #5 is free"> | <img src="docs/screenshots/live_order.jpg" width="200" alt="Notification: new order from MoodCart, OPEN"> |

## Features

| Area | What is inside |
|---|---|
| ⭐ Free orders | Rule in `models/free_order_rule.dart`. **Free tab**: stamp card (10 cells, #5/#15 gift), "next free in N", money customers saved, list of free orders. Banner on the Orders list, green badge on the tab, notice on the order page |
| Orders | Live REST API (dummyjson `/carts` + `/users`, two requests in parallel), Loading → Success → Error + Retry, offline copy, debounced search, pull-to-refresh |
| Order page | Hero photo → `PageView` carousel, customer, items, map preview, **Call / SMS / Navigate**, Accept → Picked up → Confirm delivery |
| Proof of delivery | Camera / gallery (`image_picker`), GPS (`geolocator`), runtime permissions, photo saved in the app folder |
| Map | OpenStreetMap (`flutter_map`): new orders, my orders, FREE ones, "Locate me" + line to the nearest delivery |
| Stats | Today / all time: delivered, cash collected, free orders, average delivery time |
| Auth (BLoC) | `AuthCubit`, SQLite accounts with salted PBKDF2-SHA256, remember me in secure storage |
| State | `DeliveryBloc` (events), `AuthCubit`, Provider for theme and the order feed |
| Offline | Theme before `runApp()`, jobs + order counter + last orders on disk (`jsonEncode`) |
| MoodCart link | Live orders from the shop app through **Firebase Firestore** (`snapshots()` stream, "🔔 New order" banner). Offline fallback: **QR code** (`mobile_scanner`) or deep link `narxoz://delivery/import?d=…` |
| Bonus | Secure storage, deep link `narxoz://delivery/order/<id>`, debounce, custom icon + splash |

## Structure

```
lib/
├── blocs/       # AuthCubit, DeliveryBloc (events / states with Equatable)
├── core/        # theme, router (auth redirect, deep links)
├── models/      # DeliveryOrder, Product, Customer, DeliveryJob, CourierStats, FreeOrderRule
├── providers/   # OrdersFeedProvider (API + offline), ThemeProvider
├── screens/     # login, register, orders, order detail, active, map, free, profile, proof, scan, import
├── services/    # API, SharedPreferences, secure storage, SQLite, camera + GPS, call/SMS
└── widgets/     # order card, stamp card, stat tiles, map, contact buttons ...
```

## Run

```bash
flutter pub get
dart run flutter_launcher_icons
dart run flutter_native_splash:create
flutter test
flutter run
```

### Demo flow (3 minutes)

1. Log in → **Orders**: banner "4 more orders until a FREE one".
2. Open an order (Hero + photo carousel) → **Accept** → the *Active* badge shows 1.
3. Accept 4 more → order **#5** is green "FREE — don't collect cash"; Free tab stamp card fills up.
4. Active → order → **Picked up** → **Confirm delivery** → photo + GPS.
5. Profile → today's stats. Kill the app and reopen: everything is still there.

### Order from MoodCart

1. MoodCart: checkout → the order is written to Firestore (`orders` collection).
2. MoodDrop listens with `snapshots()` → "🔔 New order from MoodCart" → **OPEN**.
3. No internet? MoodCart's **Send to courier** sheet shows a QR code: MoodDrop →
   New orders → scan icon (or paste the link on an emulator). Same phone:
   **Open MoodDrop** opens it directly.
4. Firebase start is wrapped in `try/catch` + timeout: without it the app still
   starts and the QR code works.

### Deep link

```bash
adb shell am start -a android.intent.action.VIEW -d "narxoz://delivery/order/12"
xcrun simctl openurl booted "narxoz://delivery/order/12"
```

### Notes

- dummyjson coordinates are spread around the world, so customers are placed
  around Almaty (stable position from the user id) to make the map useful.
- The map line is a straight direction line, not a road route (routing needs a paid API).
- GPS on the emulator: ⋯ → Location → `43.238949, 76.889709` → Set location.
