-- One profile per user: the birth details entered during onboarding.
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 100),
  birth_date date not null,
  -- null when the user doesn't know their birth time
  birth_time time,
  birth_place_name text not null check (char_length(birth_place_name) between 1 and 200),
  birth_latitude double precision not null check (birth_latitude between -90 and 90),
  birth_longitude double precision not null check (birth_longitude between -180 and 180),
  -- IANA time zone, e.g. America/New_York
  birth_time_zone text not null check (char_length(birth_time_zone) between 1 and 64),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.profiles is 'Birth details for each user, entered during onboarding.';

-- Users can only see and change their own profile. Profiles are deleted with the account
-- (on delete cascade), so there is no delete policy.
alter table public.profiles enable row level security;

create policy "Users can read their own profile"
  on public.profiles for select
  to authenticated
  using ((select auth.uid()) = id);

create policy "Users can create their own profile"
  on public.profiles for insert
  to authenticated
  with check ((select auth.uid()) = id);

create policy "Users can update their own profile"
  on public.profiles for update
  to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

create function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();
