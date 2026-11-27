-- Table and Enum Definitions
CREATE type user_role AS ENUM ('support', 'admin', 'tenant');
CREATE type request_type AS ENUM ('registration', 'support', 'feature');
CREATE type request_status AS ENUM ('pending', 'approved', 'rejected', 'resolved');


create table public.buildings (
  id uuid not null default gen_random_uuid (),
  name text not null,
  address text not null,
  created_at timestamp with time zone not null default now(),
  constraint buildings_pkey primary key (id),
  constraint buildings_address_key unique (address),
  constraint buildings_name_key unique (name)
);

create table public.units (
  id uuid not null default gen_random_uuid (),
  building_id uuid not null,
  apartment_number text not null,
  created_at timestamp with time zone not null default now(),
  constraint units_pkey primary key (id),
  constraint unique_apt_per_building unique (building_id, apartment_number),
  constraint units_building_id_fkey foreign KEY (building_id) references buildings (id) on update CASCADE on delete RESTRICT
);

create table public.users (
  id uuid not null default auth.uid (),
  email text not null,
  first_name text null,
  last_name text not null,
  display_name text null,
  building_id uuid null,
  apartment_id uuid null,
  role public.user_role not null default 'tenant'::user_role,
  created_at timestamp with time zone not null default now(),
  is_active boolean not null default true,
  terms_accepted_at timestamp with time zone null,
  terms_version text null,
  deactivated_at timestamp with time zone null,
  constraint users_pkey primary key (id),
  constraint users_display_name_key unique (display_name),
  constraint users_email_key unique (email),
  constraint users_building_id_fkey foreign KEY (building_id) references buildings (id) on update CASCADE on delete RESTRICT,
  constraint users_id_fkey foreign KEY (id) references auth.users (id) on update CASCADE on delete CASCADE,
  constraint users_apartment_id_fkey foreign KEY (apartment_id) references units (id) on update CASCADE on delete RESTRICT,
  constraint tenant_requires_building_and_apt check (
    (
      (role <> 'tenant'::user_role)
      or (
        (building_id is not null)
        and (apartment_id is not null)
      )
    )
  ),
  constraint terms_fields_set_together check (
    (
      (
        (terms_accepted_at is not null)
        and (terms_version is not null)
      )
      or (
        (terms_accepted_at is null)
        and (terms_version is null)
      )
    )
  )
);

create table public.requests (
  id uuid not null default gen_random_uuid (),
  type public.request_type not null,
  submitted_by uuid null default auth.uid (),
  status public.request_status not null default 'pending'::request_status,
  first_name text null,
  last_name text not null,
  email text not null,
  building_id uuid null,
  apartment_id uuid null,
  notes text null,
  created_at timestamp with time zone not null default now(),
  resolved_at timestamp with time zone null,
  updated_by uuid null,
  terms_version text null,
  constraint requests_pkey primary key (id),
  constraint requests_updated_by_fkey foreign KEY (updated_by) references users (id) on update CASCADE on delete RESTRICT,
  constraint requests_apartment_id_fkey foreign KEY (apartment_id) references units (id) on update CASCADE on delete RESTRICT,
  constraint requests_building_id_fkey foreign KEY (building_id) references buildings (id) on update CASCADE on delete RESTRICT,
  constraint requests_submitted_by_fkey foreign KEY (submitted_by) references users (id) on update CASCADE on delete set null,
  constraint registration_requires_terms_version check (
    (
      (type <> 'registration'::request_type)
      or (terms_version is not null)
    )
  ),
  constraint registration_requires_building_and_apt check (
    (
      (type <> 'registration'::request_type)
      or (
        (building_id is not null)
        and (apartment_id is not null)
      )
    )
  ),
  constraint non_registration_requests_need_submitted_by check (
    (
      (type = 'registration'::request_type)
      or (submitted_by is not null)
    )
  )
);

alter table public.buildings enable row level security;
alter table public.units enable row level security;
alter table public.users enable row level security;
alter table public.requests enable row level security;