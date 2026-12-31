<p align="center">
  <img src="docs/screenshots/logo.png" alt="Badel logo" width="140">
</p>

<h1 align="center">Badel · بدّل</h1>

<p align="center">
  <b>The things you no longer use are exactly what someone else is looking for.</b><br>
  Badel is a bilingual (Arabic / English) Android app for <b>swapping</b>, not selling:
  post what you have, say what you'd take for it, and chat with people in your own country until you find a fair trade.
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white">
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.14-0175C2?logo=dart&logoColor=white">
  <img alt="Supabase" src="https://img.shields.io/badge/Supabase-self--hosted-3ECF8E?logo=supabase&logoColor=white">
  <img alt="PostgreSQL" src="https://img.shields.io/badge/PostgreSQL-RLS-4169E1?logo=postgresql&logoColor=white">
  <img alt="Docker" src="https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white">
  <img alt="Cloudflare" src="https://img.shields.io/badge/Cloudflare-Tunnel-F38020?logo=cloudflare&logoColor=white">
  <img alt="RTL" src="https://img.shields.io/badge/Arabic-RTL-5B3DF5">
</p>

<p align="center">
  <a href="https://www.linkedin.com/feed/update/urn:li:activity:7535390098322939904/">
    <img alt="Watch the project video on LinkedIn" src="https://img.shields.io/badge/Watch%20the%20video-LinkedIn-0A66C2?logo=linkedin&logoColor=white">
  </a>
  <a href="https://play.google.com/store/apps/details?id=com.badel.app">
    <img alt="Get it on Google Play" src="https://img.shields.io/badge/Google%20Play-Get%20the%20app-3DDC84?logo=googleplay&logoColor=white">
  </a>
</p>

<p align="center">
  <img src="docs/screenshots/cover.png" alt="Badel screens" width="900">
</p>

---

## Why a swap app?

Every home has a drawer of things that still work but no longer get used: last year's phone, finished novels,
a console nobody plays, a bike the kids outgrew. Selling them means haggling over prices, and many people simply
don't want to. Badel takes money out of the conversation. Each post answers two questions — *what is it?* and
*what would you swap it for?* — and the rest happens in a private chat.

It's built for the Arab world first (full right-to-left Arabic, Jordanian governorates out of the box) but works in
**246 countries**, and every country is its own marketplace, so people only see things they can actually reach.

## See it move

<p align="center">
  <img src="docs/screenshots/demo.gif" alt="Badel walkthrough" width="300">
</p>

## Screenshots

| Home | Post an item | Chat |
|---|---|---|
| <img src="docs/screenshots/shot-1.png" width="260"> | <img src="docs/screenshots/shot-2.png" width="260"> | <img src="docs/screenshots/shot-3.png" width="260"> |

| Your country's feed | Item page | Profile |
|---|---|---|
| <img src="docs/screenshots/shot-4.png" width="260"> | <img src="docs/screenshots/shot-5.png" width="260"> | <img src="docs/screenshots/shot-6.png" width="260"> |

## What it does

**Swapping**
- Post an item with up to 6 photos, title, description, condition, category, city and *what you want in return*
- 34 categories with their own colours and icons — phones to cars, books to musical instruments
- Home feed with search, category strip, filters (category, city, condition) and endless scrolling
- Item page with full, uncropped photos, thumbnails, pinch / double-tap zoom and swipe-down to close, plus similar items
- Save items you like; mark your own items as swapped

**People and places**
- Sign up with a **6-digit email code** (no links to click); password reset works the same way
- The app detects your country from the phone; each country has its own feed, and each feed lists that country's main regions (e.g. Jordan's 12 governorates)
- Real-time private chat with read receipts, quick replies and unread badges
- Profile with photo cropping (zoom and move to fit the circle), bio, stats and your items

**Safety**
- Report posts, **block people** (their items and chats disappear, messages stop both ways)
- Delete your account and everything with it, from the app or from a web page
- Privacy policy page in Arabic and English

**Polish**
- Arabic ⇄ English with full RTL, bundled Cairo font, Phosphor icon set
- Custom motion throughout: springy category tiles, a floating glass tab bar, page fades, a heart that bursts, confetti when you post, chat bubbles that pop in, a status bar that stays readable on every screen
- Only heavy photos are compressed on the phone before upload; normal ones go up untouched

## How it's built

```mermaid
flowchart LR
  A[Flutter app<br/>Android] -- HTTPS --> B[Cloudflare Tunnel]
  B --> C[nginx<br/>policy pages + proxy]
  C --> D[Supabase gateway]
  D --> E[(PostgreSQL<br/>Row Level Security)]
  D --> F[Auth<br/>6-digit codes]
  D --> G[Storage<br/>item photos]
  D --> H[Realtime<br/>live chat]
  F -- SMTP --> I[Brevo]
```

The whole backend runs **self-hosted** with Docker Compose on a home Linux server and is exposed through a
Cloudflare Tunnel. Every rule about who can read or change what lives in the database as Row Level Security
policies and triggers (`supabase/*.sql`), so the app only ever holds a public key.

| Layer | Tools |
|---|---|
| App | Flutter 3.50, Dart 3.14, `material_ui`, `supabase_flutter`, `phosphor_flutter`, `image_picker`, `flutter_image_compress` |
| Backend | Supabase (self-hosted): PostgreSQL, GoTrue auth, Storage, Realtime, PostgREST |
| Server | Docker Compose, nginx, Cloudflare Tunnel, Ubuntu |
| Email | Brevo SMTP with custom bilingual templates |
| Data | GeoNames + Unicode CLDR → 246 countries and 4,599 regions in Arabic and English |

**A few decisions worth mentioning**
- **Repository pattern** — one `Repository` interface with a Supabase implementation and an offline demo one, so every screen can be tried (and tested) without a server.
- **Screens rendered in tests** — `tool/screenshots_test.dart` and `tool/video_test.dart` draw the real app to PNG files; the screenshots and the demo video come from them, no emulator needed.
- **Country-first data** — items and profiles carry a country code, so feeds, filters and region pickers never mix countries.

## Project structure

```
lib/
  data/        repository interface, Supabase + demo implementations, geo data, photo compression
  models/      Profile, Item, Conversation, Message, filters
  screens/     home, item, post, chat, profile, auth, code verification, onboarding…
  widgets/     shared UI, motion helpers, icons, country & region pickers
  l10n/        all Arabic / English text
supabase/      database schema, policies, triggers and email templates
docs/          privacy policy, account deletion page, Arabic setup guide
tool/          screenshot / video / store-asset renderers and data builders
```

## Run it

```bash
flutter pub get
flutter run            # starts in demo mode with sample data on the phone
```

To connect a backend, create a Supabase project (cloud or self-hosted), run the SQL files in `supabase/` in order,
and put the URL and public key in `keys.json` (see `keys.example.json`). A step-by-step guide in Arabic is in
[`docs/SETUP_AR.md`](docs/SETUP_AR.md).

---

<p align="center">Designed and built by <b>Abood Aldeek</b></p>
