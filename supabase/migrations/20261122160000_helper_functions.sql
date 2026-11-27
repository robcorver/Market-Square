-- Helper functions used by RLS Policies to avoid recursion on public.users table

create or replace function public.is_support()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.users 
    where (
      auth.uid() = id
      AND role = 'support'
      AND is_active = true
    )
  );
$$;

create or replace function public.is_admin_or_support()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.users 
    where (
      auth.uid() = id
      AND role in ('support', 'admin')
      AND is_active = true
    )
  );
$$;

revoke execute on function public.is_support() from public;
revoke execute on function public.is_support() from anon;
revoke execute on function public.is_admin_or_support() from public;
revoke execute on function public.is_admin_or_support() from anon;

grant execute on function public.is_support() to authenticated;
grant execute on function public.is_admin_or_support() to authenticated;