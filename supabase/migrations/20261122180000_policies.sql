-- Policies for protecting database CRUD operations

begin;

drop policy if exists "support can delete buildings" on public.buildings;
create policy "support can delete buildings"
  on public.buildings
  for delete
  to authenticated
  using (( SELECT public.is_support() AS is_support));

drop policy if exists "admin and support can add building" on public.buildings;
create policy "admin and support can add building"
  on public.buildings
  for insert
  to authenticated
  with check (( SELECT public.is_admin_or_support() AS is_admin_or_support));

drop policy if exists "any user can view buildings" on public.buildings;
create policy "any user can view buildings"
  on public.buildings
  for select
  to anon, authenticated
  using (true);

drop policy if exists "admin and support can update buildings" on public.buildings;
create policy "admin and support can update buildings"
  on public.buildings
  for update
  to authenticated
  using (( SELECT public.is_admin_or_support() AS is_admin_or_support))
  with check (( SELECT public.is_admin_or_support() AS is_admin_or_support));

drop policy if exists "support can delete all requests" on public.requests;
create policy "support can delete all requests"
  on public.requests
  for delete
  to authenticated
  using (( SELECT public.is_support() AS is_support));

drop policy if exists "non-users can raise registration requests" on public.requests;
create policy "non-users can raise registration requests"
  on public.requests
  for insert
  to anon
  with check (((type = 'registration'::request_type) AND (status = 'pending'::request_status) AND (submitted_by IS NULL)));

drop policy if exists "users can raise support and feature requests" on public.requests;
create policy "users can raise support and feature requests"
  on public.requests
  for insert
  to authenticated
  with check (((type <> 'registration'::request_type) AND (status = 'pending'::request_status) AND (submitted_by = auth.uid())));

drop policy if exists "admin and support can view all requests" on public.requests;
create policy "admin and support can view all requests"
  on public.requests
  for select
  to authenticated
  using (( SELECT public.is_admin_or_support() AS is_admin_or_support));

drop policy if exists "users can view their own requests" on public.requests;
create policy "users can view their own requests"
  on public.requests
  for select
  to authenticated
  using ((auth.uid() = submitted_by));

drop policy if exists "admin can update registration requests" on public.requests;
create policy "admin can update registration requests"
  on public.requests
  for update
  to authenticated
  using (((type = 'registration'::request_type) AND ( SELECT public.is_admin_or_support() AS is_admin_or_support)))
  with check (((type = 'registration'::request_type) AND ( SELECT public.is_admin_or_support() AS is_admin_or_support)));

drop policy if exists "support can update all requests" on public.requests;
create policy "support can update all requests"
  on public.requests
  for update
  to authenticated
  using (( SELECT public.is_support() AS is_support))
  with check (( SELECT public.is_support() AS is_support));

drop policy if exists "users can update their own requests" on public.requests;
create policy "users can update their own requests"
  on public.requests
  for update
  to authenticated
  using ((auth.uid() = submitted_by))
  with check ((auth.uid() = submitted_by));

drop policy if exists "support can delete units" on public.units;
create policy "support can delete units"
  on public.units
  for delete
  to authenticated
  using (( SELECT public.is_support() AS is_support));

drop policy if exists "admin and support can add unit" on public.units;
create policy "admin and support can add unit"
  on public.units
  for insert
  to authenticated
  with check (( SELECT public.is_admin_or_support() AS is_admin_or_support));

drop policy if exists "any user can view units" on public.units;
create policy "any user can view units"
  on public.units
  for select
  to anon, authenticated
  using (true);

drop policy if exists "admin and support can update units" on public.units;
create policy "admin and support can update units"
  on public.units
  for update
  to authenticated
  using (( SELECT public.is_admin_or_support() AS is_admin_or_support))
  with check (( SELECT public.is_admin_or_support() AS is_admin_or_support));

drop policy if exists "support can delete all, and admin can delete non-support users" on public.users;
create policy "support can delete all, and admin can delete non-support users"
  on public.users
  for delete
  to authenticated
  using ((( SELECT public.is_support() AS is_support) OR (( SELECT public.is_admin_or_support() AS is_admin_or_support) AND (role <> 'support'::user_role))));

drop policy if exists "support can create all, and admin can create non-support users" on public.users;
create policy "support can create all, and admin can create non-support users"
  on public.users
  for insert
  to authenticated
  with check ((( SELECT public.is_support() AS is_support) OR (( SELECT public.is_admin_or_support() AS is_admin_or_support) AND (role <> 'support'::user_role))));

drop policy if exists "admin and support can view all profiles" on public.users;
create policy "admin and support can view all profiles"
  on public.users
  for select
  to authenticated
  using (( SELECT public.is_admin_or_support() AS is_admin_or_support));

drop policy if exists "users can view own profile" on public.users;
create policy "users can view own profile"
  on public.users
  for select
  to authenticated
  using ((auth.uid() = id));

drop policy if exists "admin and support can update any profile" on public.users;
create policy "admin and support can update any profile"
  on public.users
  for update
  to authenticated
  using ((( SELECT public.is_support() AS is_support) OR (( SELECT public.is_admin_or_support() AS is_admin_or_support) AND (role <> 'support'::user_role))))
  with check ((( SELECT public.is_support() AS is_support) OR (( SELECT public.is_admin_or_support() AS is_admin_or_support) AND (role <> 'support'::user_role))));

drop policy if exists "users can update own profile" on public.users;
create policy "users can update own profile"
  on public.users
  for update
  to authenticated
  using ((auth.uid() = id))
  with check ((auth.uid() = id));

  commit;