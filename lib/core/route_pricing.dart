import 'dart:math' as math;

const baseFareDh = 5.0;
const farePerKmDh = 2.0;
/// Tarif courant, modifiable par l'administrateur (document Firestore
/// `settings/pricing`). Les constantes ci-dessus servent de valeurs par défaut.
class Tariff {
  static double base = baseFareDh;
  static double perKm = farePerKmDh;
}

const elJadidaLatitude = 33.246;
const elJadidaLongitude = -8.503;

class RoutePlace {
  const RoutePlace(this.label, this.latitude, this.longitude);

  factory RoutePlace.fromJson(Map<String, dynamic> json) => RoutePlace(
    json['label'] as String,
    (json['latitude'] as num).toDouble(),
    (json['longitude'] as num).toDouble(),
  );

  final String label;
  final double latitude, longitude;

  Map<String, dynamic> toJson() => {
    'label': label,
    'latitude': latitude,
    'longitude': longitude,
  };
}

// Neighbourhood and campus anchors for the local demo.
const elJadidaPlaces = [
  RoutePlace('Plateau', 33.2472, -8.5029),
  RoutePlace('Hay Salam', 33.2277, -8.5012),
  RoutePlace('Cité Portugaise', 33.2566, -8.5016),
  RoutePlace('Faculté des Sciences d’El Jadida', 33.2275, -8.4883),
  RoutePlace('ENCG El Jadida', 33.2313, -8.4879),
  RoutePlace('ENSA El Jadida', 33.2296, -8.4887),
  RoutePlace('Gare d’El Jadida', 33.2317, -8.5125),
];

String normalizePlaceLabel(String value) => value
    .trim()
    .toLowerCase()
    .replaceAll(RegExp('[àâä]'), 'a')
    .replaceAll(RegExp('[éèêë]'), 'e')
    .replaceAll(RegExp('[îï]'), 'i')
    .replaceAll(RegExp('[ôö]'), 'o')
    .replaceAll(RegExp('[ùûü]'), 'u')
    .replaceAll('ç', 'c')
    .replaceAll('’', "'");

RoutePlace? findRoutePlace(String label) {
  final normalized = normalizePlaceLabel(label);
  for (final place in elJadidaPlaces) {
    if (normalizePlaceLabel(place.label) == normalized) return place;
  }
  return null;
}

double distanceBetween(RoutePlace from, RoutePlace to) {
  const radians = math.pi / 180;
  final latitude = (to.latitude - from.latitude) * radians / 2;
  final longitude = (to.longitude - from.longitude) * radians / 2;
  final a =
      math.pow(math.sin(latitude), 2) +
      math.cos(from.latitude * radians) *
          math.cos(to.latitude * radians) *
          math.pow(math.sin(longitude), 2);
  return 6371 * 2 * math.asin(math.sqrt(a.clamp(0, 1)));
}

({double distanceKm, int priceDh}) estimateRoute(
  RoutePlace from,
  RoutePlace to,
) {
  final km = distanceBetween(from, to);
  return (distanceKm: km, priceDh: (Tariff.base + km * Tariff.perKm).round());
}
