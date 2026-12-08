import '../../../core/route_pricing.dart';
import '../../../core/vehicle_preferences.dart';
import '../domain/trip.dart';

abstract interface class TripRepository {
  Future<List<Trip>> search(TripQuery query);
  Trip? byId(String id);
  Future<void> reserve(
    String id,
    String user,
    int seats, {
    List<Gender>? genders,
    VehiclePreference preference = VehiclePreference.mixed,
  });
  VehiclePreference preferenceFor(String id);
  Future<void> cancel(String id, String user);
  Future<void> withdraw(String id, String user);
  Future<Trip> publish(
    TripDraft draft,
    String user,
    String name,
    bool verified, {
    bool punctuality = true,
    bool luggage = false,
    Gender? driverGender,
  });
  int bookedSeats(String id, String user);
  List<Trip> reservedBy(String user);
  List<Trip> publishedBy(String user);

  // Administration
  List<Trip> allTrips();
  Future<void> setPriceOverride(String id, int? price);
  Future<void> setSuspended(String id, bool suspended);
  Future<void> deleteTrip(String id);
  Future<void> setTariff(double base, double perKm);
}

class MemoryTripRepository implements TripRepository {
  MemoryTripRepository({
    DateTime Function()? clock,
    this.delay = const Duration(milliseconds: 320),
  }) : _clock = clock ?? DateTime.now {
    final now = _clock();
    final rows = [
      (
        0,
        3,
        'Salma',
        7,
        35,
        3,
        RideType.carpool,
        Gender.woman,
        VehiclePreference.mixed,
      ),
      (
        0,
        3,
        'Youssef',
        8,
        5,
        1,
        RideType.taxi,
        Gender.man,
        VehiclePreference.mixed,
      ),
      (
        1,
        4,
        'Imane',
        7,
        50,
        4,
        RideType.taxi,
        Gender.woman,
        VehiclePreference.womenOnly,
      ),
      (
        2,
        5,
        'Mehdi',
        8,
        10,
        2,
        RideType.carpool,
        Gender.man,
        VehiclePreference.menOnly,
      ),
      (
        6,
        3,
        'Aya',
        9,
        0,
        3,
        RideType.carpool,
        Gender.woman,
        VehiclePreference.mixed,
      ),
    ];
    for (var day = 0; day < 8; day++) {
      for (final (index, row) in rows.indexed) {
        final (
          fromIndex,
          toIndex,
          driver,
          hour,
          minute,
          seats,
          type,
          gender,
          preference,
        ) = row;
        final from = elJadidaPlaces[fromIndex];
        final to = elJadidaPlaces[toIndex];
        final departure = DateTime(
          now.year,
          now.month,
          now.day + day,
          hour,
          minute,
        );
        final id = 'demo-$day-$index';
        _trips[id] = Trip(
          id: id,
          ownerId: 'demo-owner-$index',
          driver: driver,
          draft: TripDraft(
            origin: from.label,
            destination: to.label,
            departure: departure,
            arrival: departure.add(const Duration(minutes: 30)),
            seats: seats,
            price: estimateRoute(from, to).priceDh,
            meeting: '${from.label}, El Jadida',
            latitude: from.latitude,
            longitude: from.longitude,
            departurePlace: from,
            arrivalPlace: to,
            vehiclePreference: preference,
            type: type,
            phone: '060000000${index + 1}',
          ),
          remaining: seats,
          rating: 4.6 + index * .08,
          verified: true,
          luggage: index.isEven,
          driverGender: gender,
        );
      }
    }
  }

  final DateTime Function() _clock;
  final Duration delay;
  final _trips = <String, Trip>{};
  final _bookings = <String, Map<String, _Booking>>{};
  int _nextId = 0;

  @override
  Future<List<Trip>> search(TripQuery query) async {
    await Future<void>.delayed(delay);
    final now = _clock();
    final origin = normalizePlaceLabel(query.origin);
    final destination = normalizePlaceLabel(query.destination);
    final date = query.date;
    bool matches(
      String label,
      String filter,
      RoutePlace? place,
      RoutePlace? point,
    ) {
      // Map selections match nearby stops, even when their addresses differ.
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
    for (final booking in _bookings[id]?.values ?? const <_Booking>[]) {
      if (booking.preference != VehiclePreference.mixed) {
        return booking.preference;
      }
    }
    return VehiclePreference.mixed;
  }

  @override
  Future<void> reserve(
    String id,
    String user,
    int seats, {
    List<Gender>? genders,
    VehiclePreference preference = VehiclePreference.mixed,
  }) async {
    await Future<void>.delayed(delay);
    final trip = _trips[id];
    if (trip == null || !trip.departure.isAfter(_clock())) {
      throw const TripFailure('Ce trajet n’est plus disponible.');
    }
    if (trip.ownerId == user) {
      throw const TripFailure('Vous avez publié ce trajet.');
    }
    if (bookedSeats(id, user) > 0) {
      throw const TripFailure('Vous avez déjà réservé ce trajet.');
    }
    if (seats < 1 || seats > trip.remaining) {
      throw const TripFailure('Il ne reste pas assez de places.');
    }
    final activePreference = preferenceFor(id);
    if (preference != VehiclePreference.mixed &&
        activePreference != VehiclePreference.mixed &&
        preference != activePreference) {
      throw const TripFailure(
        'Cette préférence ne correspond pas à celle du véhicule.',
      );
    }
    final effective = preference == VehiclePreference.mixed
        ? activePreference
        : preference;
    if (genders != null && genders.length != seats) {
      throw const TripFailure('Indiquez le sexe de chaque passager.');
    }
    final passengers = List<Gender?>.unmodifiable(
      genders ?? List<Gender?>.filled(seats, null),
    );
    final occupants = [
      trip.driverGender,
      ...passengers,
      for (final booking in _bookings[id]?.values ?? const <_Booking>[])
        ...booking.genders,
    ];
    if (!occupants.every(effective.accepts)) {
      throw const TripFailure(
        'La composition du véhicule ne respecte pas la préférence choisie.',
      );
    }
    // Validate and commit together, so concurrent requests cannot mix groups.
    (_bookings[id] ??= {})[user] = _Booking(seats, passengers, preference);
    _trips[id] = trip.withRemaining(trip.remaining - seats);
  }

  @override
  Future<void> cancel(String id, String user) async {
    await Future<void>.delayed(delay);
    final trip = _trips[id];
    if (trip == null || bookedSeats(id, user) == 0) return;
    if (!trip.departure.isAfter(_clock())) {
      throw const TripFailure('Le trajet est déjà parti.');
    }
    final seats = _bookings[id]!.remove(user)!.seats;
    _trips[id] = trip.withRemaining(trip.remaining + seats);
  }

  @override
  Future<void> withdraw(String id, String user) async {
    await Future<void>.delayed(delay);
    final trip = _trips[id];
    if (trip == null) return;
    if (trip.ownerId != user || !trip.departure.isAfter(_clock())) {
      throw const TripFailure('Ce trajet ne peut plus être retiré.');
    }
    _trips.remove(id);
    _bookings.remove(id);
  }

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
    await Future<void>.delayed(delay);
    final problem = draft.validate(_clock());
    if (problem != null) throw TripFailure(problem);
    if (!draft.vehiclePreference.accepts(driverGender)) {
      throw const TripFailure(
        'Le sexe du conducteur doit correspondre à la préférence du véhicule. Vérifiez votre profil.',
      );
    }
    final id = 'published-${++_nextId}';
    return _trips[id] = Trip(
      id: id,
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
  List<Trip> reservedBy(String user) =>
      _trips.values.where((trip) => bookedSeats(trip.id, user) > 0).toList();

  @override
  List<Trip> publishedBy(String user) =>
      _trips.values.where((trip) => trip.ownerId == user).toList();

  @override
  List<Trip> allTrips() => _trips.values.toList();

  @override
  Future<void> setPriceOverride(String id, int? price) async {
    final t = _trips[id];
    if (t == null) return;
    _trips[id] = Trip(
      id: t.id, ownerId: t.ownerId, driver: t.driver, draft: t.draft,
      remaining: t.remaining, rating: t.rating, verified: t.verified,
      punctuality: t.punctuality, luggage: t.luggage,
      driverGender: t.driverGender, priceOverride: price,
      suspended: t.suspended,
    );
  }

  @override
  Future<void> setSuspended(String id, bool suspended) async {
    final t = _trips[id];
    if (t == null) return;
    _trips[id] = Trip(
      id: t.id, ownerId: t.ownerId, driver: t.driver, draft: t.draft,
      remaining: t.remaining, rating: t.rating, verified: t.verified,
      punctuality: t.punctuality, luggage: t.luggage,
      driverGender: t.driverGender, priceOverride: t.priceOverride,
      suspended: suspended,
    );
  }

  @override
  Future<void> deleteTrip(String id) async {
    _trips.remove(id);
    _bookings.remove(id);
  }

  @override
  Future<void> setTariff(double base, double perKm) async {
    Tariff
       Tariff.base = base;
       Tariff.perKm = perKm;
  }
}

class _Booking {
  const _Booking(this.seats, this.genders, this.preference);
  final int seats;
  final List<Gender?> genders;
  final VehiclePreference preference;
}
