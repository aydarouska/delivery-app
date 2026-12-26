<div align="center">

<img src="design/icons/customer.svg" width="88" alt="Customer app icon"> <img src="design/icons/driver.svg" width="88" alt="Driver app icon"> <img src="design/icons/restaurant.svg" width="88" alt="Restaurant dashboard icon">

# Delivery Platform — Customer · Driver · Restaurant

**A food-delivery system built with Flutter and Supabase: three apps, one codebase.**

[English](#english) · [العربية](#arabic)

</div>

[![CI](../../actions/workflows/ci.yml/badge.svg)](../../actions/workflows/ci.yml)
![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)
![Supabase](https://img.shields.io/badge/Supabase-Postgres%20%7C%20Realtime%20%7C%20Edge%20Functions-3ECF8E?logo=supabase)
![License](https://img.shields.io/badge/license-All%20rights%20reserved-lightgrey)


## 🚀 Live demo

| | |
|---|---|
| 🌐 **Demo page** | **[aydarouska.github.io/delivery-app](https://aydarouska.github.io/delivery-app/)** |
| 🖥️ Restaurant dashboard (web) | [Open the dashboard](https://aydarouska.github.io/delivery-app/dashboard/) |
| 📱 Customer app (Android) | [Download APK](https://aydarouska.github.io/delivery-app/download/customer-app.apk) |
| 🛵 Driver app (Android) | [Download APK](https://aydarouska.github.io/delivery-app/download/driver-app.apk) |

Demo accounts (password `Demo@12345`): `customer@demo.app` · `driver@demo.app` · `restaurant@demo.app`. Every login screen also has a one-tap demo button.

---

<a id="english"></a>

## Overview

A production-style food-delivery system with a customer app, a driver app and a restaurant web dashboard. It covers real-time order flow, live driver tracking, online payments with verified webhooks, and push notifications. The interface is available in English (default) and Arabic with full right-to-left layout. Users switch on the login screen or in their account, and the choice is saved on the device.

**Platforms:** the customer and driver apps share one Flutter codebase for **Android and iOS**; the restaurant dashboard runs on the **web**. The ready-to-install demo is an Android APK. Every app change is also compiled for iPhone on GitHub ([iOS build](https://github.com/aydarouska/delivery-app/actions/workflows/ios.yml), unsigned). Installing on an iPhone needs an Apple signing account.

---

## ✨ Features

| | Customer app 📱 | Driver app 🛵 | Restaurant dashboard 🖥️ |
|---|---|---|---|
| Auth | Email sign-up / login, one-tap demo account | Same, driver role | Same, restaurant role + onboarding |
| Core | Browse & search restaurants, live menu, cart, checkout with map-picked address | See available deliveries, claim one (atomic), step-by-step delivery | Kanban board of live orders, accept / reject / prepare / ready |
| Real-time | Order status + **driver moving on the map**, ETA | Publishes GPS every few seconds (background-capable) | New-order alert, **track the driver** on a map |
| Payments | Cash, **Stripe Payment Sheet**, **Paymob Unified Checkout** (cards & wallets) | Shows "collect cash" vs "paid" | Payment status per order |
| Extras | Push notifications, cancel order, call driver | Google Maps navigation, call customer, earnings, **route simulator** for demos | Menu CRUD + availability toggle, open/close switch, daily stats |

## 🧱 Architecture

```mermaid
flowchart LR
  subgraph Apps["Flutter apps (Dart workspace)"]
    C[Customer app<br/>Android / iOS]
    D[Driver app<br/>Android / iOS]
    R[Restaurant dashboard<br/>Web]
    S[[packages/shared<br/>models · repositories · theme · widgets]]
    C --- S
    D --- S
    R --- S
  end

  subgraph SB["Supabase"]
    DB[(Postgres<br/>RLS + RPC functions)]
    RT[Realtime]
    EF[Edge Functions<br/>create-payment · stripe-webhook<br/>paymob-webhook · send-push]
  end

  C & D & R -->|RPC / queries| DB
  DB --> RT -->|live orders & driver location| C & D & R
  C -->|start payment| EF
  EF <-->|intent / intention| P[Stripe · Paymob]
  P -->|signed webhook| EF -->|confirm_payment| DB
  DB -->|trigger + pg_net| EF -->|FCM HTTP v1| F[Firebase Cloud Messaging] --> C & D
```

### Order lifecycle

```mermaid
stateDiagram-v2
  [*] --> pending_payment: online payment
  [*] --> placed: cash
  pending_payment --> placed: webhook confirms payment
  placed --> accepted: restaurant
  placed --> cancelled: restaurant / customer
  accepted --> preparing: restaurant
  preparing --> ready: restaurant
  ready --> picked_up: assigned driver
  picked_up --> delivered: assigned driver
  delivered --> [*]
```

### Design decisions worth noting

- **The database is the source of truth.** Clients never insert or update orders directly. `place_order`, `update_order_status` and `accept_delivery` are Postgres functions that compute prices from the menu, validate every transition against the caller's role, and claim deliveries atomically (two drivers can't take the same order).
- **Row Level Security everywhere.** Customers see only their orders, drivers only available or assigned orders, restaurants only their own (and never unpaid ones). Driver locations are visible only to the parties of the active order. Column privileges stop users from changing their role or a restaurant's rating.
- **Payments are confirmed only by verified webhooks.** The app starts a payment; the amount comes from the database; the order becomes `paid` only when Stripe's signature or Paymob's HMAC-SHA512 checks out and the paid amount matches. `confirm_payment` is idempotent, so retried webhooks are harmless.
- **Realtime as a signal, joins on fetch.** Realtime events trigger a re-fetch of the full order (items, restaurant, contacts), still under RLS.
- **No paid map APIs.** OpenStreetMap tiles via `flutter_map`, haversine-based ETA.
- **Firebase is optional.** Without `google-services.json` the apps run normally, just without push.

## 🗂️ Repository layout

```
.
├── apps/
│   ├── customer_app/          # Flutter (Android, iOS)
│   ├── driver_app/            # Flutter (Android, iOS)
│   └── restaurant_dashboard/  # Flutter Web
├── packages/
│   └── shared/                # models, Supabase repositories, theme, map & auth widgets
├── supabase/
│   ├── migrations/            # schema, business logic (RPC), RLS + realtime, push trigger
│   ├── functions/             # Edge Functions (Deno/TypeScript) + tests
│   ├── tests/                 # end-to-end SQL tests (32 checks), run in CI
│   ├── seed.sql               # 15 Madrid places, 10 items each (EUR)
│   └── seed_egypt.sql         # alternative: 15 Cairo places (EGP)
├── scripts/seed_users.mjs     # creates the 3 demo accounts
├── env.example.json           # app config (copy to env.json)
└── .github/workflows/ci.yml   # analyze, test, build web, DB tests, Deno checks
```

**Stack:** Flutter · Riverpod 3 · go_router · flutter_map · Supabase (Postgres, Auth, Realtime, Edge Functions) · Stripe · Paymob · Firebase Cloud Messaging.

---

## 🚀 Getting started

### 1. Prerequisites

- Flutter (stable, Dart ≥ 3.8) — `flutter doctor`
- Node.js 18+ (for the Supabase CLI via `npx` and the seed script)
- A free [Supabase](https://supabase.com) project

### 2. Database

```bash
npx supabase login
npx supabase link --project-ref <your-project-ref>
npx supabase db push            # applies supabase/migrations
```

Then open **SQL Editor** in the Supabase dashboard and run [`supabase/seed.sql`](supabase/seed.sql) (15 places in Madrid with menus, prices in euros).

> For quick testing, turn off **Authentication → Sign In / Providers → Email → Confirm email**, so new sign-ups can log in right away.

### 3. Demo accounts

```bash
cd scripts && npm install
SUPABASE_URL=https://<ref>.supabase.co SUPABASE_SERVICE_ROLE_KEY=<service-role-key> npm run seed
```

| Role | Email | Password |
|---|---|---|
| Customer | `customer@demo.app` | `Demo@12345` |
| Driver | `driver@demo.app` | `Demo@12345` |
| Restaurant (manages all branches) | `restaurant@demo.app` | `Demo@12345` |

Every login screen also has a **"Try the demo account"** button that fills these in.

> The service-role key is secret: use it on your machine only, never inside an app.

### 4. Configure and run the apps

```bash
cp env.example.json env.json      # fill SUPABASE_URL and SUPABASE_ANON_KEY
flutter pub get                   # one command for the whole workspace

cd apps/customer_app         && flutter run --dart-define-from-file=../../env.json
cd apps/driver_app           && flutter run --dart-define-from-file=../../env.json
cd apps/restaurant_dashboard && flutter run -d chrome --dart-define-from-file=../../env.json
```

VS Code users: the three launch configurations are ready in `.vscode/launch.json`.

### 5. Try the full flow in 2 minutes

1. **Customer:** open any place, for example "KFC - Sol", add items, pay cash, place the order.
2. **Restaurant:** a "New order" alert appears → *View* opens that branch → *Accept* → *Start preparing*.
3. **Driver:** the order shows under "Available orders" → *Accept delivery*.
4. **Restaurant:** *Order ready*. **Driver:** *I picked up the order*.
5. On the driver's delivery screen tap **▶ (route simulator)** — the customer's map shows the driver moving live, with an ETA.
6. **Driver:** *Delivered to the customer* ✅

---

## 💳 Online payments (optional)

Payments run through Edge Functions, so secret keys never ship inside the apps.

```bash
cp supabase/functions/.env.example supabase/functions/.env   # fill in your test keys
npx supabase secrets set --env-file supabase/functions/.env

npx supabase functions deploy create-payment
npx supabase functions deploy stripe-webhook --no-verify-jwt
npx supabase functions deploy paymob-webhook --no-verify-jwt
```

**Stripe**
1. Put your `pk_test_…` in `env.json` as `STRIPE_PUBLISHABLE_KEY` (the Stripe option appears only when this is set).
2. Dashboard → Developers → Webhooks → add endpoint
   `https://<ref>.supabase.co/functions/v1/stripe-webhook` with events `payment_intent.succeeded` and `payment_intent.payment_failed`; copy its signing secret into `STRIPE_WEBHOOK_SECRET`.
3. Test card: `4242 4242 4242 4242`, any future date, any CVC.

> Stripe supports a limited set of currencies per account country — set `CURRENCY` (app and functions) to one your Stripe account accepts.

**Paymob** (Egypt by default; set `PAYMOB_BASE_URL` for KSA / UAE / Oman)
1. Dashboard → Settings → API Keys: Secret key, Public key, HMAC secret. Settings → Payment Integrations: the **Test** Integration IDs for cards / wallets → `PAYMOB_INTEGRATION_IDS`.
2. Nothing to configure for the callback: each intention sends `notification_url = …/functions/v1/paymob-webhook`, which verifies the HMAC (SHA-512 over the 20 documented fields) before touching the order.
3. Sandbox test card: `5123 4567 8901 2346`, name `Test Account`, expiry `01/39`, CVV `123`. Test wallet: `01010101010`, MPIN and OTP `123456`.

The customer comes back to the tracking screen, which flips from *Awaiting payment* to *New order* by itself as soon as the webhook lands.

## 🔔 Push notifications (optional)

1. Create a Firebase project and add two Android apps: `com.deliveryapp.customer_app` and `com.deliveryapp.driver_app` (and the iOS apps if needed).
2. Put each `google-services.json` in `apps/<app>/android/app/` (iOS: `GoogleService-Info.plist` in `ios/Runner/` and upload an APNs key in Firebase). These files are git-ignored. The Gradle plugin activates automatically when the file exists.
3. Firebase → Project settings → Service accounts → *Generate new private key*. Put the JSON (one line) in `FIREBASE_SERVICE_ACCOUNT`, choose a random `PUSH_WEBHOOK_SECRET`, then:
   ```bash
   npx supabase secrets set --env-file supabase/functions/.env
   npx supabase functions deploy send-push --no-verify-jwt
   ```
4. In the SQL editor, tell the database how to reach the function:
   ```sql
   select vault.create_secret('https://<ref>.supabase.co', 'project_url');
   select vault.create_secret('<same PUSH_WEBHOOK_SECRET>', 'push_webhook_secret');
   ```

Who gets notified: the restaurant on new (paid) orders, drivers when a delivery becomes available, the assigned driver when food is ready, and the customer at every step.

---

## 🧪 Tests & CI

```bash
(cd packages/shared && flutter test)          # models, enums, ETA
(cd apps/customer_app && flutter test)        # cart rules
PGHOST=localhost PGUSER=postgres ./supabase/tests/run_db_tests.sh   # needs a local Postgres
deno test supabase/functions/tests/           # Paymob HMAC vs. Paymob's documented example
```

The SQL suite runs the whole lifecycle under real RLS: price tampering, illegal transitions, double-claiming by two drivers, location privacy, unpaid orders hidden from the restaurant, idempotent payment confirmation, and more. GitHub Actions runs everything on every push.

## 🔒 Security checklist

- Only the Supabase **anon** key and the Stripe **publishable** key are in the apps; everything else lives in Edge Function secrets.
- All writes to orders go through validated RPC functions; RLS on every table.
- Webhooks verify signatures (Stripe HMAC-SHA256 with timestamp tolerance, Paymob HMAC-SHA512) with constant-time comparison, and check the paid amount.
- `env.json`, `.env`, Firebase config files and keystores are git-ignored.

## 🗺️ Possible next steps

Ratings and reviews · promo codes · multiple delivery zones and dynamic fees · driver auto-assignment by distance · admin panel · image uploads to Supabase Storage · in-app chat between customer and driver.

## 📄 License

© 2026 aydarouska. All rights reserved. The code is public so it can be reviewed; copying, redistributing or publishing it, in whole or in part, needs written permission. See [LICENSE](LICENSE).

---

<a id="arabic"></a>

<div dir="rtl">

## بالعربي

### المشروع ده بتاع إيه؟

منصة توصيل طلبات زي طلبات، فيها 3 تطبيقات بيكلموا بعض لحظيًا:

- 📱 **العميل:** يتصفح المطاعم، ويطلب، ويشوف المندوب وهو بيتحرك على الخريطة.
- 🛵 **المندوب:** يستلم التوصيلة، ويبعت موقعه، ويتابع أرباحه.
- 🖥️ **المطعم (ويب):** يقبل الطلبات، ويحضّرها، ويدير المنيو.

الواجهة بالإنجليزي (الافتراضي) والعربي، والتغيير من شاشة الدخول أو من صفحة الحساب، والاختيار بيتحفظ على الجهاز.

**بيشتغل على إيه؟** تطبيق العميل والمندوب كود واحد بـ Flutter لأندرويد وآيفون (iOS)، ولوحة المطعم ويب. النسخة الجاهزة للتحميل APK لأندرويد، ونسخة الآيفون بتتبني تلقائيًا على GitHub من غير توقيع. عشان تتسطب على آيفون محتاجة حساب Apple للتوقيع.

### 🚀 روابط التجربة

- **صفحة التجربة:** [aydarouska.github.io/delivery-app](https://aydarouska.github.io/delivery-app/)
- **لوحة المطعم (ويب):** [افتح اللوحة](https://aydarouska.github.io/delivery-app/dashboard/)
- **تطبيق العميل (أندرويد):** [حمّل الـ APK](https://aydarouska.github.io/delivery-app/download/customer-app.apk)
- **تطبيق المندوب (أندرويد):** [حمّل الـ APK](https://aydarouska.github.io/delivery-app/download/driver-app.apk)

| الدور | الإيميل | الباسورد |
|---|---|---|
| العميل | `customer@demo.app` | `Demo@12345` |
| المندوب | `driver@demo.app` | `Demo@12345` |
| المطعم (بيدير كل الفروع) | `restaurant@demo.app` | `Demo@12345` |

وفي كل شاشة دخول زرار بيدخّلك بالحساب التجريبي على طول.

### جرّب أوردر كامل في دقيقتين

ممكن تسطّب تطبيق العميل والمندوب على نفس التليفون، وتفتح لوحة المطعم من الكمبيوتر.

1. **العميل:** افتح أي مكان، مثلًا "KFC - Sol"، وضيف أصناف، واختار الدفع كاش، وابعت الأوردر.
2. **المطعم:** هيظهر تنبيه بأوردر جديد. دوس *View* عشان يفتح الفرع، وبعدها *Accept*، وبعدها *Start preparing*.
3. **المندوب:** الأوردر هيظهر في "Available orders". دوس *Accept delivery*.
4. **المطعم:** دوس *Order ready*. **المندوب:** دوس *I picked up the order*.
5. في شاشة التوصيل عند المندوب دوس **▶** (محاكي الطريق)، والعميل هيشوف المندوب بيتحرك على الخريطة ومعاه وقت الوصول المتوقع.
6. **المندوب:** دوس *Delivered to the customer* ✅

### ✨ المميزات

- **العميل:** بحث في المطاعم، منيو، سلة، عنوان من الخريطة، متابعة لحظية، إلغاء الأوردر، والاتصال بالمندوب.
- **المندوب:** التوصيلات المتاحة، خطوات التوصيل، فتح الطريق في Google Maps، الاتصال بالعميل، والأرباح.
- **المطعم:** لوحة أوردرات لحظية، تنبيه بالأوردر الجديد، تتبع المندوب، تعديل المنيو، فتح وقفل المطعم، وإحصائيات اليوم.
- **الدفع:** كاش، وكمان Stripe وPaymob لما تضيف مفاتيحك.

### الكود شغال إزاي؟

العميل يطلب ← المطعم يقبل ويحضّر ← المندوب يستلم ← الأكل يوصل.

- التطبيقات التلاتة في `apps/`، والكود المشترك بينهم في `packages/shared`، وقاعدة البيانات والـ Edge Functions في `supabase/`.
- الأسعار والحالات بتتحسب وتتراجع في قاعدة البيانات، مش في التطبيق.
- مندوبين مايقدروش ياخدوا نفس الأوردر.
- كل واحد بيشوف اللي يخصه بس (Row Level Security).
- الأوردر الأونلاين مابيتعلّمش إنه اتدفع غير بعد ما نتأكد من إشعار Stripe أو Paymob.

### إزاي تشغّل الكود عندك؟

محتاج Flutter وNode.js 18 أو أحدث ومشروع مجاني على Supabase.

**1. قاعدة البيانات:** نفّذ الأوامر دي، وبعدها شغّل ملف [`supabase/seed.sql`](supabase/seed.sql) من الـ SQL Editor (15 مكان في مدريد بالمنيو).

</div>

```bash
npx supabase login
npx supabase link --project-ref <your-project-ref>
npx supabase db push
```

<div dir="rtl">

**2. الحسابات التجريبية:** مفتاح الـ service role سري، استخدمه على جهازك بس.

</div>

```bash
cd scripts && npm install
SUPABASE_URL=https://<ref>.supabase.co SUPABASE_SERVICE_ROLE_KEY=<service-role-key> npm run seed
```

<div dir="rtl">

**3. التطبيقات:** حط رابط Supabase والمفتاح في `env.json`، وشغّل كل تطبيق من فولدر المشروع الرئيسي.

</div>

```bash
cp env.example.json env.json
flutter pub get
(cd apps/customer_app         && flutter run --dart-define-from-file=../../env.json)
(cd apps/driver_app           && flutter run --dart-define-from-file=../../env.json)
(cd apps/restaurant_dashboard && flutter run -d chrome --dart-define-from-file=../../env.json)
```

<div dir="rtl">

الدفع أونلاين والإشعارات اختياريين ومحتاجين مفاتيحك، وخطواتهم في [Online payments](#-online-payments-optional) و[Push notifications](#-push-notifications-optional).

### 📄 الترخيص

كل الحقوق محفوظة. الكود متاح للمشاهدة والتقييم بس، وأي نسخ أو نشر محتاج إذن مكتوب.

</div>
