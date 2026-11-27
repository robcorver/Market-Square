-- Triggers for running functions on database

CREATE OR REPLACE FUNCTION public.protect_select_requests_columns()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $$
begin
  if (
    ((new.type <> old.type)
    or
    ((new.status <> old.status) and (NOT(old.status = 'pending' AND new.status='rejected')))
    or
    (new.submitted_by is distinct from old.submitted_by)
    or
    (new.resolved_at is distinct from old.resolved_at)
    or
    (new.created_at is distinct from old.created_at))
    and
    (Not public.is_admin_or_support())
    and
    (auth.uid() is not null)
) then
  raise exception 'Incorrect permissions';
end if;
  return new;
end;
$$;

CREATE OR REPLACE FUNCTION public.protect_select_users_columns()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $$
begin
  if (
    ((new.role <> old.role)
    or
    (new.is_active <> old.is_active)
    or
    (new.building_id is distinct from old.building_id)
    or
    (new.deactivated_at is distinct from old.deactivated_at))
    and
    (Not public.is_admin_or_support())
    and
    (auth.uid() is not null)
) then
  raise exception 'Incorrect permissions';
end if;
  return new;
end;
$$;

CREATE OR REPLACE FUNCTION public.request_updated_by()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $$
BEGIN
NEW.updated_by=auth.uid();
RETURN NEW;
END;
$$;

create or replace function public.capture_deactivation_timestamp()
returns trigger
LANGUAGE plpgsql
SET search_path TO ''
as $$
begin
if(
  (old.is_active = true) AND (new.is_active = false)
)
then
  new.deactivated_at := now();
end if;
if (
  (old.is_active = false) AND (new.is_active = true)
)
then
  new.deactivated_at := null;
return new;
end;
$$;


drop trigger if exists protect_requests_columns_trg on public.requests;
create trigger protect_requests_columns_trg
before update on public.requests
FOR EACH ROW EXECUTE FUNCTION public.protect_select_requests_columns();

drop trigger if exists protect_users_columns_trg on public.users;
create trigger protect_users_columns_trg
before update on public.users
FOR EACH ROW EXECUTE FUNCTION public.protect_select_users_columns();

drop trigger if exists update_requests on public.requests;
CREATE TRIGGER update_requests
BEFORE UPDATE ON public.requests
FOR EACH ROW EXECUTE FUNCTION public.request_updated_by();

drop trigger if exists capture_deactivation_time_trg on public.users;
create trigger capture_deactivation_time_trg
before update on public.users
FOR EACH ROW EXECUTE FUNCTION public.capture_deactivation_timestamp();