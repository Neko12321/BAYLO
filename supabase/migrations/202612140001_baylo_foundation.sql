-- BAYLO private profile and report foundation. Apply once to a dedicated test project.
begin;
create table public.baylo_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default 'BAYLO kullanıcısı' check (char_length(display_name) between 1 and 32),
  created_at timestamptz not null default now()
);
alter table public.baylo_profiles enable row level security;
revoke all on public.baylo_profiles from anon, authenticated;
grant select on public.baylo_profiles to authenticated;
create policy "Read own BAYLO profile" on public.baylo_profiles for select to authenticated
using ((select auth.uid()) = id);
create function public.sync_baylo_profile() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.baylo_profiles(id, display_name)
  values (new.id, left(coalesce(nullif(btrim(new.raw_user_meta_data ->> 'display_name'), ''), 'BAYLO kullanıcısı'), 32))
  on conflict (id) do update set display_name = excluded.display_name;
  return new;
end;
$$;
revoke all on function public.sync_baylo_profile() from public, anon, authenticated;
create trigger sync_baylo_profile_after_auth_user
after insert or update of raw_user_meta_data on auth.users
for each row execute function public.sync_baylo_profile();
insert into public.baylo_profiles (id, display_name)
select id, left(coalesce(nullif(btrim(raw_user_meta_data ->> 'display_name'), ''), 'BAYLO kullanıcısı'), 32)
from auth.users on conflict (id) do nothing;

create table public.baylo_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references auth.users(id) on delete cascade,
  category text not null check(category in ('safety','harassment','spam','technical')),
  target text not null default '' check(char_length(target) <= 128),
  note text not null check(char_length(btrim(note)) between 10 and 1000),
  created_at timestamptz not null default now()
);
alter table public.baylo_reports enable row level security;
revoke all on public.baylo_reports from anon, authenticated;
grant insert(reporter_id, category, target, note) on public.baylo_reports to authenticated;
create policy "Submit own BAYLO report" on public.baylo_reports for insert to authenticated
with check ((select auth.uid()) = reporter_id);
-- No client SELECT/UPDATE/DELETE: review requires authorized backend staff.
commit;
