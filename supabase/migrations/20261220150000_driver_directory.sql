-- Driver phone numbers live here instead of in the public repository / app bundle.
-- No numbers are inserted by this migration: load them from the private handover
-- file (see docs/RUNBOOK.md). Readable by the app like the live feed; never writable.
begin;

create table public.transit_driver_directory (
  driver_id text primary key check (driver_id ~ '^driver-[1-8]$'),
  phone text not null check (phone ~ '^\+?[0-9]{9,15}$')
);
alter table public.transit_driver_directory enable row level security;
revoke all on public.transit_driver_directory from anon, authenticated;
grant select on public.transit_driver_directory to anon, authenticated;
grant all on public.transit_driver_directory to service_role;
create policy "Visitors can read the driver phone directory"
  on public.transit_driver_directory for select to anon, authenticated using (true);

commit;
