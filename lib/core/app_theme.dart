import 'package:material_ui/material_ui.dart';

import 'moroccan_decor.dart';

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(seedColor: fesBlue, brightness: brightness).copyWith(
        primary: dark ? const Color(0xffb8ccff) : fesBlue,
        secondary: dark ? const Color(0xff85dbbc) : zelligeGreen,
        tertiary: dark ? zelligeOchre : const Color(0xff9c352b),
        surface: dark ? const Color(0xff141d2d) : const Color(0xfffff8ed),
        surfaceContainerLowest: dark
            ? const Color(0xff101827)
            : const Color(0xfffffcf6),
        surfaceContainer: dark
            ? const Color(0xff1c2941)
            : const Color(0xfff3e9d8),
        onSurface: dark ? const Color(0xfff6ecdc) : fesIndigo,
      );
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: const _PipiPageTransition(),
      },
    ),
    fontFamily: "Plus Jakarta Sans",
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      centerTitle: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainer,
      indicatorColor: scheme.primaryContainer,
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: scheme.surfaceContainer,
      indicatorColor: scheme.primaryContainer,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainer,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(48, 50)),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
  );
}

// Animate the route layer without relaying out forms and lists per frame.
class _PipiPageTransition extends PageTransitionsBuilder {
  const _PipiPageTransition();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 360);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final progress = animation.drive(CurveTween(curve: Curves.easeInOutCubic));
    return FadeTransition(
      opacity: progress,
      child: SlideTransition(
        position: progress.drive(
          Tween(begin: const Offset(0, .025), end: Offset.zero),
        ),
        child: child,
      ),
    );
  }
}
