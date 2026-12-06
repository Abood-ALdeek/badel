-- Badel: cities are now each country's main regions (governorates, states…).
-- Moves Jordan values saved by older versions to their governorate.
-- Run once in Supabase -> SQL Editor (after 002_countries.sql). Safe to run again.

create or replace function pg_temp.region(old text) returns text language sql as $$
  select case old
    -- town names (first version)
    when 'amman' then '250439' when 'zarqa' then '250092' when 'irbid' then '248944'
    when 'salt' then '250751' when 'madaba' then '443123' when 'aqaba' then '443122'
    when 'jerash' then '443121' when 'ajloun' then '443120' when 'mafraq' then '250583'
    when 'karak' then '250625' when 'tafilah' then '250199' when 'maan' then '248380'
    -- town numbers (world cities version)
    when '250441' then '250439' when '250090' then '250092' when '248946' then '248944'
    when '250258' then '250751' when '248370' then '443123' when '250774' then '443122'
    when '248875' then '443121' when '250799' then '443120' when '250582' then '250583'
    when '250624' then '250625' when '250198' then '250199' when '248382' then '248380'
    else old end
$$;

update public.items set city = pg_temp.region(city) where city <> pg_temp.region(city);
update public.profiles set city = pg_temp.region(city) where city <> pg_temp.region(city);
