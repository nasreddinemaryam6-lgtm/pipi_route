import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipi_route/core/vehicle_preferences.dart';
import 'package:pipi_route/features/auth/presentation/welcome_screens.dart';
import 'package:pipi_route/features/profile/presentation/profile_screen.dart';

void main() {
  testWidgets('onboarding advances through three slides', (tester) async {
    var complete = false;
    await tester.pumpWidget(
      MaterialApp(home: OnboardingScreen(onDone: () => complete = true)),
    );
    expect(find.text('Le campus est sur ta route'), findsOneWidget);
    await tester.tap(find.text('Suivant'));
    await tester.pumpAndSettle();
    expect(find.text('Une blassa pour toi'), findsOneWidget);
    await tester.tap(find.text('Suivant'));
    await tester.pumpAndSettle();
    expect(find.text('Le trajet commence ici'), findsOneWidget);
    await tester.tap(find.text('Commencer'));
    expect(complete, isTrue);
  });

  testWidgets('mock sign-in validates fields and normalizes the e-mail', (
    tester,
  ) async {
    (String, String, bool, Gender?)? signedIn;
    await tester.pumpWidget(
      MaterialApp(
        home: AuthScreen(
          onSignedIn: (name, email, _, isRegistration, gender) async =>
              signedIn = (name, email, isRegistration, gender),
        ),
      ),
    );
    await tester.tap(find.text('Se connecter'));
    await tester.pump();
    expect(find.text('Saisis une adresse e-mail valide.'), findsOneWidget);
    expect(signedIn, isNull);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'SALMA@example.com');
    await tester.enterText(fields.at(1), 'blassa');
    await tester.tap(find.text('Se connecter'));
    expect(signedIn, ('salma', 'salma@example.com', false, null));
  });

  testWidgets('registration requires a gender selection', (tester) async {
    Gender? chosen;
    await tester.pumpWidget(
      MaterialApp(
        home: AuthScreen(onSignedIn: (_, _, _, _, gender) async => chosen = gender),
      ),
    );
    await tester.tap(find.text('Créer un profil étudiant'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Salma');
    await tester.enterText(fields.at(1), 'salma@example.com');
    await tester.enterText(fields.at(2), 'blassa');

    final submit = find.text('Créer mon profil');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Sélectionne une option.'), findsOneWidget);
    expect(chosen, isNull);

    final dropdown = find.byType(DropdownButton<Gender>);
    await tester.ensureVisible(dropdown);
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text(Gender.woman.label).last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    expect(chosen, Gender.woman);
  });

  testWidgets('profile editor updates fields and preserves verification', (
    tester,
  ) async {
    StudentProfile? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: ProfileScreen(
          profile: const StudentProfile(
            name: 'Salma',
            email: 'salma@example.com',
            verified: true,
          ),
          onSave: (profile) => saved = profile,
          onSignOut: () {},
          themeMode: ThemeMode.system,
          onThemeChanged: (_) {},
        ),
      ),
    );
    expect(find.text('Profil vérifié'), findsOneWidget);
    await tester.tap(find.text('Modifier mon profil'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(1), 'Informatique');
    await tester.enterText(fields.at(2), '2e année');
    final dropdown = find.byType(DropdownButton<Gender>);
    await tester.ensureVisible(dropdown);
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text(Gender.woman.label).last);
    await tester.pumpAndSettle();
    final save = find.text('Enregistrer');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(saved?.field, 'Informatique');
    expect(saved?.year, '2e année');
    expect(saved?.verified, isTrue);
    expect(saved?.gender, Gender.woman);
  });
}
