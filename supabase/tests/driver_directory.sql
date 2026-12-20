-- Synthetic data only; everything is rolled back.
begin;
insert into public.transit_driver_directory (driver_id, phone) values ('driver-1', '+972590000001');
set local role anon;
do $$ begin
  if (select count(*) from public.transit_driver_directory) <> 1 then raise exception 'Visitors cannot read the directory'; end if;
  begin
    insert into public.transit_driver_directory (driver_id, phone) values ('driver-2', '+972590000002');
    raise exception 'Visitor insert accepted';
  exception when insufficient_privilege then null; end;
  begin
    update public.transit_driver_directory set phone = '+972590000009';
    raise exception 'Visitor update accepted';
  exception when insufficient_privilege then null; end;
  begin
    delete from public.transit_driver_directory;
    raise exception 'Visitor delete accepted';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ begin
  begin
    insert into public.transit_driver_directory (driver_id, phone) values ('driver-9', '+972590000009');
    raise exception 'Unknown driver accepted';
  exception when check_violation then null; end;
  begin
    insert into public.transit_driver_directory (driver_id, phone) values ('driver-2', 'abc');
    raise exception 'Bad phone accepted';
  exception when check_violation then null; end;
end $$;
select 'PASS: directory is read-only for visitors and validated' as result;
rollback;
