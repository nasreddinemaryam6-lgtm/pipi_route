import 'package:json_annotation/json_annotation.dart';

import '../../../core/route_pricing.dart';
import '../../../core/vehicle_preferences.dart';

part 'trip.g.dart';

enum RideType {
  carpool('Covoiturage'),
  taxi('Grand taxi partagé');

  const RideType(this.label);
  final String label;
}

enum TripSort { time, price }

class TripQuery {
  const TripQuery({
    this.origin = '',
    this.destination = '',
    this.date,
    this.departurePlace,
    this.arrivalPlace,
    this.passengers = 1,
    this.classStart,
    this.classEnd,
    this.type,
    this.sort = TripSort.time,
  });

  final String origin, destination;
  final DateTime? date;
  final RoutePlace? departurePlace, arrivalPlace;
  final int passengers;
  final int? classStart, classEnd;
  final RideType? type;
  final TripSort sort;
}

@JsonSerializable(explicitToJson: true)
class TripDraft {
  const TripDraft({
    required this.origin,
    required this.destination,
    required this.departure,
    required this.arrival,
    required this.seats,
    required this.price,
    required this.meeting,
    required this.type,
    required this.phone,
    this.latitude,
    this.longitude,
    this.departurePlace,
    this.arrivalPlace,
    this.vehiclePreference = VehiclePreference.mixed,
  });

  factory TripDraft.fromJson(Map<String, dynamic> json) =>
      _$TripDraftFromJson(json);
  Map<String, dynamic> toJson() => _$TripDraftToJson(this);

  final String origin, destination, meeting, phone;
  final DateTime departure, arrival;
  final int seats, price;
  final RideType type;
  final double? latitude, longitude;
  final RoutePlace? departurePlace, arrivalPlace;
  final VehiclePreference vehiclePreference;

  ({double distanceKm, int priceDh})? get estimate {
    final from = departurePlace;
    final to = arrivalPlace;
    return from == null || to == null ? null : estimateRoute(from, to);
  }

  String? validate(DateTime now) {
    if ([origin, destination, meeting].any((value) => value.trim().isEmpty)) {
      return 'Renseignez le trajet et le point de ralliement.';
    }
    if (!departure.isAfter(now)) return 'Choisissez un départ dans le futur.';
    if (!arrival.isAfter(departure)) return 'L’arrivée doit suivre le départ.';
    if (seats < 1) return 'Proposez au moins une place.';
    if (price < 0) return 'Le prix doit être positif ou nul.';
    if (normalizePhone(phone) == null) {
      return 'Entrez un numéro marocain valide.';
    }
    return null;
  }
}

String? normalizePhone(String phone) {
  final digits = phone.replaceAll(RegExp(r'[\s().-]'), '');
  if (RegExp(r'^0[5-7]\d{8}$').hasMatch(digits)) {
    return '+212${digits.substring(1)}';
  }
  if (RegExp(r'^\+?212[5-7]\d{8}$').hasMatch(digits)) {
    return digits.startsWith('+') ? digits : '+$digits';
  }
  return null;
}

class Trip {
  const Trip({
    required this.id,
    required this.ownerId,
    required this.driver,
    required this.draft,
    required this.remaining,
    this.rating = 0,
    this.verified = false,
    this.punctuality = true,
    this.luggage = false,
    this.driverGender,
    this.priceOverride,
    this.suspended = false,
  });

  final String id, ownerId, driver;
  /// Prix imposé par l'administrateur (prioritaire sur le tarif calculé).
  final int? priceOverride;
  /// Trajet masqué de la recherche par l'administrateur.
  final bool suspended;
  final TripDraft draft;
  final int remaining;
  final double rating;
  final bool verified, punctuality, luggage;
  final Gender? driverGender;

  String get origin => draft.origin;
  String get destination => draft.destination;
  String get meeting => draft.meeting;
  String get phone => draft.phone;
  DateTime get departure => draft.departure;
  DateTime get arrival => draft.arrival;
  int get seats => draft.seats;
  int get price => priceOverride ?? draft.price;
  RideType get type => draft.type;
  double? get latitude => draft.latitude;
  double? get longitude => draft.longitude;

  Trip withRemaining(int value) => Trip(
    id: id,
    ownerId: ownerId,
    driver: driver,
    draft: draft,
    remaining: value,
    rating: rating,
    verified: verified,
    punctuality: punctuality,
    luggage: luggage,
    driverGender: driverGender,
    priceOverride: priceOverride,
    suspended: suspended,
  );
}

class TripFailure implements Exception {
  const TripFailure(this.message);
  final String message;
  @override
  String toString() => message;
}
