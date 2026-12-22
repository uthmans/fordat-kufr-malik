import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:geolocator/geolocator.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/transit.dart';
import 'backend.dart';

bool terminalLocationError(Object error) =>
    error is PermissionDeniedException ||
    error is LocationServiceDisabledException;

class DeviceStore {
  final FlutterSecureStorage vault;
  SharedPreferencesAsync? preferences;
  SharedPreferencesAsync get _prefs => preferences ??= SharedPreferencesAsync();
  DeviceStore({FlutterSecureStorage? vault, this.preferences})
    : vault = vault ?? const FlutterSecureStorage();
  Future<DriverSession?> session() async {
    final value = await vault.read(key: 'driver_session');
    if (value == null) return null;
    try {
      return DriverSession.parse(
        Map<String, dynamic>.from(jsonDecode(value) as Map),
      );
    } catch (_) {
      await vault.delete(key: 'driver_session');
      return null;
    }
  }

  Future<void> saveSession(DriverSession? session) => session == null
      ? vault.delete(key: 'driver_session')
      : vault.write(
          key: 'driver_session',
          value: jsonEncode(session.serialize()),
        );
  Future<Json?> ownerSession() async {
    try {
      final raw = await vault.read(key: 'owner_session');
      return raw == null
          ? null
          : Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveOwner(Json? session) => session == null
      ? vault.delete(key: 'owner_session')
      : vault.write(key: 'owner_session', value: jsonEncode(session));
  Future<Json> load() async {
    try {
      return Map<String, dynamic>.from(
        jsonDecode(await _prefs.getString('transit_settings') ?? '{}') as Map,
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> save(Json data) =>
      _prefs.setString('transit_settings', jsonEncode(data));
}

class PhoneLocation {
  Future<void> requestAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const ApiFailure('location_disabled');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw const ApiFailure('location_denied');
    }
    // Approximate fixes (over 100 m) are always rejected, so sharing would wait forever.
    if (await Geolocator.getLocationAccuracy() == LocationAccuracyStatus.reduced) {
      throw const ApiFailure('location_approximate');
    }
    await _askForNotifications();
  }

  // Asked before the foreground service starts, so its notification shows.
  // Sharing still works if the driver says no.
  Future<void> _askForNotifications() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await const MethodChannel('kufr_malik/notifications')
          .invokeMethod<void>('request');
    } catch (_) {
      /* No notification is not a reason to block sharing. */
    }
  }

  Future<bool> openSettings(String problem) => problem == 'location_disabled'
      ? Geolocator.openLocationSettings()
      : Geolocator.openAppSettings();

  /// Short description of the phone's location state, for the on-screen diagnostic.
  Future<String> describe() async {
    try {
      final service = await Geolocator.isLocationServiceEnabled();
      final permission = await Geolocator.checkPermission();
      final accuracy = await Geolocator.getLocationAccuracy();
      return 'location ${service ? 'on' : 'off'}, permission ${permission.name}, ${accuracy.name}';
    } catch (_) {
      return 'status unknown';
    }
  }

  /// One-shot position request, to tell "stream broken" from "no signal".
  Future<String> probe() async {
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return 'one-shot ok, accuracy ${p.accuracy.round()} m';
    } catch (e) {
      return 'one-shot failed: ${e.runtimeType}';
    }
  }

  // Some phones never deliver fixes and give no error. On Android, if nothing
  // arrives in 20 s retry with the plain location manager, and after 40 s with
  // no foreground-service notification at all.
  Stream<Json> positions() {
    final out = StreamController<Json>();
    StreamSubscription<Json>? sub;
    Timer? timer;
    void start(bool forceManager, bool foreground) {
      sub = _fixes(forceManager, foreground).listen((fix) {
        timer?.cancel();
        out.add(fix);
      }, onError: out.addError);
    }

    out.onListen = () {
      start(false, true);
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        timer = Timer(const Duration(seconds: 20), () {
          sub?.cancel();
          start(true, true);
          timer = Timer(const Duration(seconds: 20), () {
            sub?.cancel();
            start(false, false);
          });
        });
      }
    };
    out.onCancel = () async {
      timer?.cancel();
      await sub?.cancel();
    };
    return out.stream;
  }

  Stream<Json> _fixes(bool forceManager, bool foreground) {
    final LocationSettings settings;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      settings = AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 0,
        forceLocationManager: forceManager,
        // Uploads are at most once a minute and a fix stays fresh for 2 minutes.
        intervalDuration: const Duration(seconds: 15),
        foregroundNotificationConfig: foreground
            ? const ForegroundNotificationConfig(
                notificationTitle: 'سرفيس كفر مالك · Kufr Malik Transit',
                notificationText:
                    'مشاركة موقع السائق مفعّلة · Driver location sharing is on',
                enableWakeLock: true,
              )
            : null,
      );
    } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      settings = AppleSettings(
        // bestForNavigation is meant for phones on a charger; high is enough for stops.
        accuracy: LocationAccuracy.high,
        distanceFilter: 0,
        activityType: ActivityType.automotiveNavigation,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
        allowBackgroundLocationUpdates: true,
      );
    } else {
      settings = const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 0,
      );
    }
    return Geolocator.getPositionStream(locationSettings: settings).map(
      (p) => {
        'lat': p.latitude,
        'lng': p.longitude,
        'accuracy': p.accuracy,
        'timestamp': p.timestamp.millisecondsSinceEpoch,
        if (p.heading.isFinite && p.heading >= 0 && p.heading <= 360)
          'heading': p.heading,
        if (p.speed.isFinite && p.speed >= 0) 'speed': p.speed,
      },
    );
  }
}

class PhoneUnlock {
  final LocalAuthentication authentication = LocalAuthentication();
  Future<bool> supported() async {
    if (kIsWeb) return false;
    try {
      return await authentication.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  Future<bool> unlock(bool ar) async {
    try {
      return await authentication.authenticate(
        localizedReason: ar ? 'افتح ملف السائق' : 'Unlock your driver profile',
        biometricOnly: false,
      );
    } catch (_) {
      return false;
    }
  }
}
