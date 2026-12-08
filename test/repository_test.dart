import 'package:flutter_test/flutter_test.dart';
import 'package:pipi_route/core/route_pricing.dart';
import 'package:pipi_route/core/vehicle_preferences.dart';
import 'package:pipi_route/features/trips/data/trip_repository.dart';
import 'package:pipi_route/features/trips/domain/trip.dart';

void main() {
  late MemoryTripRepository repository;
  final now = DateTime(2026, 11, 24);

  setUp(() {
    repository = MemoryTripRepository(clock: () => now, delay: Duration.zero);
  });

  test('la dernière place est attribuée une seule fois', () async {
    final trip = (await repository.search(const TripQuery()))
        .firstWhere((trip) => trip.remaining == 1);
    final claims = await Future.wait(
      ['alice', 'bilal'].map((user) async {
        try {
          await repository.reserve(trip.id, user, 1);
          return user;
        } on TripFailure {
          return null;
        }
      }),
    );
    expect(claims.whereType<String>(), hasLength(1));
    expect(repository.byId(trip.id)!.remaining, 0);
    await expectLater(
      repository.reserve(trip.id, claims.whereType<String>().single, 1),
      throwsA(isA<TripFailure>()),
    );
  });

  test('annuler deux fois ne restitue qu’une place', () async {
    final trip = (await repository.search(const TripQuery())).first;
    await repository.reserve(trip.id, 'alice', 1);
    await repository.cancel(trip.id, 'alice');
    await repository.cancel(trip.id, 'alice');
    expect(repository.byId(trip.id)!.remaining, trip.remaining);
  });

  test('recherche normalisée et tri par prix', () async {
    final trips = await repository.search(
      const TripQuery(
        origin: 'PLATEAU',
        classStart: 450,
        classEnd: 540,
        sort: TripSort.price,
      ),
    );
    expect(trips, isNotEmpty);
    expect(trips.every((trip) => trip.origin == 'Plateau'), isTrue);
    expect(
      trips.map((trip) => trip.price).toList(),
      orderedEquals(trips.map((trip) => trip.price).toList()..sort()),
    );
  });

  test(
    'une réservation femmes uniquement bloque les groupes incompatibles',
    () async {
      final trip = (await repository.search(const TripQuery())).first;
      await repository.reserve(
        trip.id,
        'alice',
        1,
        genders: [Gender.woman],
        preference: VehiclePreference.womenOnly,
      );
      expect(repository.preferenceFor(trip.id), VehiclePreference.womenOnly);
      await expectLater(
        repository.reserve(
          trip.id,
          'bill',
          2,
          genders: [Gender.woman, Gender.man],
        ),
        throwsA(isA<TripFailure>()),
      );
      expect(repository.byId(trip.id)!.remaining, 2);
      await repository.cancel(trip.id, 'alice');
      expect(repository.preferenceFor(trip.id), VehiclePreference.mixed);
      await repository.reserve(trip.id, 'bill', 1, genders: [Gender.man]);
      await expectLater(
        repository.reserve(
          trip.id,
          'alice',
          1,
          genders: [Gender.woman],
          preference: VehiclePreference.womenOnly,
        ),
        throwsA(isA<TripFailure>()),
      );
    },
  );

  test(
    'un véhicule hommes uniquement contrôle le sexe de chaque passager',
    () async {
      final trip = (await repository.search(const TripQuery())).firstWhere(
        (trip) => trip.draft.vehiclePreference == VehiclePreference.menOnly,
      );
      await expectLater(
        repository.reserve(trip.id, 'alice', 1, genders: [Gender.woman]),
        throwsA(isA<TripFailure>()),
      );
      await repository.reserve(
        trip.id,
        'bill',
        2,
        genders: [Gender.man, Gender.man],
      );
      expect(repository.byId(trip.id)!.remaining, 0);
    },
  );

  test('distance de référence et tarif arrondi par place', () {
    final estimate = estimateRoute(
      const RoutePlace('A', 0, 0),
      const RoutePlace('B', 0, 0.01),
    );
    expect(estimate.distanceKm, closeTo(1.112, 0.002));
    expect(estimate.priceDh, 7);
  });

  test(
    'publication : refuse une date passée, zéro place ou un prix négatif',
    () {
      for (final (day, seats, price) in [
        (23, 1, 10),
        (25, 0, 10),
        (25, 1, -1),
      ]) {
        final draft = TripDraft(
          origin: 'Plateau',
          destination: 'ENSA El Jadida',
          departure: DateTime(2026, 11, day, 8),
          arrival: DateTime(2026, 11, day, 9),
          seats: seats,
          price: price,
          meeting: 'Gare',
          type: RideType.taxi,
          phone: '0612345678',
        );
        expect(draft.validate(now), isNotNull);
      }
    },
  );
}
