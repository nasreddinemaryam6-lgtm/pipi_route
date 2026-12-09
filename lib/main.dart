import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/app_theme.dart';
import 'core/moroccan_decor.dart';
import 'core/vehicle_preferences.dart';
import 'features/admin/presentation/admin_screen.dart';
import 'features/auth/data/auth_service.dart';
import 'features/auth/presentation/welcome_screens.dart';
import 'features/profile/presentation/profile_screen.dart';
import 'features/publish/presentation/publish_screen.dart';
import 'features/search/presentation/search_screens.dart';
import 'features/trips/data/firestore_trip_repository.dart';
import 'features/trips/data/trip_repository.dart';
import 'features/trips/domain/trip.dart';
import 'features/trips/presentation/trip_screens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: kIsWeb
        ? const FirebaseOptions(
            apiKey: 'AIzaSyCs5uSss-x-qh_fSP9-kmZepLnhn0t0usw',
            authDomain: 'pipi-route-5e1d2.firebaseapp.com',
            projectId: 'pipi-route-5e1d2',
            storageBucket: 'pipi-route-5e1d2.firebasestorage.app',
            messagingSenderId: '108852137538',
            appId: '1:108852137538:web:2ec7e4292c1bc7876b27db',
          )
        : null,
  );
  runApp(const ProviderScope(child: PipiRouteApp()));
}

final authServiceProvider = Provider<AuthService>(
  (ref) => FirebaseAuthService(),
);

/// Les trajets Firestore ne sont lisibles qu'une fois connecté : le dépôt est
/// donc recréé à chaque changement d'utilisateur.
final tripRepositoryProvider = Provider<TripRepository>((ref) {
  final uid = ref.watch(appStateProvider.select((s) => s.profile?.uid));
  if (uid == null) return MemoryTripRepository(delay: Duration.zero);
  final repository = FirestoreTripRepository(
    onChanged: () => ref.read(appStateProvider.notifier).refresh(),
  );
  ref.onDispose(repository.dispose);
  return repository;
});
final appStateProvider = NotifierProvider<AppState, AppSession>(AppState.new);

class AppSession {
  const AppSession({
    this.profile,
    this.theme = ThemeMode.system,
    this.revision = 0,
  });
  final StudentProfile? profile;
  final ThemeMode theme;
  final int revision;
  String get user =>
      profile!.uid.isNotEmpty ? profile!.uid : profile!.email.trim().toLowerCase();
  bool get isAdmin => profile?.isAdmin ?? false;
}

class AppState extends Notifier<AppSession> {
  AuthService get _auth => ref.read(authServiceProvider);

  @override
  AppSession build() => const AppSession();

  void _set(StudentProfile? profile) => state = AppSession(
    profile: profile,
    theme: state.theme,
    revision: state.revision,
  );

  /// Rouvre la session Firebase mémorisée sur l'appareil, s'il y en a une.
  Future<void> restore() async {
    final profile = await _auth.restore();
    if (profile != null) _set(profile);
  }

  Future<void> signIn(String email, String password) async =>
      _set(await _auth.signIn(email, password));

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required Gender gender,
  }) async => _set(
    await _auth.register(
      name: name,
      email: email,
      password: password,
      gender: gender,
    ),
  );

  void save(StudentProfile profile) {
    _set(profile);
    unawaited(_auth.saveProfile(profile).catchError((Object _) {}));
  }

  Future<void> signOut() async {
    _set(null);
    await _auth.signOut();
  }

  void theme(ThemeMode mode) => state = AppSession(
    profile: state.profile,
    theme: mode,
    revision: state.revision,
  );
  void refresh() => state = AppSession(
    profile: state.profile,
    theme: state.theme,
    revision: state.revision + 1,
  );
}

class PipiRouteApp extends ConsumerStatefulWidget {
  const PipiRouteApp({super.key});

  @override
  ConsumerState<PipiRouteApp> createState() => _PipiRouteAppState();
}

class _PipiRouteAppState extends ConsumerState<PipiRouteApp> {
  late final _router = GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final location = state.uri.path;
      if (const ['/', '/bienvenue', '/connexion'].contains(location)) {
        return null;
      }
      final session = ref.read(appStateProvider);
      if (session.profile == null) return '/connexion';
      if (location == '/admin' && !session.isAdmin) return '/rechercher';
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        name: 'splash',
        builder: (context, _) =>
            SplashScreen(
              onDone: () async {
                await ref.read(appStateProvider.notifier).restore();
                if (!context.mounted) return;
                final session = ref.read(appStateProvider);
                context.goNamed(
                  session.profile == null
                      ? 'onboarding'
                      : session.isAdmin
                      ? 'admin'
                      : 'home',
                );
              },
            ),
      ),
      GoRoute(
        path: '/bienvenue',
        name: 'onboarding',
        builder: (context, _) =>
            OnboardingScreen(onDone: () => context.goNamed('auth')),
      ),
      GoRoute(
        path: '/connexion',
        name: 'auth',
        builder: (context, _) => AuthScreen(
          onForgotPassword: ref.read(authServiceProvider).resetPassword,
          onSignedIn: (name, email, password, registration, gender) async {
            final actions = ref.read(appStateProvider.notifier);
            if (registration) {
              await actions.register(
                name: name,
                email: email,
                password: password,
                gender: gender!,
              );
            } else {
              await actions.signIn(email, password);
            }
            if (!context.mounted) return;
            context.goNamed(
              ref.read(appStateProvider).isAdmin ? 'admin' : 'home',
            );
          },
        ),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            _MainShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/admin',
            name: 'admin',
            builder: (context, _) => Consumer(
              builder: (context, ref, _) {
                final session = ref.watch(appStateProvider);
                if (!session.isAdmin) return const SizedBox.shrink();
                return AdminScreen(
                  repository: ref.watch(tripRepositoryProvider),
                  auth: ref.read(authServiceProvider),
                  onChanged: ref.read(appStateProvider.notifier).refresh,
                );
              },
            ),
          ),
          GoRoute(
            path: '/rechercher',
            name: 'home',
            builder: (context, _) => HomeScreen(
              onSearch: (query) => context.pushNamed('results', extra: query),
            ),
          ),
          GoRoute(
            path: '/publier',
            name: 'publish',
            builder: (context, _) => PublishScreen(
              onPublish: (draft) async {
                final session = ref.read(appStateProvider);
                final account = session.profile!;
                await ref
                    .read(tripRepositoryProvider)
                    .publish(
                      draft,
                      session.user,
                      account.name,
                      account.verified,
                      punctuality: account.punctuality,
                      luggage: account.luggage,
                      driverGender: account.gender,
                    );
                if (!context.mounted) return;
                ref.read(appStateProvider.notifier).refresh();
                context.goNamed('my-trips');
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Votre trajet est publié.')),
                );
              },
            ),
          ),
          GoRoute(
            path: '/mes-trajets',
            name: 'my-trips',
            builder: (context, _) => Consumer(
              builder: (context, ref, _) {
                final session = ref.watch(appStateProvider);
                if (session.profile == null) return const SizedBox.shrink();
                final repository = ref.watch(tripRepositoryProvider);
                return MyTripsScreen(
                  reserved: repository.reservedBy(session.user),
                  published: repository.publishedBy(session.user),
                  onOpen: (trip) => context.pushNamed(
                    'trip',
                    pathParameters: {'id': trip.id},
                  ),
                  onCancel: (trip) async {
                    await repository.cancel(trip.id, session.user);
                    if (context.mounted) {
                      ref.read(appStateProvider.notifier).refresh();
                    }
                  },
                  onWithdraw: (trip) async {
                    await repository.withdraw(trip.id, session.user);
                    if (context.mounted) {
                      ref.read(appStateProvider.notifier).refresh();
                    }
                  },
                );
              },
            ),
          ),
          GoRoute(
            path: '/profil',
            name: 'profile',
            builder: (context, _) => Consumer(
              builder: (context, ref, _) {
                final state = ref.watch(appStateProvider);
                if (state.profile == null) return const SizedBox.shrink();
                final actions = ref.read(appStateProvider.notifier);
                return ProfileScreen(
                  profile: state.profile!,
                  onSave: actions.save,
                  onSignOut: () {
                    unawaited(actions.signOut());
                    context.goNamed('auth');
                  },
                  themeMode: state.theme,
                  onThemeChanged: actions.theme,
                );
              },
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/resultats',
        name: 'results',
        builder: (context, state) {
          final query = state.extra is TripQuery
              ? state.extra! as TripQuery
              : const TripQuery();
          return Consumer(
            builder: (context, ref, _) {
              final revision = ref.watch(
                appStateProvider.select((state) => state.revision),
              );
              return SearchResultsScreen(
                revision: revision,
                query: query,
                search: ref.watch(tripRepositoryProvider).search,
                onTrip: (trip) => context.pushNamed(
                  'trip',
                  pathParameters: {'id': trip.id},
                  extra: query.passengers,
                ),
                onBack: () =>
                    context.canPop() ? context.pop() : context.goNamed('home'),
              );
            },
          );
        },
      ),
      GoRoute(
        path: '/trajet/:id',
        name: 'trip',
        builder: (context, state) => Consumer(
          builder: (context, ref, _) {
            final id = state.pathParameters['id']!;
            final passengers = state.extra is int ? state.extra! as int : 1;
            final session = ref.watch(appStateProvider);
            if (session.profile == null) return const SizedBox.shrink();
            final repository = ref.watch(tripRepositoryProvider);
            final trip = repository.byId(id);
            if (trip == null) {
              return Scaffold(
                appBar: AppBar(),
                body: const Center(child: Text('Trajet indisponible.')),
              );
            }
            return TripDetailScreen(
              trip: trip,
              passengers: passengers,
              booked: repository.bookedSeats(id, session.user),
              isOwner: trip.ownerId == session.user,
              accountGender: session.profile?.gender,
              vehiclePreference: repository.preferenceFor(id),
              onReserve: (genders, preference) async {
                await repository.reserve(
                  id,
                  session.user,
                  passengers,
                  genders: genders,
                  preference: preference,
                );
                if (context.mounted) {
                  ref.read(appStateProvider.notifier).refresh();
                }
              },
            );
          },
        ),
      ),
    ],
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(appStateProvider.select((state) => state.theme));
    return MaterialApp.router(
      title: 'Pipi Route',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: theme,
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: _router,
    );
  }
}

class _MainShell extends ConsumerWidget {
  const _MainShell({required this.location, required this.child});
  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(appStateProvider.select((s) => s.isAdmin));
    final routes = ['home', 'publish', 'my-trips', 'profile', if (isAdmin) 'admin'];
    final locations = [
      '/rechercher',
      '/publier',
      '/mes-trajets',
      '/profil',
      if (isAdmin) '/admin',
    ];
    final destinations = [
      const NavigationDestination(
        icon: Icon(Icons.search_rounded),
        label: 'Rechercher',
      ),
      const NavigationDestination(
        icon: Icon(Icons.add_circle_outline),
        label: 'Publier',
      ),
      const NavigationDestination(
        icon: Icon(Icons.confirmation_number_outlined),
        label: 'Mes trajets',
      ),
      const NavigationDestination(
        icon: Icon(Icons.person_outline),
        label: 'Profil',
      ),
      if (isAdmin)
        const NavigationDestination(
          icon: Icon(Icons.admin_panel_settings_outlined),
          label: 'Admin',
        ),
    ];
    final index = locations.indexOf(location).clamp(0, routes.length - 1);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final title = switch (index) {
      2 => 'Mes trajets',
      _ => null,
    };
    return Scaffold(
      appBar: title == null ? null : AppBar(title: Text(title)),
      body: wide
          ? Row(
              children: [
                Column(
                  children: [
                    const SizedBox(width: 112, child: ZelligeTrim()),
                    Expanded(
                      child: NavigationRail(
                        minWidth: 112,
                        selectedIndex: index,
                        onDestinationSelected: (value) =>
                            context.goNamed(routes[value]),
                        labelType: NavigationRailLabelType.all,
                        destinations: [
                          for (final item in destinations)
                            NavigationRailDestination(
                              icon: item.icon,
                              label: Text(item.label),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: child),
              ],
            )
          : child,
      bottomNavigationBar: wide
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ZelligeTrim(),
                NavigationBar(
                  selectedIndex: index,
                  onDestinationSelected: (value) =>
                      context.goNamed(routes[value]),
                  destinations: destinations,
                ),
              ],
            ),
    );
  }
}
