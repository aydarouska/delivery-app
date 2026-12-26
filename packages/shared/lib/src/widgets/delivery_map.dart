import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';

/// Map with the three delivery points: restaurant, customer, driver.
///
/// The driver marker animates smoothly between realtime updates, and the
/// camera re-fits when the driver first appears.
class DeliveryMap extends StatefulWidget {
  const DeliveryMap({
    super.key,
    required this.restaurant,
    required this.destination,
    this.driver,
    this.driverHeading,
    this.followDriver = false,
  });

  final LatLng restaurant;
  final LatLng destination;
  final LatLng? driver;
  final double? driverHeading;

  /// Keep the camera centered on the driver (used by the driver app).
  final bool followDriver;

  @override
  State<DeliveryMap> createState() => _DeliveryMapState();
}

class _DeliveryMapState extends State<DeliveryMap>
    with SingleTickerProviderStateMixin {
  final _controller = MapController();
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  LatLng? _from;
  LatLng? _to;
  bool _mapReady = false;

  @override
  void initState() {
    super.initState();
    _to = widget.driver;
    _anim.addListener(() {
      if (widget.followDriver && _mapReady && _animatedDriver != null) {
        _controller.move(_animatedDriver!, _controller.camera.zoom);
      }
      setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant DeliveryMap old) {
    super.didUpdateWidget(old);
    final next = widget.driver;
    if (next == null || next == _to) return;
    final firstFix = _to == null;
    _from = _animatedDriver ?? next;
    _to = next;
    _anim.forward(from: 0);
    if (firstFix && _mapReady && !widget.followDriver) _fitAll();
  }

  LatLng? get _animatedDriver {
    if (_to == null) return null;
    if (_from == null) return _to;
    final t = Curves.easeInOut.transform(_anim.value);
    return LatLng(
      _from!.latitude + (_to!.latitude - _from!.latitude) * t,
      _from!.longitude + (_to!.longitude - _from!.longitude) * t,
    );
  }

  List<LatLng> get _points => [
    widget.restaurant,
    widget.destination,
    if (widget.driver != null) widget.driver!,
  ];

  void _fitAll() {
    _controller.fitCamera(
      CameraFit.coordinates(
        coordinates: _points,
        padding: const EdgeInsets.all(60),
        maxZoom: 16,
      ),
    );
  }

  @override
  void dispose() {
    _anim.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final driver = _animatedDriver;
    return Stack(
      children: [
        FlutterMap(
          mapController: _controller,
          options: MapOptions(
            initialCameraFit: CameraFit.coordinates(
              coordinates: _points,
              padding: const EdgeInsets.all(60),
              maxZoom: 16,
            ),
            onMapReady: () => _mapReady = true,
          ),
          children: [
            TileLayer(
              urlTemplate: AppConfig.mapTileUrl,
              userAgentPackageName: 'com.deliveryapp.shared',
            ),
            PolylineLayer(
              polylines: [
                Polyline(
                  points: [?driver, widget.restaurant, widget.destination],
                  strokeWidth: 4,
                  color: scheme.primary.withValues(alpha: 0.6),
                  pattern: StrokePattern.dashed(segments: const [12, 8]),
                ),
              ],
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: widget.restaurant,
                  width: 44,
                  height: 44,
                  child: const _Pin(
                    icon: Icons.storefront,
                    color: Colors.deepOrange,
                  ),
                ),
                Marker(
                  point: widget.destination,
                  width: 44,
                  height: 44,
                  child: const _Pin(
                    icon: Icons.home_rounded,
                    color: Colors.green,
                  ),
                ),
                if (driver != null)
                  Marker(
                    point: driver,
                    width: 52,
                    height: 52,
                    child: Transform.rotate(
                      angle: ((widget.driverHeading ?? 0) * 3.1415926535) / 180,
                      child: _Pin(
                        icon: Icons.delivery_dining,
                        color: scheme.primary,
                        size: 52,
                      ),
                    ),
                  ),
              ],
            ),
            const SimpleAttributionWidget(
              source: Text('OpenStreetMap contributors'),
            ),
          ],
        ),
        PositionedDirectional(
          top: 12,
          end: 12,
          child: FloatingActionButton.small(
            heroTag: null,
            onPressed: _fitAll,
            child: const Icon(Icons.center_focus_strong),
          ),
        ),
      ],
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({required this.icon, required this.color, this.size = 44});
  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 3),
        boxShadow: const [BoxShadow(blurRadius: 6, color: Colors.black26)],
      ),
      child: Icon(icon, color: color, size: size * 0.55),
    );
  }
}

/// Simple tap-to-choose location picker (customer address, restaurant setup).
class LocationPickerMap extends StatelessWidget {
  const LocationPickerMap({
    super.key,
    required this.selected,
    required this.onChanged,
    this.height = 220,
  });

  final LatLng? selected;
  final ValueChanged<LatLng> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    final center =
        selected ?? const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
    return SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: FlutterMap(
          options: MapOptions(
            initialCenter: center,
            initialZoom: 14,
            onTap: (_, point) => onChanged(point),
          ),
          children: [
            TileLayer(
              urlTemplate: AppConfig.mapTileUrl,
              userAgentPackageName: 'com.deliveryapp.shared',
            ),
            if (selected != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: selected!,
                    width: 44,
                    height: 44,
                    alignment: Alignment.topCenter,
                    child: Icon(
                      Icons.location_on,
                      size: 44,
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
