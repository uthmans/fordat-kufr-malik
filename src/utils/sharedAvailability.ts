import type { Driver } from '../types';
import type { PublicDriver, SharedDriverRow } from './sharedDriver';
import { GPS_FRESH_MS, hasRecentGPS } from './dataFreshness';

// Reports from other phones are judged by the server's received_at, never by that phone's clock:
// a driver whose clock is set a few minutes wrong must still appear. The publisher only sends
// fixes under GPS_FRESH_MS old, so received_at also bounds the age of the location.
export function hasRecentSharedReport(row: SharedDriverRow | undefined, now: number): boolean {
  if (!row) return false;
  const received = Date.parse(row.received_at);
  return Number.isFinite(received) && received > 0 && received <= now && now - received < GPS_FRESH_MS;
}

export function isSharedDriverActive(row: SharedDriverRow | undefined, now: number): boolean {
  return !!row && hasRecentSharedReport(row, now) && row.snapshot.isOnDuty &&
    row.snapshot.gpsMode === 'live' && row.snapshot.currentLocation.timestamp > 0;
}

// A last report is history, never evidence of current duty or availability.
// Off-duty reports deliberately clear coordinates and must not retain a marker.
export function hasLastSharedLocation(row: SharedDriverRow | undefined, now: number): boolean {
  if (!row || !row.snapshot.isOnDuty || row.snapshot.gpsMode !== 'live') return false;
  const timestamp = row.snapshot.currentLocation.timestamp;
  const received = Date.parse(row.received_at);
  return Number.isFinite(timestamp) && timestamp > 0 &&
    Number.isFinite(received) && received > 0 && received <= now;
}

// Show another phone's times on the server's clock (see hasRecentSharedReport). The fix is under
// 2 minutes old when sent, so received_at minus its timestamp estimates that phone's clock error
// (overstating freshness by at most 2 minutes). Without a live fix there is nothing to correct.
export function onServerClock(row: SharedDriverRow): PublicDriver {
  const { snapshot } = row;
  if (!(snapshot.currentLocation.timestamp > 0)) return snapshot;
  const received = Date.parse(row.received_at);
  const delta = received - snapshot.currentLocation.timestamp;
  const shift = (time: number | undefined) => time && time > 0 ? Math.min(time + delta, received) : time;
  return { ...snapshot, currentLocation: { ...snapshot.currentLocation, timestamp: received },
    seatCountUpdatedAt: shift(snapshot.seatCountUpdatedAt),
    departureCountdownSetAt: shift(snapshot.departureCountdownSetAt),
    lastActiveTime: shift(snapshot.lastActiveTime) };
}

export function formatLastSeen(timestamp: number, now: number, isAr: boolean): string {
  if (!Number.isFinite(timestamp) || timestamp <= 0 || timestamp > now) return isAr ? 'لا يوجد موقع مُبلغ عنه' : 'No reported location';
  const minutes = Math.floor((now - timestamp) / 60_000);
  const unit = minutes >= 1440 ? 'day' : minutes >= 60 ? 'hour' : 'minute';
  const amount = unit === 'day' ? Math.floor(minutes / 1440) : unit === 'hour' ? Math.floor(minutes / 60) : minutes;
  const relative = new Intl.RelativeTimeFormat(isAr ? 'ar' : 'en', { numeric: 'auto' }).format(-amount, unit);
  return isAr ? `آخر ظهور: ${relative}` : `Last seen ${relative}`;
}

export type PublicationState = 'stopped' | 'offline' | 'recovering' | 'gps_error' | 'waiting' | 'stale' | 'pending' | 'live' | 'off_duty';
// Compare passenger-facing operational settings. New GPS fixes are intentionally
// sent less often, so a newer local coordinate alone is not an unsaved operation.
function operations(driver: Driver | PublicDriver) {
  return JSON.stringify([driver.isOnDuty, driver.passengers, driver.maxCapacity, driver.seatCountUpdatedAt,
    driver.prayerShift, driver.isLateShift, driver.departureCountdown, driver.departureCountdownSetAt,
    driver.departureNoteEn, driver.departureNoteAr]);
}

export function publicationState(input: { driver: Driver; row?: SharedDriverRow; sharing: boolean;
  online: boolean; gpsError: boolean; recovering?: boolean; lastPublished: string | null; now: number;
  /** Server time, for judging the published row; defaults to now. */ serverNow?: number }): PublicationState {
  const { driver, row, sharing, online, gpsError, lastPublished, now } = input;
  const serverNow = input.serverNow ?? now;
  if (!sharing) return 'stopped';
  if (!online) return 'offline';
  if (gpsError) return 'gps_error';
  if (input.recovering) return 'recovering';
  if (!row || row.driver_id !== driver.id || !lastPublished || lastPublished !== row.received_at) return 'waiting';
  if (!hasRecentSharedReport(row, serverNow)) return 'stale';
  if (operations(driver) !== operations(row.snapshot)) return 'pending';
  if (!driver.isOnDuty) return 'off_duty';
  return hasRecentGPS(driver, now) && isSharedDriverActive(row, serverNow) ? 'live' : 'stale';
}
