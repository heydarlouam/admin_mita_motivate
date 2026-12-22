-- Applied to the Mita Supabase project.
-- Keep this schema change in the main app's Supabase migration history as well.

alter table public.subcategories add column if not exists icon_key text;
alter table public.content_items add column if not exists icon_key text;
