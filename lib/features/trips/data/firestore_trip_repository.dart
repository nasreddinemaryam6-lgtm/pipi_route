import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/route_pricing.dart';
import '../../../core/vehicle_preferences.dart';
import '../domain/trip.dart';
import 'trip_repository.dart';

class _Booking {
  const _Booking(this.seats, this.genders, this.preference);
  final int seats;
  final List<Gender?> genders;
  final VehiclePreference preference;
}

Gender? _gender(Object? name) =>
    Gender.values.where((g) => g.name == name).firstOrNull;

/// Dépôt Firestore. Il garde un cache local alimenté par des flux
/// (`snapshots`) afin de conserver l'interface synchrone de l'application ;
/// [onChanged] prévient l'interface à chaque changement.
class FirestoreTripRepository implements TripRepository {
  FirestoreTripRepository({FirebaseFirestore? db, this.onChanged})
    : _db = db ?? FirebaseFirestore.instance {
    _tripsSub = _db.collection('trips').snapshots().listen((snap) {
      _trips.clear();
      _bookings.clear();
      for (final doc in snap.docs) {
        final data = doc.data();
        _trips[doc.id] = _tripFrom(doc.id, data);
        _bookings[doc.id] = _bookingsFrom(data['bookings']);
      }
      if (!_ready.isCompleted) _ready.complete();
      onChanged?.call();
    }, onError: (_) {
      if (!_ready.isCompleted) _ready.complete();
    });
    _tariffSub = _db.collection('settings').doc('pricing').snapshots().listen((
      snap,
    ) {
      final data = snap.data();
      if (data == null) return;
      Tariff
        ..base = (data['base'] as num?)?.toDouble() ?? baseFareDh
        ..perKm = (data['perKm'] as num?)?.toDouble() ?? farePerKmDh;
      onChanged?.call();
    }, onError: (_) {});
  }

  final FirebaseFirestore _db;
  final void Function()? onChanged;
  final _trips = <String, Trip>{};
  final _bookings = <String, Map<String, _Booking>>{};
  final _ready = Completer<void>();
  late final StreamSubscription<Object?> _tripsSub;
  late final StreamSubscription<Object?> _tariffSub;

  Future<void> dispose() async {
    await _tripsSub.cancel();
    await _tariffSub.cancel();
  }

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('trips');

  // ---------- (dé)sérialisation ----------

  Map<String, _Booking> _bookingsFrom(Object? raw) {
    final result = <String, _Booking>{};
    if (raw is Map) {
      raw.forEach((uid, value) {
        if (value is! Map) return;
        result[uid as String] = _Booking(
          (value['seats'] as num?)?.toInt() ?? 0,
          [for (final g in (value['genders'] as List? ?? const [])) _gender(g)],
          VehiclePreference.values
                  .where((p) => p.name == value['preference'])
                  .firstOrNull ??
              VehiclePreference.mixed,
        );
      });
    }
    return result;
  }

  RoutePlace? _place(Object? raw) => raw is Map
      ? RoutePlace.fromJson(Map<String, dynamic>.from(raw))
      : null;

  Trip _tripFrom(String id, Map<String, dynamic> d) {
    final departure = (d['departure'] as Timestamp).toDate();
    final arrival = (d['arrival'] as Timestamp).toDate();
    return Trip(
      id: id,
      ownerId: d['ownerId'] as String,
      driver: (d['driver'] as String?) ?? '',
      remaining: (d['remaining'] as num).toInt(),
      rating: (d['rating'] as num?)?.toDouble() ?? 0,
      verified: (d['verified'] as bool?) ?? false,
      punctuality: (d['punctuality'] as bool?) ?? true,
      luggage: (d['luggage'] as bool?) ?? false,
      driverGender: _gender(d['driverGender']),
      priceOverride: (d['priceOverride'] as num?)?.toInt(),
      suspended: (d['suspended'] as bool?) ?? false,
      draft: TripDraft(
        origin: d['origin'] as String,
        destination: d['destination'] as String,
        meeting: d['meeting'] as String,
        phone: d['phone'] as String,
        departure: departure,
        arrival: arrival,
        seats: (d['seats'] as num).toInt(),
        price: (d['price'] as num).toInt(),
        type: RideType.values.firstWhere(
          (t) => t.name == d['type'],
          orElse: () => RideType.carpool,
        ),
        latitude: (d['latitude'] as num?)?.toDouble(),
        longitude: (d['longitude'] as num?)?.toDouble(),
        departurePlace: _place(d['departurePlace']),
        arrivalPlace: _place(d['arrivalPlace']),
        vehiclePreference: VehiclePreference.values.firstWhere(
          (p) => p.name == d['vehiclePreference'],
          orElse: () => VehiclePreference.mixed,
        ),
      ),
    );
  }

  // ---------- lecture ----------

  @override
  Future<List<Trip>> search(TripQuery query) async {
    await _ready.future.timeout(const Duration(seconds: 8), onTimeout: () {});
    final now = DateTime.now();
    final origin = normalizePlaceLabel(query.origin);
    final destination = normalizePlaceLabel(query.destination);
    final date = query.date;
    bool matches(
      String label,
      String filter,
      RoutePlace? place,
      RoutePlace? point,
    ) {
      if (point != null && place != null) {
        return distanceBetween(point, place) <= 1;
      }
      return normalizePlaceLabel(label).contains(filter);
    }

    return _trips.values.where((trip) {
      final departure = trip.departure;
      final minutes = trip.arrival.hour * 60 + trip.arrival.minute;
      return !trip.suspended &&
          departure.isAfter(now) &&
          trip.remaining >= query.passengers &&
          matches(
            trip.origin,
            origin,
            trip.draft.departurePlace,
            query.departurePlace,
          ) &&
          matches(
            trip.destination,
            destination,
            trip.draft.arrivalPlace,
            query.arrivalPlace,
          ) &&
          (date == null ||
              (date.year == departure.year &&
                  date.month == departure.month &&
                  date.day == departure.day)) &&
          (query.type == null || trip.type == query.type) &&
          minutes >= (query.classStart ?? 0) &&
          minutes <= (query.classEnd ?? 1439);
    }).toList()..sort((a, b) {
      if (query.sort == TripSort.price && a.price != b.price) {
        return a.price.compareTo(b.price);
      }
      return a.departure.compareTo(b.departure);
    });
  }

  @override
  Trip? byId(String id) => _trips[id];

  @override
  int bookedSeats(String id, String user) => _bookings[id]?[user]?.seats ?? 0;

  @override
  VehiclePreference preferenceFor(String id) {
    final published =
        _trips[id]?.draft.vehiclePreference ?? VehiclePreference.mixed;
    if (published != VehiclePreference.mixed) return published;
    for (final b in _bookings[id]?.values ?? const <_Booking>[]) {
      if (b.preference != VehiclePreference.mixed) return b.preference;
    }
    return VehiclePreference.mixed;
  }

  @override
  List<Trip> reservedBy(String user) =>
      _trips.values.where((t) => bookedSeats(t.id, user) > 0).toList();

  @override
  List<Trip> publishedBy(String user) =>
      _trips.values.where((t) => t.ownerId == user).toList();

  @override
  List<Trip> allTrips() =>
      _trips.values.toList()
        ..sort((a, b) => b.departure.compareTo(a.departure));

  // ---------- écriture ----------

  @override
  Future<Trip> publish(
    TripDraft draft,
    String user,
    String name,
    bool verified, {
    bool punctuality = true,
    bool luggage = false,
    Gender? driverGender,
  }) async {
    final problem = draft.validate(DateTime.now());
    if (problem != null) throw TripFailure(problem);
    if (!draft.vehiclePreference.accepts(driverGender)) {
      throw const TripFailure(
        'Le sexe du conducteur doit correspondre à la préférence du véhicule. Vérifiez votre profil.',
      );
    }
    final ref = _col.doc();
    try {
      await ref.set({
        'ownerId': user,
        'driver': name,
        'origin': draft.origin,
        'destination': draft.destination,
        'meeting': draft.meeting,
        'phone': draft.phone,
        'departure': Timestamp.fromDate(draft.departure),
        'arrival': Timestamp.fromDate(draft.arrival),
        'seats': draft.seats,
        'remaining': draft.seats,
        // Prix figé à la publication avec le tarif en vigueur.
        'price': draft.estimate?.priceDh ?? draft.price,
        'type': draft.type.name,
        'latitude': draft.latitude,
        'longitude': draft.longitude,
        'departurePlace': draft.departurePlace?.toJson(),
        'arrivalPlace': draft.arrivalPlace?.toJson(),
        'vehiclePreference': draft.vehiclePreference.name,
        'rating': 0,
        'verified': verified,
        'punctuality': punctuality,
        'luggage': luggage,
        'driverGender': driverGender?.name,
        'suspended': false,
        'priceOverride': null,
        'bookings': <String, Object?>{},
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw TripFailure(_firebaseMessage(e));
    }
    return Trip(
      id: ref.id,
      ownerId: user,
      driver: name,
      draft: draft,
      remaining: draft.seats,
      verified: verified,
      punctuality: punctuality,
      luggage: luggage,
      driverGender: driverGender,
    );
  }

  @override
  Future<void> reserve(
    String id,
    String user,
    int seats, {
    List<Gender>? genders,
    VehiclePreference preference = VehiclePreference.mixed,
  }) async {
    final ref = _col.doc(id);
    try {
      // Transaction : la lecture des places et l'écriture sont atomiques,
      // deux étudiants ne peuvent pas prendre la dernière blassa.
      await _db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        if (!snap.exists) {
          throw const TripFailure('Ce trajet n’est plus disponible.');
        }
        final data = snap.data()!;
        final trip = _tripFrom(id, data);
        final bookings = _bookingsFrom(data['bookings']);
        if (trip.suspended || !trip.departure.isAfter(DateTime.now())) {
          throw const TripFailure('Ce trajet n’est plus disponible.');
        }
        if (trip.ownerId == user) {
          throw const TripFailure('Vous avez publié ce trajet.');
        }
        if ((bookings[user]?.seats ?? 0) > 0) {
          throw const TripFailure('Vous avez déjà réservé ce trajet.');
        }
        if (seats < 1 || seats > trip.remaining) {
          throw const TripFailure('Il ne reste pas assez de places.');
        }
        var active = trip.draft.vehiclePreference;
        if (active == VehiclePreference.mixed) {
          for (final b in bookings.values) {
            if (b.preference != VehiclePreference.mixed) {
              active = b.preference;
              break;
            }
          }
        }
        if (preference != VehiclePreference.mixed &&
            active != VehiclePreference.mixed &&
            preference != active) {
          throw const TripFailure(
            'Cette préférence ne correspond pas à celle du véhicule.',
          );
        }
        final effective = preference == VehiclePreference.mixed
            ? active
            : preference;
        if (genders != null && genders.length != seats) {
          throw const TripFailure('Indiquez le sexe de chaque passager.');
        }
        final passengers = genders ?? List<Gender?>.filled(seats, null);
        final occupants = [
          trip.driverGender,
          ...passengers,
          for (final b in bookings.values) ...b.genders,
        ];
        if (!occupants.every(effective.accepts)) {
          throw const TripFailure(
            'La composition du véhicule ne respecte pas la préférence choisie.',
          );
        }
        tx.update(ref, {
          'remaining': trip.remaining - seats,
          'bookings.$user': {
            'seats': seats,
            'genders': [for (final g in passengers) g?.name],
            'preference': preference.name,
          },
        });
      });
    } on FirebaseException catch (e) {
      throw TripFailure(_firebaseMessage(e));
    }
  }

  @override
  Future<void> cancel(String id, String user) async {
    final ref = _col.doc(id);
    try {
      await _db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        if (!snap.exists) return;
        final data = snap.data()!;
        final seats = _bookingsFrom(data['bookings'])[user]?.seats ?? 0;
        if (seats == 0) return;
        final departure = (data['departure'] as Timestamp).toDate();
        if (!departure.isAfter(DateTime.now())) {
          throw const TripFailure('Le trajet est déjà parti.');
        }
        tx.update(ref, {
          'remaining': (data['remaining'] as num).toInt() + seats,
          'bookings.$user': FieldValue.delete(),
        });
      });
    } on FirebaseException catch (e) {
      throw TripFailure(_firebaseMessage(e));
    }
  }

  @override
  Future<void> withdraw(String id, String user) async {
    final trip = _trips[id];
    if (trip == null) return;
    if (trip.ownerId != user || !trip.departure.isAfter(DateTime.now())) {
      throw const TripFailure('Ce trajet ne peut plus être retiré.');
    }
    await deleteTrip(id);
  }

  // ---------- administration ----------

  @override
  Future<void> setPriceOverride(String id, int? price) =>
      _admin(() => _col.doc(id).update({'priceOverride': price}));

  @override
  Future<void> setSuspended(String id, bool suspended) =>
      _admin(() => _col.doc(id).update({'suspended': suspended}));

  @override
  Future<void> deleteTrip(String id) => _admin(() => _col.doc(id).delete());

  @override
  Future<void> setTariff(double base, double perKm) => _admin(
    () => _db.collection('settings').doc('pricing').set({
      'base': base,
      'perKm': perKm,
    }),
  );

  Future<void> _admin(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseException catch (e) {
      throw TripFailure(_firebaseMessage(e));
    }
  }

  String _firebaseMessage(FirebaseException e) => switch (e.code) {
    'permission-denied' => 'Action non autorisée.',
    'unavailable' => 'Pas de connexion Internet.',
    _ => 'Erreur serveur (${e.code}).',
  };
}
