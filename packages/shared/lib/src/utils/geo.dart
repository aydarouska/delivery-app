import 'package:latlong2/latlong.dart';

const _distance = Distance();

/// Straight-line distance in km along the given points.
double pathKm(List<LatLng> points) {
  var meters = 0.0;
  for (var i = 0; i < points.length - 1; i++) {
    meters += _distance.as(LengthUnit.Meter, points[i], points[i + 1]);
  }
  return meters / 1000;
}

/// Rough ETA for a motorbike in the city.
///
/// Straight-line distance × 1.3 (streets aren't straight) at ~25 km/h,
/// never less than 1 minute. Good enough for an "arrives in" estimate
/// without paying for a routing API.
int estimateEtaMinutes(List<LatLng> points, {double kmh = 25}) {
  final km = pathKm(points) * 1.3;
  return (km / kmh * 60).ceil().clamp(1, 600);
}
