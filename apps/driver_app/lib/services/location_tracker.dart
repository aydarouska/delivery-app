import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared/shared.dart';

/// Streams the driver's GPS position to Supabase while a delivery is active.
///
/// Also includes a *simulation* mode that drives a virtual route
/// (driver → restaurant → customer). It makes demos possible on an emulator
/// or at a desk, and is how the live tracking screenshots were recorded.
class LocationTracker extends ChangeNotifier {
  LocationTracker(this._tracking);
  final TrackingRepository _tracking;

  StreamSubscription<Position>? _gpsSub;
  Timer? _simTimer;
  DateTime _lastSent = DateTime.fromMillisecondsSinceEpoch(0);
  String? _orderId;

  LatLng? position;
  double? heading;
  bool get isTracking => _gpsSub != null || _simTimer != null;
  bool get isSimulating => _simTimer != null;

  static const _minSendInterval = Duration(seconds: 3);

  /// Asks for permission; returns a readable error or null when OK.
  static Future<String?> ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return tr(
        'Turn on GPS in your phone settings',
        'شغّل الـ GPS من إعدادات الموبايل',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return tr(
        'Allow location access so the customer can follow you',
        'لازم تسمح بالوصول للموقع عشان العميل يتابعك',
      );
    }
    return null;
  }

  Future<void> start(String orderId) async {
    _orderId = orderId;
    if (isTracking) return;
    final error = await ensurePermission();
    if (error != null) throw error;

    final settings = switch (defaultTargetPlatform) {
      TargetPlatform.android => AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
        intervalDuration: const Duration(seconds: 3),
        // Keeps tracking alive when the app is in the background.
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: tr('Delivery in progress', 'جاري التوصيل'),
          notificationText: tr(
            'The customer is following your location',
            'العميل بيتابع موقعك دلوقتي',
          ),
          enableWakeLock: true,
        ),
      ),
      TargetPlatform.iOS => AppleSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
        activityType: ActivityType.automotiveNavigation,
        showBackgroundLocationIndicator: true,
      ),
      _ => const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    };

    _gpsSub = Geolocator.getPositionStream(
      locationSettings: settings,
    ).listen((p) => _update(LatLng(p.latitude, p.longitude), p.heading));
    notifyListeners();
  }

  /// Moves a virtual driver along [route] (≈ 30 km/h), one step every 2s.
  void simulate(String orderId, List<LatLng> route) {
    stop();
    _orderId = orderId;
    final points = _densify(route, stepMeters: 60);
    var i = 0;
    _simTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (i >= points.length) {
        timer.cancel();
        _simTimer = null;
        notifyListeners();
        return;
      }
      final next = points[i];
      final prev = i > 0 ? points[i - 1] : next;
      _update(next, _bearing(prev, next), force: true);
      i++;
    });
    notifyListeners();
  }

  void _update(LatLng p, double? h, {bool force = false}) {
    position = p;
    heading = h;
    notifyListeners();
    final now = DateTime.now();
    if (!force && now.difference(_lastSent) < _minSendInterval) return;
    _lastSent = now;
    _tracking
        .publishLocation(
          lat: p.latitude,
          lng: p.longitude,
          heading: h,
          orderId: _orderId,
        )
        .catchError((Object e) => debugPrint('publishLocation failed: $e'));
  }

  void stop() {
    _gpsSub?.cancel();
    _gpsSub = null;
    _simTimer?.cancel();
    _simTimer = null;
    notifyListeners();
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }

  // ---------- geometry helpers ----------

  static List<LatLng> _densify(
    List<LatLng> route, {
    required double stepMeters,
  }) {
    final out = <LatLng>[];
    for (var i = 0; i < route.length - 1; i++) {
      final a = route[i], b = route[i + 1];
      final meters = Geolocator.distanceBetween(
        a.latitude,
        a.longitude,
        b.latitude,
        b.longitude,
      );
      final steps = math.max(1, (meters / stepMeters).round());
      for (var s = 0; s < steps; s++) {
        final t = s / steps;
        out.add(
          LatLng(
            a.latitude + (b.latitude - a.latitude) * t,
            a.longitude + (b.longitude - a.longitude) * t,
          ),
        );
      }
    }
    out.add(route.last);
    return out;
  }

  static double _bearing(LatLng a, LatLng b) => Geolocator.bearingBetween(
    a.latitude,
    a.longitude,
    b.latitude,
    b.longitude,
  );
}

final locationTrackerProvider = ChangeNotifierProvider.autoDispose(
  (ref) => LocationTracker(ref.watch(trackingRepositoryProvider)),
);
