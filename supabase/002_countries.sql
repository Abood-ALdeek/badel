-- Badel: one feed per country.
-- Run once in Supabase -> SQL Editor (after setup.sql). Safe to run again.

-- Every item and person belongs to a country (ISO code like JO, US, DE).
alter table public.items add column if not exists country text not null default 'JO'
  check (char_length(country) = 2);
alter table public.profiles add column if not exists country text not null default ''
  check (char_length(country) <= 2);
create index if not exists items_country_feed on public.items (country, status, created_at desc);

-- New accounts keep the country chosen in the app.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, name, city, country)
  values (
    new.id,
    left(coalesce(new.raw_user_meta_data ->> 'name', ''), 60),
    left(coalesce(new.raw_user_meta_data ->> 'city', ''), 40),
    upper(left(coalesce(new.raw_user_meta_data ->> 'country', ''), 2))
  )
  on conflict (id) do nothing;
  return new;
end $$;

-- Old Jordan city names -> world city numbers (GeoNames ids).
create or replace function pg_temp.new_city(old text) returns text language sql as $$
  select case old
    when 'amman' then '250441' when 'zarqa' then '250090' when 'irbid' then '248946'
    when 'salt' then '250258' when 'madaba' then '248370' when 'aqaba' then '250774'
    when 'jerash' then '248875' when 'ajloun' then '250799' when 'mafraq' then '250582'
    when 'karak' then '250624' when 'tafilah' then '250198' when 'maan' then '248382'
    else old end
$$;
update public.items set city = pg_temp.new_city(city), country = 'JO'
  where city in ('amman','zarqa','irbid','salt','madaba','aqaba','jerash','ajloun','mafraq','karak','tafilah','maan');
update public.profiles set city = pg_temp.new_city(city), country = 'JO'
  where city in ('amman','zarqa','irbid','salt','madaba','aqaba','jerash','ajloun','mafraq','karak','tafilah','maan');
