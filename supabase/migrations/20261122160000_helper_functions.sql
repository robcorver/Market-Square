-- Helper functions used by RLS Policies to avoid recursion on public.users table

CREATE OR REPLACE FUNCTION public.capture_admin_review_timestamp()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
  if old.validation_status is distinct from new.validation_status
  then
    if new.validation_status = 'pending' then
      raise exception 'A reviewed account cannot be set back to pending';
    end if;
    if (public.is_admin_or_support() or auth.uid() is null)
    then
      new.reviewed_at := now();
    end if;
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.create_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_first_name text := new.raw_user_meta_data ->> 'first_name';
  v_last_name text := new.raw_user_meta_data ->> 'last_name';
  v_building_id uuid := (new.raw_user_meta_data ->> 'building_id')::uuid;
  v_unit_id uuid := (new.raw_user_meta_data ->> 'unit_id')::uuid;
  v_terms_version text := new.raw_user_meta_data ->> 'terms_version';
  v_terms_accepted_at timestamptz := now();
  
begin
  if ((v_last_name is null OR v_last_name = '') or (v_terms_version is null OR v_terms_version = ''))
  then
    raise exception 'Missing Data';
  end if;

  if not exists (
    select 1 from public.units u
    where u.id = v_unit_id and u.building_id = v_building_id
  )
  then
    raise exception 'Invalid Building or Unit';
  end if;

  insert into public.users (id, first_name, last_name, building_id, unit_id, role, terms_version, terms_accepted_at, validation_status)
  values (new.id, v_first_name, v_last_name, v_building_id, v_unit_id, 'tenant', v_terms_version, v_terms_accepted_at, 'pending');
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.is_active_member()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (
    select 1 from public.users 
    where (
      auth.uid() = id
      AND validation_status = 'approved'
      AND is_active = true
    )
  );
$function$
;

CREATE OR REPLACE FUNCTION public.is_admin_or_support()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$select exists (
    select 1 from public.users 
    where (
      auth.uid() = id
      AND role in ('support', 'admin')
      AND is_active = true
      AND validation_status = 'approved'
    )
  );$function$
;

CREATE OR REPLACE FUNCTION public.is_support()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$select exists (
    select 1 from public.users 
    where (
      auth.uid() = id
      AND role = 'support'
      AND is_active = true
      AND validation_status = 'approved'
    )
  );$function$
;

CREATE OR REPLACE FUNCTION public.protect_select_requests_columns()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
  if (
    (to_jsonb(new) - array['subject','description'])
      is distinct from
    (to_jsonb(old) - array['subject','description'])
    and not public.is_admin_or_support()
    and auth.uid() is not null
  ) then
    raise exception 'Invalid permissions';
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.protect_users_columns()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
  if (
    (
      (to_jsonb(new) - array['first_name','last_name','display_name','unit_id',
                             'is_active','terms_version','validation_status'])
        is distinct from
      (to_jsonb(old) - array['first_name','last_name','display_name','unit_id',
                             'is_active','terms_version','validation_status'])
      or (new.is_active <> old.is_active and new.is_active = true)
      or (new.validation_status <> old.validation_status
          and not (old.validation_status = 'pending'
                   and new.validation_status = 'rejected'))
    )
    and not public.is_admin_or_support()
    and auth.uid() is not null
  ) then
    raise exception 'Invalid permissions';
  end if;

  if (new.role <> old.role) 
  AND (
    ((
      (new.role <> 'support' AND old.role <> 'support')
         AND NOT public.is_admin_or_support())
    OR
    (
      (new.role = 'support' OR old.role = 'support')
        AND NOT public.is_support()
    ))
    AND
      auth.uid() is not null
  )
  then
    RAISE EXCEPTION 'Invalid permissions';
  end if;

  if new.validation_status = 'rejected' then
    new.is_active := false;
  end if;

  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.request_updated_by()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
NEW.updated_by=auth.uid();
RETURN NEW;
END;
$function$
;

CREATE OR REPLACE FUNCTION public.rls_auto_enable()
 RETURNS event_trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog'
AS $function$
DECLARE
  cmd record;
BEGIN
  FOR cmd IN
    SELECT *
    FROM pg_event_trigger_ddl_commands()
    WHERE command_tag IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
      AND object_type IN ('table','partitioned table')
  LOOP
     IF cmd.schema_name IS NOT NULL AND cmd.schema_name IN ('public') AND cmd.schema_name NOT IN ('pg_catalog','information_schema') AND cmd.schema_name NOT LIKE 'pg_toast%' AND cmd.schema_name NOT LIKE 'pg_temp%' THEN
      BEGIN
        EXECUTE format('alter table if exists %s enable row level security', cmd.object_identity);
        RAISE LOG 'rls_auto_enable: enabled RLS on %', cmd.object_identity;
      EXCEPTION
        WHEN OTHERS THEN
          RAISE LOG 'rls_auto_enable: failed to enable RLS on %', cmd.object_identity;
      END;
     ELSE
        RAISE LOG 'rls_auto_enable: skip % (either system schema or not in enforced list: %.)', cmd.object_identity, cmd.schema_name;
     END IF;
  END LOOP;
END;
$function$
;

CREATE OR REPLACE FUNCTION public.set_deactivation_timestamp()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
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
end if;
return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.set_terms_accepted_at()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
if (
  new.terms_version is distinct from old.terms_version 
  AND new.terms_version is not null)
then
new.terms_accepted_at := now();
end if;
return new;
end;
$function$
;

revoke execute on function public.is_support() from public;
revoke execute on function public.is_support() from anon;
revoke execute on function public.is_admin_or_support() from public;
revoke execute on function public.is_admin_or_support() from anon;
revoke execute on function public.is_active_member() from public;
revoke execute on function public.is_active_member() from anon;

grant execute on function public.is_support() to authenticated;
grant execute on function public.is_admin_or_support() to authenticated;
grant execute on function public.is_active_member() to authenticated;