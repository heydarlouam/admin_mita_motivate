-- Reference migration for the current Mita Admin Console schema.
-- Run as a migration only when the equivalent admin access objects are not
-- already installed. This script does not grant anyone the admin role.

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

-- Admin-only SELECT access to tables that still exist in the current schema.
-- Existing end-user policies remain in place.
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
    'orders',
    'purchases'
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
  public.orders,
  public.purchases
to authenticated;

-- Keep the existing RPC result shape for compatibility. The removed profile
-- fields are returned as NULL and are not displayed by the current admin UI.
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
    null::text as timezone,
    null::smallint as daily_goal,
    null::integer as xp_total,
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

-- After the migration, promote the intended administrator separately:
-- update private.user_roles
-- set role = 'admin'
-- where user_id = (select id from auth.users where lower(email) = lower('ADMIN_EMAIL_HERE'));
