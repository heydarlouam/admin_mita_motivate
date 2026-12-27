# Mita Admin Console

Flutter Web administration console for the Mita Motivate application.

## Features
- Supabase email/password sign-in with a database-backed administrator role gate.
- Responsive Persian RTL dashboard.
- Overview metrics for users, categories, subcategories, content, orders and Myket purchases.
- Category and subcategory management.
- Subcategory access and Myket catalog settings: free/paid access, SKU, display price and currency.
- Content management for quotes, mantras, audio and meditation entries. Content access is inherited from its subcategory; `content_items` no longer stores an `access_level` column.
- Upload audio files to the private `private-audio` Storage bucket and register metadata in `audio_assets`.
- Read-only user, order and Myket purchase views. Purchase verification remains server-managed.

## Current Supabase schema

The admin console targets the current `mita_motivate_db` schema:

- `categories`, `subcategories`, `content_items`, `audio_assets`
- `profiles`, `orders`, `purchases`
- User-scoped engagement rollups remain private to each user under RLS.

The previous `products`, `product_items`, `subscriptions` and `transactions` tables are no longer queried by this app. Product/package access is configured on `subcategories`; purchase and transaction metadata is read from `purchases`.

## Configuration

This app uses the same Supabase project as `mita_motivate`. Override the public project settings for another environment with:

```bash
flutter run -d chrome --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

Never put a Supabase service-role or secret key in this application.

## Required database setup

The app expects the existing `private.user_roles` table and `private.is_admin()` function. It also expects the public `admin_is_current_user()` and `admin_list_users()` RPCs, plus admin-only SELECT policies for `profiles`, `categories`, `subcategories`, `content_items`, `audio_assets`, `orders` and `purchases`.

The current project already has these access controls. The reference SQL in [docs/admin-access-migration.sql](docs/admin-access-migration.sql) has been aligned with the current schema; review it as a migration reference and do not re-run it against a database where the equivalent policies and RPCs are already installed.

Promote the intended administrator separately in the Supabase SQL Editor, using the commented role-assignment statement at the bottom of the SQL file after replacing its placeholder with the approved administrator email. Do not grant the role to an unverified account.

Purchase and order records are read-only in this client. Purchase verification and entitlement granting must remain server-managed.

## Run

```bash
flutter pub get
flutter run -d chrome
```

The app refuses access if the admin RPC is unavailable or the signed-in user is not an administrator. This UI gate complements database RLS; it does not replace it.

## Engagement analytics

The cloud raw engagement-event stream has been retired. The current engagement rollup tables are user-scoped and protected by owner RLS, and `get_user_engagement_report(p_days, p_timezone)` returns the signed-in user's personal report. It is not an administrator-wide analytics endpoint.

For that reason, the admin analytics page does not call the personal report RPC or display misleading single-admin statistics. A cross-user dashboard requires a dedicated, admin-authorized aggregate RPC or view with an explicit data-minimization policy.
