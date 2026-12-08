import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipi_route/core/route_map_picker.dart';
import 'package:pipi_route/core/route_pricing.dart';
import 'package:pipi_route/features/search/presentation/search_screens.dart';
import 'package:pipi_route/features/trips/domain/trip.dart';

void main() {
  testWidgets('La recherche reste utilisable à 360 dp avec texte agrandi', (
    tester,
  ) async {
    _smallPhone(tester);
    TripQuery? submitted;
    await tester.pumpWidget(
      _app(HomeScreen(onSearch: (query) => submitted = query)),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Plateau');
    await tester.enterText(
      find.byType(TextField).at(1),
      'Faculté des Sciences d’El Jadida',
    );
    await tester.pumpAndSettle();
    final search = find.widgetWithText(FilledButton, 'Rechercher');
    await tester.ensureVisible(search);
    await tester.pumpAndSettle();
    await tester.tap(search);
    await tester.pumpAndSettle();

    expect(submitted?.origin, 'Plateau');
    expect(submitted?.destination, 'Faculté des Sciences d’El Jadida');
    expect(tester.takeException(), isNull);
  });

  testWidgets('La carte sélectionne les lieux envoyés à la recherche', (
    tester,
  ) async {
    TripQuery? submitted;
    await tester.pumpWidget(
      _app(HomeScreen(onSearch: (query) => submitted = query), textScale: 1),
    );
    await tester.pumpAndSettle();

    final mapButton = find.text('Choisir sur la carte');
    await tester.ensureVisible(mapButton);
    await tester.pumpAndSettle();
    await tester.tap(mapButton);
    await tester.pumpAndSettle();
    final map = tester.widget<RouteMapPicker>(find.byType(RouteMapPicker));
    map.onDeparture(findRoutePlace('Plateau')!);
    map.onArrival(findRoutePlace('Faculté des Sciences d’El Jadida')!);
    await tester.pumpAndSettle();

    final usePoints = find.text('Utiliser ces lieux');
    await tester.ensureVisible(usePoints);
    await tester.pumpAndSettle();
    await tester.tap(usePoints);
    await tester.pumpAndSettle();

    final search = find.widgetWithText(FilledButton, 'Rechercher');
    await tester.ensureVisible(search);
    await tester.pumpAndSettle();
    await tester.tap(search);
    await tester.pumpAndSettle();

    expect(submitted?.origin, 'Plateau');
    expect(submitted?.destination, 'Faculté des Sciences d’El Jadida');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Le résultat et les filtres restent lisibles sur petit écran', (
    tester,
  ) async {
    _smallPhone(tester);
    final trip = Trip(
      id: 'sample',
      ownerId: 'salma',
      driver: 'Salma',
      draft: TripDraft(
        origin: 'Plateau',
        destination: 'Faculté des Sciences d’El Jadida',
        departure: DateTime(2026, 12, 1, 8),
        arrival: DateTime(2026, 12, 1, 8, 25),
        seats: 3,
        price: 15,
        meeting: 'Près de la poste',
        type: RideType.carpool,
        phone: '0612345678',
      ),
      remaining: 2,
      rating: 4.9,
    );
    TripQuery? lastQuery;
    await tester.pumpWidget(
      _app(
        SearchResultsScreen(
          query: const TripQuery(),
          search: (query) async {
            lastQuery = query;
            return [trip];
          },
          onTrip: (_) {},
          onBack: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Faculté des Sciences d’El Jadida'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.widgetWithText(ActionChip, 'Filtres'));
    await tester.pumpAndSettle();
    final price = find.widgetWithText(ChoiceChip, 'Prix croissant');
    await tester.ensureVisible(price);
    await tester.tap(price);
    final apply = find.widgetWithText(FilledButton, 'Afficher les trajets');
    await tester.ensureVisible(apply);
    await tester.tap(apply);
    await tester.pumpAndSettle();

    expect(lastQuery?.sort, TripSort.price);
    expect(tester.takeException(), isNull);
  });
}

void _smallPhone(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 800);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

Widget _app(Widget body, {double textScale = 1.7}) => MaterialApp(
  locale: const Locale('fr'),
  supportedLocales: const [Locale('fr')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: Scaffold(body: body),
);
