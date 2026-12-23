# Mita Admin Console

Flutter Web administration console for the Mita Motivate application.

## Features
- Supabase email/password sign-in with a database-backed administrator role gate.
- Responsive Persian RTL dashboard.
- Overview metrics for users, categories, content, products, orders and active subscriptions.
- Aggregate engagement analytics for notification actions, content opens, read acknowledgements, audio completion, reminders and top-performing content; supports 7/30/90-day ranges.
- Category and subcategory management.
- Content management for quotes, mantras, audio and meditation entries.
- Upload audio files to the private `private-audio` Storage bucket and register metadata in `audio_assets`.
- Product and bundle management, including content-to-product assignments.
- Read-only user, order, subscription and Myket transaction views.

## Configuration
This app uses the same Supabase project as `mita_motivate`. Override the public project settings for another environment with:

```bash
flutter run -d chrome --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

Never put a Supabase service-role or secret key in this application.

## Required database setup
The app expects the existing `private.user_roles` table and `private.is_admin()` function. It also expects admin-only SELECT policies plus the public `admin_is_current_user()` and `admin_list_users()` RPCs.

1. In the **mita_motivate** repository, create a migration using `supabase migration new admin_dashboard_access`.
2. Copy [docs/admin-access-migration.sql](docs/admin-access-migration.sql) into the generated migration file.
3. Apply and verify the migration using the normal Supabase migration workflow for the app project.
4. Separately promote the intended administrator in the Supabase SQL Editor. Use the commented role-assignment statement at the bottom of the SQL file after replacing its placeholder with the approved administrator email. Do not grant the role to an unverified account.

The migration adds admin-only read policies while preserving existing end-user RLS policies. Content and product mutations use existing admin-only policies. Purchase, order, transaction, subscription and entitlement records remain read-only in this client; purchase verification must stay server-managed.

## Run
```bash
flutter pub get
flutter run -d chrome
```

The app refuses access if the admin RPC is unavailable or the signed-in user is not an administrator. This UI gate complements database RLS; it does not replace it.

## Engagement analytics

The **تعاملات محتوا** page calls `public.admin_engagement_summary(p_days)` (7, 30 or 90). The RPC is `SECURITY INVOKER` and reads the private daily rollup table under RLS. It returns aggregate event counts, active-user counts, daily trends and top content only; it does not expose individual user event histories. The rollup trigger and RPC are installed by `20261223104206_add_admin_engagement_rollups`, `20261223104917_fix_admin_engagement_rollup_upsert`, `20261223105133_exclude_dismissals_from_top_engagement_items` and `20261223105439_preserve_content_engagement_history` in the main `mita_motivate` repository. Do not add an admin SELECT policy to `public.user_item_events`.
