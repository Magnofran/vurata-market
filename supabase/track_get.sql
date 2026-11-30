-- Vurata Market: customer order tracking.
-- Run once in the Supabase SQL editor of the VURATA MARKET project. Safe to run again.
--
-- It adds one read-only lookup. Someone holding an order's private link can read ONLY:
-- order number, first name, status, delivery day and time window, and the tracker timestamps.
-- No phone, address, items, prices or notes. The customers table itself stays staff-only.

create or replace function public.track_get(p_token text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'no',     c.data->'no',
    'name',   split_part(btrim(coalesce(c.data->>'name', '')), ' ', 1),
    'status', c.data->>'status',
    'need',   c.data->>'need',
    'slot',   c.data->>'slot',
    'ak',     c.data->'ak',
    'cf',     c.data->'cf',
    'dat',    c.data->'dat',
    'trk',    jsonb_build_object(
                'c',    c.data->'trk'->'c',
                'p',    c.data->'trk'->'p',
                'o',    c.data->'trk'->'o',
                'eta',  c.data->'trk'->'eta',
                'veh',  c.data->'trk'->'veh',
                'late', c.data->'trk'->'late')
  )
  from public.customers c
  where length(p_token) between 22 and 64
    and c.data->>'tk' = p_token
    and coalesce(c.data->>'rm', '0') = '0'
  order by (coalesce(c.data->>'status', '') = 'cancelled'), c.data->>'at' desc
  limit 1
$$;

revoke all on function public.track_get(text) from public;
grant execute on function public.track_get(text) to anon, authenticated;

create index if not exists customers_tk_idx on public.customers ((data->>'tk'));
