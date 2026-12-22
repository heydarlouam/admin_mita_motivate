-- Run this as a new Supabase migration in the mita_motivate app repository.
-- It does not grant anyone the admin role. Role assignment is a separate owner action.

create or replace function public.admin_is_current_user()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.is_admin();
$$;

revoke all on function public.admin_is_current_user() from public, anon;
grant execute on function public.admin_is_current_user() to authenticated;

-- Admin-only SELECT access. Existing owner/public policies remain in place.
do $$
declare
  table_name text;
begin
  foreach table_name in array array[
    'profiles',
    'categories',
    'subcategories',
    'content_items',
    'audio_assets',
    'products',
    'product_items',
    'orders',
    'purchases',
    'transactions',
    'subscriptions',
    'user_entitlements',
    'daily_progress',
    'playback_history',
    'favorites',
    'user_content_views',
    'user_xp_awards'
  ]
  loop
    execute format('drop policy if exists %I on public.%I', table_name || '_admin_select', table_name);
    execute format(
      'create policy %I on public.%I for select to authenticated using ((select private.is_admin()))',
      table_name || '_admin_select',
      table_name
    );
  end loop;
end
$$;

grant select on
  public.profiles,
  public.categories,
  public.subcategories,
  public.content_items,
  public.audio_assets,
  public.products,
  public.product_items,
  public.orders,
  public.purchases,
  public.transactions,
  public.subscriptions,
  public.user_entitlements,
  public.daily_progress,
  public.playback_history,
  public.favorites,
  public.user_content_views,
  public.user_xp_awards
to authenticated;

-- user_content_views is a user activity table; no DELETE/TRUNCATE/etc is needed.
revoke all on table public.user_content_views from public, anon, authenticated;
grant select, insert, update on table public.user_content_views to authenticated;

-- After applying the migration, promote the intended administrator separately:
-- update private.user_roles
-- set role = 'admin'
-- where user_id = (select id from auth.users where lower(email) = lower('ADMIN_EMAIL_HERE'));

create or replace function public.admin_list_users()
returns table (
  user_id uuid,
  email text,
  display_name text,
  locale text,
  timezone text,
  daily_goal smallint,
  xp_total integer,
  created_at timestamptz,
  role text
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    u.id,
    u.email,
    p.display_name,
    p.locale,
    p.timezone,
    p.daily_goal,
    p.xp_total,
    u.created_at,
    coalesce(r.role, 'user')
  from auth.users u
  left join public.profiles p on p.id = u.id
  left join private.user_roles r on r.user_id = u.id
  where private.is_admin()
  order by u.created_at desc;
$$;

revoke all on function public.admin_list_users() from public, anon;
grant execute on function public.admin_list_users() to authenticated;
