-- Stops strangers locking out real drivers or the administrator, stops passkey-challenge
-- spam from blocking device unlock, and makes "remove passkeys" ask for the PIN.
-- Patches the live function text (same approach as the device-unlock migration), so
-- every edit is one exact line that must appear once, or the whole migration aborts.
begin;
alter table private_transit.driver_credentials add column failed_window_start timestamptz;
alter table private_transit.admin_credentials add column failed_window_start timestamptz;

create function pg_temp.patch_function(target regprocedure, edits text[]) returns void language plpgsql as $patch$
declare definition text := pg_get_functiondef(target); i integer;
begin
  for i in 1..array_length(edits, 1) by 2 loop
    if (length(definition) - length(replace(definition, edits[i], ''))) / length(edits[i]) <> 1 then
      raise exception 'Unexpected definition of %: %', target, left(edits[i], 90);
    end if;
    definition := replace(definition, edits[i], edits[i + 1]);
  end loop;
  execute definition;
end $patch$;

-- Failures now count within a 15-minute window. One place (source) gets 5 tries per driver
-- per window before its tries are refused; they never reach the driver-wide lock alone.
-- Driver-wide: 20 failures -> 30-minute lock, at most ~640 guesses a day even with rotating
-- sources; a 6-digit PIN (1e6) would take years. Sessions and passkey login ignore the lock.
select pg_temp.patch_function('public.transit_driver_gateway(text,text,text,text,text,jsonb,bigint)', array[
$o$select * into credential from private_transit.driver_credentials where driver_id = p_driver_id for update;$o$,
$n$insert into private_transit.login_limits (source_hash, window_start, attempts)
      values (encode(extensions.digest(p_source || ':' || p_driver_id, 'sha256'), 'hex'), now(), 1)
      on conflict (source_hash) do update set
        window_start = case when private_transit.login_limits.window_start <= now() - interval '15 minutes' then now() else private_transit.login_limits.window_start end,
        attempts = case when private_transit.login_limits.window_start <= now() - interval '15 minutes' then 1 else private_transit.login_limits.attempts + 1 end
      returning * into limiter;
    if limiter.attempts > 5 then
      return jsonb_build_object('ok', false, 'error', 'rate_limited', 'retry_after',
        greatest(1, ceil(extract(epoch from (limiter.window_start + interval '15 minutes' - now())))));
    end if;
    select * into credential from private_transit.driver_credentials where driver_id = p_driver_id for update;$n$,
$o$if credential.blocked_until is not null then credential.failed_attempts := 0; end if;$o$,
$n$if credential.blocked_until is not null or credential.failed_window_start is null or credential.failed_window_start <= now() - interval '15 minutes' then
      credential.failed_attempts := 0; credential.failed_window_start := now();
    end if;$n$,
$o$blocked_until = case when credential.failed_attempts + 1 >= 5 then now() + interval '15 minutes' else null end$o$,
$n$failed_window_start = credential.failed_window_start,
        blocked_until = case when credential.failed_attempts + 1 >= 20 then now() + interval '30 minutes' else null end$n$,
$o$if credential.failed_attempts + 1 >= 5 then$o$,
$n$if credential.failed_attempts + 1 >= 20 then$n$,
$o$return jsonb_build_object('ok', false, 'error', 'rate_limited', 'retry_after', 900);$o$,
$n$return jsonb_build_object('ok', false, 'error', 'rate_limited', 'retry_after', 1800);$n$
]);

-- Admin: the per-source limit (10 per 15 minutes) already exists. The 12-digit code (1e12)
-- allows a much higher shared threshold, and the admin has no passkey fallback.
select pg_temp.patch_function('public.transit_admin_gateway(text,text,text,text)', array[
$o$if credential.blocked_until is not null then credential.failed_attempts:=0; end if;$o$,
$n$if credential.blocked_until is not null or credential.failed_window_start is null or credential.failed_window_start<=now()-interval '15 minutes' then
      credential.failed_attempts:=0; credential.failed_window_start:=now();
    end if;$n$,
$o$blocked_until=case when credential.failed_attempts+1>=5 then now()+interval '15 minutes' else null end where id=1;$o$,
$n$failed_window_start=credential.failed_window_start,
        blocked_until=case when credential.failed_attempts+1>=50 then now()+interval '15 minutes' else null end where id=1;$n$,
$o$case when credential.failed_attempts+1>=5 then 'rate_limited' else 'invalid_code' end,'retry_after',900);$o$,
$n$case when credential.failed_attempts+1>=50 then 'rate_limited' else 'invalid_code' end,'retry_after',900);$n$
]);

select pg_temp.patch_function('public.transit_driver_security(text,text,text,text,text,jsonb,text)', array[
$o$if p_action in ('begin_login','begin_register','change_pin') then$o$,
$n$if p_action in ('begin_login','begin_register','change_pin','remove_passkeys') then$n$,
$o$if p_action in ('begin_register','change_pin') and (session_row.passkey_verified_at is null$o$,
$n$if p_action in ('begin_register','change_pin','remove_passkeys') and (session_row.passkey_verified_at is null$n$,
$o$if credential.blocked_until is not null then credential.failed_attempts:=0; end if;$o$,
$n$if credential.blocked_until is not null or credential.failed_window_start is null or credential.failed_window_start<=now()-interval '15 minutes' then
      credential.failed_attempts:=0; credential.failed_window_start:=now();
    end if;$n$,
$o$blocked_until=case when credential.failed_attempts+1>=5 then now()+interval '15 minutes' else null end where driver_id=owner_id;$o$,
$n$failed_window_start=credential.failed_window_start,
        blocked_until=case when credential.failed_attempts+1>=20 then now()+interval '30 minutes' else null end where driver_id=owner_id;$n$,
$o$case when credential.failed_attempts+1>=5 then 'rate_limited' else 'invalid_code' end);$o$,
$n$case when credential.failed_attempts+1>=20 then 'rate_limited' else 'invalid_code' end);$n$,
-- Anyone can start a passkey login, so drop the oldest unused login challenges instead of refusing.
$o$if (select count(*) from private_transit.driver_passkey_challenges where driver_id=owner_id)>30 then return jsonb_build_object('ok',false,'error','rate_limited'); end if;$o$,
$n$delete from private_transit.driver_passkey_challenges where id in (select id from private_transit.driver_passkey_challenges
      where driver_id=owner_id and kind='login' and not used order by expires_at desc offset 29);
    if (select count(*) from private_transit.driver_passkey_challenges where driver_id=owner_id and kind='register')>30 then return jsonb_build_object('ok',false,'error','rate_limited'); end if;$n$
]);

-- create or replace keeps grants, but restate them so a reviewer can see them here.
revoke all on function public.transit_driver_gateway(text,text,text,text,text,jsonb,bigint) from public, anon, authenticated;
grant execute on function public.transit_driver_gateway(text,text,text,text,text,jsonb,bigint) to service_role;
revoke all on function public.transit_admin_gateway(text,text,text,text) from public, anon, authenticated;
grant execute on function public.transit_admin_gateway(text,text,text,text) to service_role;
revoke all on function public.transit_driver_security(text,text,text,text,text,jsonb,text) from public, anon, authenticated;
grant execute on function public.transit_driver_security(text,text,text,text,text,jsonb,text) to service_role;
commit;
