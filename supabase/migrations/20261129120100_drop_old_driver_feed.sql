-- PERMANENTLY DELETES the old email-login driver feed and its driver-to-user assignments.
-- The app has used transit_driver_live since 4 November; nothing reads these tables.
-- Kept on purpose: stamp_transit_driver_feed() (transit_driver_live's trigger calls it)
-- and the pg_jsonschema extension (transit_driver_live's copied snapshot check uses it).
begin;
drop table if exists public.transit_driver_feed;
drop table if exists public.transit_driver_owners;
commit;
