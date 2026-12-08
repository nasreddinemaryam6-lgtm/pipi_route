import 'package:material_ui/material_ui.dart';
import 'package:pipi_route/core/route_map_picker.dart';
import 'package:pipi_route/core/route_pricing.dart';
import 'package:pipi_route/core/vehicle_preferences.dart';
import 'package:pipi_route/features/trips/domain/trip.dart';

class PublishScreen extends StatefulWidget {
  const PublishScreen({required this.onPublish, super.key});

  final Future<void> Function(TripDraft draft) onPublish;

  @override
  State<PublishScreen> createState() => _PublishScreenState();
}

class _PublishScreenState extends State<PublishScreen> {
  final _form = GlobalKey<FormState>();
  final _scroll = ScrollController();
  final _origin = TextEditingController();
  final _destination = TextEditingController();
  final _meeting = TextEditingController();
  final _seats = TextEditingController(text: '3');
  final _phone = TextEditingController();

  RideType _type = RideType.carpool;
  VehiclePreference _vehiclePreference = VehiclePreference.mixed;
  RoutePlace? _departurePlace;
  RoutePlace? _arrivalPlace;
  DateTime? _date;
  TimeOfDay? _departure;
  TimeOfDay? _arrival;
  int _step = 0;
  bool _isMovingForward = true;
  bool _isPublishing = false;
  String? _error;

  @override
  void dispose() {
    _scroll.dispose();
    _origin.dispose();
    _destination.dispose();
    _meeting.dispose();
    _seats.dispose();
    _phone.dispose();
    super.dispose();
  }

  DateTime _combine(DateTime date, TimeOfDay time) {
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  TripDraft _makeDraft() {
    return TripDraft(
      origin: _origin.text.trim(),
      destination: _destination.text.trim(),
      departure: _combine(_date!, _departure!),
      arrival: _combine(_date!, _arrival!),
      seats: int.parse(_seats.text.trim()),
      price: estimateRoute(_departurePlace!, _arrivalPlace!).priceDh,
      meeting: _meeting.text.trim(),
      type: _type,
      phone: _phone.text.trim(),
      departurePlace: _departurePlace,
      arrivalPlace: _arrivalPlace,
      vehiclePreference: _vehiclePreference,
    );
  }

  void _selectPlace(RoutePlace? place, {required bool isArrival}) {
    setState(() {
      if (isArrival) {
        _arrivalPlace = place;
      } else {
        _departurePlace = place;
      }
      _error = null;
    });
  }

  void _selectOnMap(RoutePlace place, {required bool isArrival}) {
    final controller = isArrival ? _destination : _origin;
    controller.text = place.label;
    _selectPlace(place, isArrival: isArrival);
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final date = await showDatePicker(
      context: context,
      initialDate: _date != null && !_date!.isBefore(today) ? _date : today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 366)),
    );
    if (date == null || !mounted) return;
    setState(() {
      _date = date;
      _error = null;
    });
  }

  Future<void> _pickTime({required bool isArrival}) async {
    final time = await showTimePicker(
      context: context,
      initialTime:
          (isArrival ? _arrival : _departure) ??
          TimeOfDay(hour: isArrival ? 8 : 7, minute: 30),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (time == null || !mounted) return;
    setState(() {
      if (isArrival) {
        _arrival = time;
      } else {
        _departure = time;
      }
      _error = null;
    });
  }

  void _goToStep(int step) {
    FocusScope.of(context).unfocus();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {
      _isMovingForward = step > _step;
      _step = step;
      _error = null;
    });
  }

  String? _validateSchedule() {
    final date = _date;
    final departure = _departure;
    final arrival = _arrival;
    if (date == null || departure == null || arrival == null) {
      return 'Sélectionnez la date, le départ et l’arrivée estimée.';
    }
    final departureDate = _combine(date, departure);
    if (!departureDate.isAfter(DateTime.now())) {
      return 'Choisissez une heure de départ dans le futur.';
    }
    if (!_combine(date, arrival).isAfter(departureDate)) {
      return 'L’arrivée estimée doit suivre le départ.';
    }
    return null;
  }

  Future<void> _continue() async {
    if (_step < 2 && _form.currentState?.validate() != true) return;

    if (_step == 0) {
      final departurePlace = _departurePlace;
      final arrivalPlace = _arrivalPlace;
      final String? error;
      if (departurePlace == null || arrivalPlace == null) {
        error = 'Sélectionnez les deux points sur la carte.';
      } else if (departurePlace.latitude == arrivalPlace.latitude &&
          departurePlace.longitude == arrivalPlace.longitude) {
        error = 'Choisissez deux points différents.';
      } else {
        error = _validateSchedule();
      }
      if (error != null) {
        setState(() => _error = error);
        return;
      }
    }
    if (_step < 2) {
      _goToStep(_step + 1);
      return;
    }

    final draft = _makeDraft();
    final error = draft.validate(DateTime.now());
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _isPublishing = true;
      _error = null;
    });
    try {
      await widget.onPublish(draft);
      if (!mounted) return;
      _origin.clear();
      _destination.clear();
      _meeting.clear();
      _phone.clear();
      _seats.text = '3';
      setState(() {
        _step = 0;
        _type = RideType.carpool;
        _vehiclePreference = VehiclePreference.mixed;
        _departurePlace = null;
        _arrivalPlace = null;
        _isMovingForward = true;
        _date = null;
        _departure = null;
        _arrival = null;
      });
      if (_scroll.hasClients) _scroll.jumpTo(0);
    } on TripFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } on Exception {
      if (mounted) {
        setState(() => _error = 'La publication a échoué. Réessayez.');
      }
    } finally {
      if (mounted) setState(() => _isPublishing = false);
    }
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Champ obligatoire.' : null;

  String? _number(String? value, {required int minimum}) {
    final number = int.tryParse(value?.trim() ?? '');
    if (number == null || number < minimum) {
      return 'Entrez un nombre entier d’au moins $minimum.';
    }
    return null;
  }

  String? _validPhone(String? value) => normalizePhone(value ?? '') == null
      ? 'Entrez un numéro marocain valide.'
      : null;

  Widget _textField(
    TextEditingController controller,
    String label,
    IconData icon, {
    String? hint,
    TextInputType? keyboardType,
    FormFieldValidator<String>? validator,
    ValueChanged<String>? onChanged,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: maxLines == 1
          ? TextInputAction.next
          : TextInputAction.newline,
      maxLines: maxLines,
      validator: validator ?? _required,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
      ),
    );
  }

  String _formatTime(TimeOfDay time) =>
      MaterialLocalizations.of(context)
          .formatTimeOfDay(time, alwaysUse24HourFormat: true);

  Widget _picker({
    required String label,
    required String? value,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(60),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Row(
        children: [
          Icon(icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.labelMedium),
                Text(value ?? 'Sélectionner'),
              ],
            ),
          ),
          const Icon(Icons.keyboard_arrow_down_rounded),
        ],
      ),
    );
  }

  Widget _routeForm() {
    final date = _date;
    final departure = _departure;
    final arrival = _arrival;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _textField(
          _origin,
          'Quartier de départ',
          Icons.trip_origin_rounded,
          hint: 'Ex. Gare d’El Jadida',
          onChanged: (value) =>
              _selectPlace(findRoutePlace(value), isArrival: false),
        ),
        const SizedBox(height: 14),
        _textField(
          _destination,
          'Campus ou école',
          Icons.school_outlined,
          hint: 'Ex. ENSA El Jadida',
          onChanged: (value) =>
              _selectPlace(findRoutePlace(value), isArrival: true),
        ),
        const SizedBox(height: 14),
        RouteMapPicker(
          departure: _departurePlace,
          arrival: _arrivalPlace,
          onDeparture: (place) => _selectOnMap(place, isArrival: false),
          onArrival: (place) => _selectOnMap(place, isArrival: true),
        ),
        if (_departurePlace != null && _arrivalPlace != null) ...[
          const SizedBox(height: 12),
          _priceEstimate(),
        ],
        const SizedBox(height: 18),
        _picker(
          label: 'Date du trajet',
          value: date == null
              ? null
              : MaterialLocalizations.of(context).formatFullDate(date),
          icon: Icons.calendar_today_outlined,
          onPressed: _pickDate,
        ),
        const SizedBox(height: 10),
        _picker(
          label: 'Heure de départ',
          value: departure == null ? null : _formatTime(departure),
          icon: Icons.schedule_rounded,
          onPressed: () => _pickTime(isArrival: false),
        ),
        const SizedBox(height: 10),
        _picker(
          label: 'Arrivée estimée',
          value: arrival == null ? null : _formatTime(arrival),
          icon: Icons.flag_outlined,
          onPressed: () => _pickTime(isArrival: true),
        ),
      ],
    );
  }

  Widget _priceEstimate() {
    final estimate = estimateRoute(_departurePlace!, _arrivalPlace!);
    final distance = estimate.distanceKm
        .toStringAsFixed(1)
        .replaceAll('.', ',');
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Icon(
          Icons.payments_outlined,
          color: colors.onSecondaryContainer,
        ),
        title: Text(
          '${estimate.priceDh} DH par personne',
          style: TextStyle(
            color: colors.onSecondaryContainer,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          '$distance km estimés',
          style: TextStyle(color: colors.onSecondaryContainer),
        ),
      ),
    );
  }

  Widget _detailsForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<RideType>(
          initialValue: _type,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Type de trajet',
            prefixIcon: Icon(Icons.directions_car_outlined),
          ),
          items: RideType.values.map((type) {
            return DropdownMenuItem(value: type, child: Text(type.label));
          }).toList(),
          onChanged: (value) {
            if (value != null) setState(() => _type = value);
          },
        ),
        const SizedBox(height: 14),
        _textField(
          _seats,
          'Places proposées (Blassa)',
          Icons.event_seat_outlined,
          keyboardType: TextInputType.number,
          validator: (value) => _number(value, minimum: 1),
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<VehiclePreference>(
          initialValue: _vehiclePreference,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Qui peut réserver ?',
            prefixIcon: Icon(Icons.group_outlined),
          ),
          items: VehiclePreference.values.map((preference) {
            return DropdownMenuItem(
              value: preference,
              child: Text(preference.label),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) setState(() => _vehiclePreference = value);
          },
        ),
        const SizedBox(height: 14),
        _priceEstimate(),
        const SizedBox(height: 14),
        _textField(
          _meeting,
          'Adresse ou point de rendez-vous',
          Icons.place_outlined,
          hint: 'Ex. Devant l’entrée principale',
          maxLines: 2,
        ),
        const SizedBox(height: 14),
        _textField(
          _phone,
          'Téléphone de contact',
          Icons.phone_outlined,
          hint: '06 00 00 00 00',
          keyboardType: TextInputType.phone,
          validator: _validPhone,
        ),
      ],
    );
  }

  Widget _recap() {
    final draft = _makeDraft();
    final labels = MaterialLocalizations.of(context);
    return Column(
      children: [
        _RecapRow(
          icon: Icons.alt_route_rounded,
          title: '${draft.origin} → ${draft.destination}',
          subtitle: '${draft.type.label} · ${_vehiclePreference.label}',
        ),
        _RecapRow(
          icon: Icons.schedule_rounded,
          title: labels.formatFullDate(draft.departure),
          subtitle: '${_formatTime(_departure!)} → ${_formatTime(_arrival!)}',
        ),
        _RecapRow(
          icon: Icons.event_seat_outlined,
          title: '${draft.seats} place${draft.seats == 1 ? '' : 's'}',
          subtitle: 'Places proposées',
        ),
        _priceEstimate(),
        _RecapRow(
          icon: Icons.place_outlined,
          title: 'Point de rendez-vous',
          subtitle: draft.meeting,
        ),
        _RecapRow(
          icon: Icons.phone_outlined,
          title: 'Téléphone de contact',
          subtitle: draft.phone,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    const titles = [
      'Votre itinéraire',
      'Les détails du trajet',
      'Récapitulatif',
    ];
    const descriptions = [
      'Indiquez où et quand vous partez.',
      'Précisez les places proposées et le lieu de rencontre.',
      'Vérifiez les informations avant de publier votre annonce.',
    ];

    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  controller: _scroll,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_step != 0)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton.icon(
                            onPressed: _isPublishing
                                ? null
                                : () => _goToStep(_step - 1),
                            icon: const Icon(Icons.arrow_back_rounded),
                            label: const Text('Étape précédente'),
                          ),
                        ),
                      Text(
                        'Publier un trajet',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Semantics(
                        label: 'Étape ${_step + 1} sur 3',
                        child: Row(
                          children: List.generate(
                            titles.length,
                            (index) => Expanded(
                              child: Padding(
                                padding: EdgeInsetsDirectional.only(
                                  end: index == titles.length - 1 ? 0 : 6,
                                ),
                                child: AnimatedContainer(
                                  duration: reduceMotion
                                      ? Duration.zero
                                      : const Duration(milliseconds: 200),
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: index <= _step
                                        ? colors.primary
                                        : colors.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      TweenAnimationBuilder<double>(
                        key: ValueKey(_step),
                        tween: Tween(begin: 0, end: 1),
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, child) => Opacity(
                          opacity: value,
                          child: Transform.translate(
                            offset: Offset(
                              (1 - value) * (_isMovingForward ? 18 : -18),
                              0,
                            ),
                            child: child,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              titles[_step],
                              style: theme.textTheme.titleLarge,
                            ),
                            const SizedBox(height: 4),
                            Text(descriptions[_step]),
                            const SizedBox(height: 18),
                            Form(
                              key: _form,
                              child: switch (_step) {
                                0 => _routeForm(),
                                1 => _detailsForm(),
                                _ => _recap(),
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_error case final error?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Semantics(
                      liveRegion: true,
                      child: Text(error, style: TextStyle(color: colors.error)),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: FilledButton(
                  onPressed: _isPublishing ? null : _continue,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: _isPublishing
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            semanticsLabel: 'Publication en cours',
                          ),
                        )
                      : Text(_step == 2 ? 'Publier le trajet' : 'Continuer'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecapRow extends StatelessWidget {
  const _RecapRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title),
      subtitle: Text(subtitle),
    );
  }
}
