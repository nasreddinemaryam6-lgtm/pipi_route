import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipi_route/features/auth/data/auth_service.dart';
import 'package:pipi_route/features/trips/data/trip_repository.dart';
import 'package:pipi_route/main.dart';

void registerBookingFlow() {
  testWidgets('rechercher, réserver puis annuler un trajet', (tester) async {
    Future<void> settle() async {
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 5),
      );
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(MemoryAuthService()),
          tripRepositoryProvider.overrideWithValue(
            MemoryTripRepository(delay: Duration.zero),
          ),
        ],
        child: const PipiRouteApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await settle();
    await tester.tap(find.text('Passer'));
    await settle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'etudiant@demo.ma');
    await tester.enterText(fields.at(1), 'demopipi');
    FocusManager.instance.primaryFocus?.unfocus();
    await settle();
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Se connecter'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Se connecter'));
    await settle();
    final search = find.widgetWithText(FilledButton, 'Rechercher');
    await tester.ensureVisible(search);
    await tester.tap(search);
    await settle();
    final salma = find.text('Salma').first;
    await tester.ensureVisible(salma);
    await tester.tap(salma);
    await settle();
    await tester.tap(find.text('Réserver'));
    await settle();
    await tester.tap(find.text('Confirmer'));
    await settle();
    expect(
      find.widgetWithText(FilledButton, 'Réservation confirmée'),
      findsOneWidget,
    );
    expect(find.text('2 places restantes'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle();
    await tester.tap(find.byTooltip('Retour à la recherche'));
    await settle();
    await tester.tap(find.text('Mes trajets'));
    await settle();
    await tester.tap(find.text('Annuler'));
    await settle();
    await tester.tap(find.text('Annuler la réservation').last);
    await settle();
    expect(find.text('Aucune réservation'), findsOneWidget);
  });
}
