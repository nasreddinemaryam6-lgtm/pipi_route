import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pipi_route/core/moroccan_decor.dart';
import 'package:pipi_route/core/route_map_picker.dart';
import 'package:pipi_route/core/route_pricing.dart';
import 'package:pipi_route/features/trips/domain/trip.dart';

const _contentWidth = 880.0;
const _gutter = 20.0;
const _corner = 24.0;

String _hour(DateTime value) => DateFormat('HH:mm').format(value);
String _day(BuildContext context, DateTime value) =>
    MaterialLocalizations.of(context).formatMediumDate(value);

const _popular = [
  (origin: 'Plateau', destination: 'Faculté des Sciences d’El Jadida'),
  (origin: 'Hay Salam', destination: 'ENCG El Jadida'),
  (origin: 'Cité Portugaise', destination: 'ENSA El Jadida'),
];

typedef _MapSelection = ({RoutePlace? departure, RoutePlace? arrival});

class HomeScreen extends StatefulWidget {
  const HomeScreen({required this.onSearch, super.key});

  final ValueChanged<TripQuery> onSearch;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _origin = TextEditingController();
  final _destination = TextEditingController();
  DateTime? _date;
  RoutePlace? _mapDeparture;
  RoutePlace? _mapArrival;
  int _passengers = 1;

  @override
  void dispose() {
    _origin.dispose();
    _destination.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final date = await showDatePicker(
      context: context,
      initialDate: _date != null && !_date!.isBefore(today) ? _date : today,
      firstDate: today,
      lastDate: DateTime(today.year + 2, today.month, today.day),
      helpText: 'Choisir la date de départ',
    );
    if (date != null && mounted) setState(() => _date = date);
  }

  Future<void> _selectPassengers() async {
    final result = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => _PassengerSheet(initial: _passengers),
    );
    if (result != null && mounted) setState(() => _passengers = result);
  }

  Future<void> _showRouteMap() async {
    FocusScope.of(context).unfocus();
    final selection = await showModalBottomSheet<_MapSelection>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 680),
      builder: (context) => _SearchMapSheet(
        departure: _mapDeparture?.label == _origin.text.trim()
            ? _mapDeparture
            : findRoutePlace(_origin.text),
        arrival: _mapArrival?.label == _destination.text.trim()
            ? _mapArrival
            : findRoutePlace(_destination.text),
      ),
    );
    if (!mounted || selection == null) return;
    _mapDeparture = selection.departure;
    _mapArrival = selection.arrival;
    if (_mapDeparture case final departure?) _origin.text = departure.label;
    if (_mapArrival case final arrival?) _destination.text = arrival.label;
  }

  void _search({String? origin, String? destination}) {
    FocusScope.of(context).unfocus();
    widget.onSearch(
      TripQuery(
        origin: origin ?? _origin.text.trim(),
        destination: destination ?? _destination.text.trim(),
        date: _date,
        departurePlace:
            origin == null && _mapDeparture?.label == _origin.text.trim()
            ? _mapDeparture
            : null,
        arrivalPlace:
            destination == null &&
                _mapArrival?.label == _destination.text.trim()
            ? _mapArrival
            : null,
        passengers: _passengers,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final compact = MediaQuery.sizeOf(context).width < 720;
    final tagline = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'مرحبا بك في بلاصة',
          style: TextStyle(
            color: zelligeOchre,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Voyagez ensemble,\néconomisez ensemble',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w900,
            color: Colors.white,
            height: 1.13,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Votre trajet du quartier au campus à El Jadida.',
          style: TextStyle(color: Color(0xFFF9E9CA)),
        ),
      ],
    );
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(
            child: Stack(
              children: [
                PositionedDirectional(
                  start: 0,
                  end: 0,
                  top: 0,
                  height:
                      (compact ? 224 : 142) +
                      MediaQuery.textScalerOf(context).scale(160),
                  child: const _HeroBackground(),
                ),
                _Content(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: compact ? 24 : 20),
                      const Row(
                        children: [
                          Icon(Icons.route_rounded, color: zelligeOchre),
                          SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Pipi Route',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: compact ? 22 : 12),
                      if (compact) ...[
                        tagline,
                        const SizedBox(height: 10),
                        const TaxiStickers(),
                        const SizedBox(height: 16),
                      ] else ...[
                        Row(
                          children: [
                            Expanded(child: tagline),
                            const SizedBox(width: 12),
                            const SizedBox(width: 260, child: TaxiStickers()),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      _EntranceMotion(
                        child: _SearchCard(
                          origin: _origin,
                          destination: _destination,
                          date: _date,
                          passengers: _passengers,
                          onDate: _selectDate,
                          onPassengers: _selectPassengers,
                          onMap: _showRouteMap,
                          onSearch: _search,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: _Content(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 30),
                  const _SectionTitle('Trajets populaires'),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 660;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        children: [
                          for (final route in _popular)
                            SizedBox(
                              width: wide
                                  ? (constraints.maxWidth - 24) / 3
                                  : constraints.maxWidth,
                              child: _PopularRoute(
                                origin: route.origin,
                                destination: route.destination,
                                onTap: () => _search(
                                  origin: route.origin,
                                  destination: route.destination,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 32),
                  const _SectionTitle('Voyagez l’esprit tranquille'),
                  const SizedBox(height: 12),
                  const _Benefits(),
                  const SizedBox(height: 32),
                  const _SectionTitle('Questions fréquentes'),
                  const SizedBox(height: 8),
                  const _Faq(),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _contentWidth),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _gutter),
        child: child,
      ),
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      title,
      style: Theme.of(context).textTheme.titleLarge
          ?.copyWith(fontWeight: FontWeight.w800),
    ),
  );
}

class _HeroBackground extends StatelessWidget {
  const _HeroBackground();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
        colors: [fesIndigo, fesBlue],
      ),
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
    ),
    child: ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
      child: const ZelligePattern(muted: true),
    ),
  );
}

class _SearchMapSheet extends StatefulWidget {
  const _SearchMapSheet({required this.departure, required this.arrival});

  final RoutePlace? departure;
  final RoutePlace? arrival;

  @override
  State<_SearchMapSheet> createState() => _SearchMapSheetState();
}

class _SearchMapSheetState extends State<_SearchMapSheet> {
  late RoutePlace? _departure = widget.departure;
  late RoutePlace? _arrival = widget.arrival;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SectionTitle('Votre trajet sur la carte'),
          const SizedBox(height: 14),
          RouteMapPicker(
            departure: _departure,
            arrival: _arrival,
            onDeparture: (place) => setState(() => _departure = place),
            onArrival: (place) => setState(() => _arrival = place),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _departure == null && _arrival == null
                ? null
                : () => Navigator.of(context).pop<_MapSelection>((
                    departure: _departure,
                    arrival: _arrival,
                  )),
            child: const Text('Utiliser ces lieux'),
          ),
        ],
      ),
    ),
  );
}

class _EntranceMotion extends StatelessWidget {
  const _EntranceMotion({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, progress, child) => Opacity(
        opacity: progress,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - progress)),
          child: child,
        ),
      ),
    );
  }
}

class _SearchCard extends StatelessWidget {
  const _SearchCard({
    required this.origin,
    required this.destination,
    required this.date,
    required this.passengers,
    required this.onDate,
    required this.onPassengers,
    required this.onMap,
    required this.onSearch,
  });

  final TextEditingController origin;
  final TextEditingController destination;
  final DateTime? date;
  final int passengers;
  final VoidCallback onDate;
  final VoidCallback onPassengers;
  final VoidCallback onMap;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      elevation: 5,
      shadowColor: const Color(0x30004B5F),
      borderRadius: BorderRadius.circular(_corner),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SearchInput(
              controller: origin,
              label: 'De',
              hint: 'Quartier de départ',
              icon: Icons.my_location_rounded,
            ),
            const Divider(height: 1, indent: 52),
            _SearchInput(
              controller: destination,
              label: 'Vers',
              hint: 'Campus ou école',
              icon: Icons.school_outlined,
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: onMap,
                icon: const Icon(Icons.map_outlined, size: 20),
                label: const Text('Choisir sur la carte'),
              ),
            ),
            const Divider(height: 1),
            LayoutBuilder(
              builder: (context, constraints) {
                final dateField = _SearchOption(
                  icon: Icons.calendar_today_outlined,
                  label: 'Date',
                  value: date == null
                      ? 'Toutes les dates'
                      : _day(context, date!),
                  onTap: onDate,
                );
                final passengerField = _SearchOption(
                  icon: Icons.person_outline_rounded,
                  label: 'Passagers',
                  value: passengers == 1
                      ? '1 passager'
                      : '$passengers passagers',
                  onTap: onPassengers,
                );
                if (constraints.maxWidth < 300 ||
                    MediaQuery.textScalerOf(context).scale(16) > 22) {
                  return Column(children: [dateField, passengerField]);
                }
                return Row(
                  children: [
                    Expanded(child: dateField),
                    SizedBox(
                      height: 34,
                      child: VerticalDivider(
                        width: 1,
                        color: colors.outlineVariant,
                      ),
                    ),
                    Expanded(child: passengerField),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: onSearch,
              icon: const Icon(Icons.search_rounded),
              label: const Text('Rechercher'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchInput extends StatelessWidget {
  const _SearchInput({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TextField(
      controller: controller,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        prefixIcon: Icon(icon, color: colors.primary),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: colors.primary, width: 2),
        ),
        filled: false,
      ),
    );
  }
}

class _SearchOption extends StatelessWidget {
  const _SearchOption({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
    minLeadingWidth: 20,
    leading: Icon(icon, color: Theme.of(context).colorScheme.primary, size: 20),
    title: Text(label, style: Theme.of(context).textTheme.labelSmall),
    subtitle: Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
    onTap: onTap,
  );
}

class _PassengerSheet extends StatefulWidget {
  const _PassengerSheet({required this.initial});

  final int initial;

  @override
  State<_PassengerSheet> createState() => _PassengerSheetState();
}

class _PassengerSheetState extends State<_PassengerSheet> {
  late int _count = widget.initial;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle('Passagers'),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Semantics(
            liveRegion: true,
            child: Text(_count == 1 ? '1 passager' : '$_count passagers'),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Retirer un passager',
                onPressed: _count > 1 ? () => setState(() => _count--) : null,
                icon: const Icon(Icons.remove_circle_outline_rounded),
              ),
              IconButton(
                tooltip: 'Ajouter un passager',
                onPressed: _count < 6 ? () => setState(() => _count++) : null,
                icon: const Icon(Icons.add_circle_outline_rounded),
              ),
            ],
          ),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_count),
          child: const Text('Valider'),
        ),
      ],
    ),
  );
}

class _PopularRoute extends StatelessWidget {
  const _PopularRoute({
    required this.origin,
    required this.destination,
    required this.onTap,
  });

  final String origin;
  final String destination;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _Panel(
      child: ListTile(
        leading: _IconTile(icon: Icons.directions_rounded),
        title: Text(
          origin,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(destination),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: theme.colorScheme.primary,
        ),
        onTap: onTap,
      ),
    );
  }
}

class _Benefits extends StatelessWidget {
  const _Benefits();

  static const _items = [
    (
      Icons.explore_outlined,
      'Voyagez partout',
      'Trouvez un trajet vers votre campus.',
    ),
    (
      Icons.savings_outlined,
      'Petits prix',
      'Partagez les frais de déplacement.',
    ),
    (
      Icons.verified_outlined,
      'Profils vérifiés',
      'Repérez le badge sur la fiche du conducteur.',
    ),
  ];

  @override
  Widget build(BuildContext context) => _Panel(
    child: Column(
      children: [
        for (final (icon, title, description) in _items)
          ListTile(
            leading: _IconTile(icon: icon),
            title: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(description),
          ),
      ],
    ),
  );
}

class _Faq extends StatelessWidget {
  const _Faq();

  static const _items = [
    (
      'Qu’est-ce qu’une Blassa ?',
      'Une Blassa correspond à une place dans un trajet partagé.',
    ),
    (
      'Comment rejoindre mon conducteur ?',
      'Ouvrez le détail du trajet pour consulter le point de rendez-vous ou contacter le conducteur.',
    ),
    (
      'Puis-je annuler ma réservation ?',
      'Ouvrez l’onglet « Réservés » dans « Mes trajets » pour annuler votre réservation.',
    ),
  ];

  @override
  Widget build(BuildContext context) => _Panel(
    child: Column(
      children: [
        for (final (question, answer) in _items)
          ExpansionTile(
            title: Text(
              question,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            expandedAlignment: AlignmentDirectional.centerStart,
            children: [Text(answer)],
          ),
      ],
    ),
  );
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Padding(
        padding: const EdgeInsets.all(9),
        child: Icon(icon, size: 20, color: colors.onPrimaryContainer),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      clipBehavior: Clip.antiAlias,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: child,
    );
  }
}

class SearchResultsScreen extends StatefulWidget {
  const SearchResultsScreen({
    required this.query,
    required this.search,
    required this.onTrip,
    required this.onBack,
    this.revision = 0,
    super.key,
  });

  final TripQuery query;
  final Future<List<Trip>> Function(TripQuery) search;
  final ValueChanged<Trip> onTrip;
  final VoidCallback onBack;
  final int revision;

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  late TripQuery _query;
  late Future<List<Trip>> _results;

  @override
  void initState() {
    super.initState();
    _query = widget.query;
    _results = widget.search(_query);
  }

  @override
  void didUpdateWidget(covariant SearchResultsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query) {
      _query = widget.query;
      _results = widget.search(_query);
    } else if (oldWidget.revision != widget.revision ||
        oldWidget.search != widget.search) {
      _results = widget.search(_query);
    }
  }

  Future<void> _openFilters() async {
    final next = await showModalBottomSheet<TripQuery>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 680),
      builder: (context) => _FilterSheet(query: _query),
    );
    if (next != null && mounted) {
      setState(() {
        _query = next;
        _results = widget.search(_query);
      });
    }
  }

  void _retry() => setState(() => _results = widget.search(_query));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labels = [
      if (_query.origin.isNotEmpty) _query.origin,
      if (_query.destination.isNotEmpty) _query.destination,
      if (_query.date != null) _day(context, _query.date!),
      if (_query.type != null) _query.type!.label,
      if (_query.classStart != null || _query.classEnd != null)
        'Horaire de cours',
      if (_query.sort == TripSort.price) 'Prix croissant',
      if (_query.passengers > 1) '${_query.passengers} passagers',
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: _Content(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: widget.onBack,
                    tooltip: 'Retour à la recherche',
                    icon: const BackButtonIcon(),
                  ),
                  const SizedBox(width: 4),
                  const Expanded(child: _SectionTitle('Trajets disponibles')),
                ],
              ),
              SizedBox(
                height: 58,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.tune_rounded, size: 18),
                      label: const Text('Filtres'),
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      onPressed: _openFilters,
                    ),
                    for (final label in labels)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 8),
                        child: ActionChip(
                          label: Text(label),
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          onPressed: _openFilters,
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: FutureBuilder<List<Trip>>(
                  future: _results,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const _LoadingResults();
                    }
                    if (snapshot.hasError) {
                      return _ResultMessage(
                        icon: Icons.sync_problem_rounded,
                        title: 'Chargement interrompu',
                        detail:
                            'Les trajets sont temporairement indisponibles.',
                        action: 'Réessayer',
                        onAction: _retry,
                      );
                    }
                    final results = snapshot.data ?? const <Trip>[];
                    if (results.isEmpty) {
                      return _ResultMessage(
                        icon: Icons.search_off_rounded,
                        title: 'Aucun trajet pour cette recherche',
                        detail: 'Modifiez le quartier, la date ou vos filtres.',
                        action: 'Modifier les filtres',
                        onAction: _openFilters,
                      );
                    }
                    return _EntranceMotion(
                      child: ListView.separated(
                        padding: const EdgeInsets.only(top: 6, bottom: 24),
                        itemCount: results.length + 1,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            return Text(
                              results.length == 1
                                  ? '1 trajet'
                                  : '${results.length} trajets',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            );
                          }
                          final trip = results[index - 1];
                          return TripCard(
                            trip: trip,
                            onTap: () => widget.onTrip(trip),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.query});

  final TripQuery query;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late final _origin = TextEditingController(text: widget.query.origin);
  late final _destination = TextEditingController(
    text: widget.query.destination,
  );
  late RideType? _type = widget.query.type;
  late DateTime? _date = widget.query.date;
  late TripSort _sort = widget.query.sort;
  late int? _start = widget.query.classStart;
  late int? _end = widget.query.classEnd;
  bool _invalidTimes = false;

  @override
  void dispose() {
    _origin.dispose();
    _destination.dispose();
    super.dispose();
  }

  Future<void> _chooseTime({required bool start}) async {
    final current = (start ? _start : _end) ?? (start ? 8 * 60 : 10 * 60);
    final result = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
      helpText: start ? 'Début de la plage' : 'Fin de la plage',
    );
    if (result == null || !mounted) return;
    setState(() {
      final minutes = result.hour * 60 + result.minute;
      if (start) {
        _start = minutes;
      } else {
        _end = minutes;
      }
      _invalidTimes = false;
    });
  }

  Future<void> _chooseDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final result = await showDatePicker(
      context: context,
      initialDate: _date != null && !_date!.isBefore(today) ? _date : today,
      firstDate: today,
      lastDate: DateTime(today.year + 2, today.month, today.day),
      helpText: 'Choisir la date de départ',
    );
    if (result != null && mounted) setState(() => _date = result);
  }

  void _apply() {
    if (_start != null && _end != null && _start! > _end!) {
      setState(() => _invalidTimes = true);
      return;
    }
    Navigator.of(context).pop(
      TripQuery(
        origin: _origin.text.trim(),
        destination: _destination.text.trim(),
        date: _date,
        departurePlace: _origin.text.trim() == widget.query.origin
            ? widget.query.departurePlace
            : null,
        arrivalPlace: _destination.text.trim() == widget.query.destination
            ? widget.query.arrivalPlace
            : null,
        passengers: widget.query.passengers,
        classStart: _start,
        classEnd: _end,
        type: _type,
        sort: _sort,
      ),
    );
  }

  void _reset() {
    setState(() {
      _origin.clear();
      _destination.clear();
      _date = null;
      _type = null;
      _sort = TripSort.time;
      _start = null;
      _end = null;
      _invalidTimes = false;
    });
  }

  String _displayTime(int? time, String fallback) => time == null
      ? fallback
      : '${(time ~/ 60).toString().padLeft(2, '0')}:${(time % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _SectionTitle('Filtres et tri'),
            const SizedBox(height: 14),
            TextField(
              controller: _origin,
              decoration: const InputDecoration(
                labelText: 'Quartier de départ',
                prefixIcon: Icon(Icons.my_location_rounded),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _destination,
              decoration: const InputDecoration(
                labelText: 'Campus ou école',
                prefixIcon: Icon(Icons.school_outlined),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: _chooseDate,
                  icon: const Icon(Icons.event_outlined),
                  label: Text(
                    _date == null ? 'Toutes les dates' : _day(context, _date!),
                  ),
                ),
                if (_date != null)
                  IconButton(
                    tooltip: 'Effacer la date',
                    onPressed: () => setState(() => _date = null),
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Horaire de cours', style: theme.textTheme.titleMedium),
            Text('Heure d’arrivée souhaitée', style: theme.textTheme.bodySmall),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.schedule_rounded, size: 17),
                  label: Text(_displayTime(_start, 'Début')),
                  onPressed: () => _chooseTime(start: true),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.schedule_rounded, size: 17),
                  label: Text(_displayTime(_end, 'Fin')),
                  onPressed: () => _chooseTime(start: false),
                ),
              ],
            ),
            if (_invalidTimes)
              Text(
                'Choisissez une heure de fin égale ou postérieure au début.',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            const SizedBox(height: 12),
            Text('Type de trajet', style: theme.textTheme.titleMedium),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Tous'),
                  selected: _type == null,
                  onSelected: (_) => setState(() => _type = null),
                ),
                for (final type in RideType.values)
                  ChoiceChip(
                    label: Text(type.label),
                    selected: _type == type,
                    onSelected: (_) => setState(() => _type = type),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Trier par', style: theme.textTheme.titleMedium),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Heure de départ'),
                  selected: _sort == TripSort.time,
                  onSelected: (_) => setState(() => _sort = TripSort.time),
                ),
                ChoiceChip(
                  label: const Text('Prix croissant'),
                  selected: _sort == TripSort.price,
                  onSelected: (_) => setState(() => _sort = TripSort.price),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _apply,
              child: const Text('Afficher les trajets'),
            ),
            TextButton(onPressed: _reset, child: const Text('Réinitialiser')),
          ],
        ),
      ),
    );
  }
}

class _LoadingResults extends StatelessWidget {
  const _LoadingResults();

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: 'Chargement des trajets',
    child: ExcludeSemantics(
      child: ListView.separated(
        padding: const EdgeInsets.only(top: 10),
        itemCount: 3,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) => const _Panel(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SkeletonLine(width: 160),
                SizedBox(height: 12),
                _SkeletonLine(width: 218),
                SizedBox(height: 20),
                _SkeletonLine(width: 105),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _SkeletonLine extends StatelessWidget {
  const _SkeletonLine({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: 12,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(8),
    ),
  );
}

class _ResultMessage extends StatelessWidget {
  const _ResultMessage({
    required this.icon,
    required this.title,
    required this.detail,
    required this.action,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String detail;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: bounds.maxHeight),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _IconTile(icon: icon),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(detail, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton.tonal(onPressed: onAction, child: Text(action)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class TripCard extends StatelessWidget {
  const TripCard({required this.trip, required this.onTap, super.key});

  final Trip trip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final available = trip.remaining > 0;
    final seatsLabel = switch (trip.remaining) {
      0 => 'Complet',
      1 => '1 Blassa',
      final count => '$count Blassa',
    };
    final driver = trip.driver.trim();
    final driverInitial = driver.isEmpty
        ? '?'
        : driver.characters.first.toUpperCase();
    return Hero(
      tag: 'trip-${trip.id}',
      child: _Panel(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      children: [
                        Icon(
                          trip.type == RideType.taxi
                              ? Icons.local_taxi_outlined
                              : Icons.directions_car_outlined,
                          size: 16,
                          color: colors.primary,
                        ),
                        Text(
                          '${trip.type.label} · ${_day(context, trip.departure)}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${trip.price} DH',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _TripStop(date: trip.departure, label: trip.origin),
                _TripStop(
                  date: trip.arrival,
                  label: trip.destination,
                  isEnd: true,
                ),
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  runSpacing: 10,
                  spacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: colors.primaryContainer,
                          foregroundColor: colors.onPrimaryContainer,
                          child: Text(driverInitial),
                        ),
                        Text(driver, style: theme.textTheme.labelLarge),
                        if (trip.verified)
                          Tooltip(
                            message: 'Profil vérifié',
                            child: Icon(
                              Icons.verified_rounded,
                              size: 15,
                              color: colors.primary,
                            ),
                          ),
                        const Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: Color(0xFFB87600),
                        ),
                        Text(
                          NumberFormat('0.0', 'fr').format(trip.rating),
                          style: theme.textTheme.labelMedium,
                        ),
                      ],
                    ),
                    Semantics(
                      label: available
                          ? trip.remaining == 1
                                ? '1 place restante'
                                : '${trip.remaining} places restantes'
                          : 'Trajet complet',
                      excludeSemantics: true,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: available
                              ? colors.secondaryContainer
                              : colors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          child: Text(
                            seatsLabel,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: available
                                  ? colors.onSecondaryContainer
                                  : colors.onSurfaceVariant,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TripStop extends StatelessWidget {
  const _TripStop({
    required this.date,
    required this.label,
    this.isEnd = false,
  });

  final DateTime date;
  final String label;
  final bool isEnd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 6, end: 10),
            child: Text(
              _hour(date),
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          SizedBox(
            width: 10,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned(
                  top: isEnd ? 0 : 14,
                  bottom: isEnd ? null : 0,
                  height: isEnd ? 14 : null,
                  left: 4,
                  width: 2,
                  child: ColoredBox(color: theme.colorScheme.primary),
                ),
                Positioned(
                  top: 9,
                  left: 0,
                  width: 10,
                  height: 10,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: isEnd
                          ? theme.colorScheme.primary
                          : theme.colorScheme.surface,
                      border: Border.all(
                        color: theme.colorScheme.primary,
                        width: 2,
                      ),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
