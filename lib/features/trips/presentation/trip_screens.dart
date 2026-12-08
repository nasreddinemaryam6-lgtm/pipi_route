import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/route_map_picker.dart';
import '../../../core/vehicle_preferences.dart';
import '../domain/trip.dart';

Future<bool> confirmAction(
  BuildContext context,
  String title,
  String body,
  String action,
) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Retour'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;
}

class TripDetailScreen extends StatefulWidget {
  const TripDetailScreen({
    super.key,
    required this.trip,
    required this.passengers,
    required this.booked,
    required this.isOwner,
    required this.onReserve,
    required this.accountGender,
    required this.vehiclePreference,
  });

  final Trip trip;
  final int passengers, booked;
  final bool isOwner;
  final Gender? accountGender;
  final VehiclePreference vehiclePreference;
  final Future<void> Function(List<Gender>, VehiclePreference) onReserve;

  @override
  State<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends State<TripDetailScreen> {
  bool _busy = false;

  Future<void> _open(Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // The system may have no app for this address.
    }
    if (mounted) _message('Impossible d’ouvrir ce lien sur cet appareil.');
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _reserve() async {
    final selection =
        await showDialog<
          ({List<Gender> genders, VehiclePreference preference})
        >(
          context: context,
          builder: (_) => _BookingDialog(
            passengers: widget.passengers,
            total: widget.passengers * widget.trip.price,
            accountGender: widget.accountGender,
            vehiclePreference: widget.vehiclePreference,
          ),
        );
    if (selection == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.onReserve(selection.genders, selection.preference);
      if (mounted) _message('Réservation confirmée !');
    } on TripFailure catch (error) {
      if (mounted) _message(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final theme = Theme.of(context);
    final phone = normalizePhone(trip.phone);
    final time = DateFormat('HH:mm', 'fr');
    final expired = !trip.departure.isAfter(DateTime.now());
    final allowed =
        !expired &&
        !widget.isOwner &&
        widget.booked == 0 &&
        trip.remaining >= widget.passengers;
    final label = widget.isOwner
        ? 'Votre trajet'
        : widget.booked > 0
        ? 'Réservation confirmée'
        : expired
        ? 'Trajet terminé'
        : trip.remaining < widget.passengers
        ? 'Places insuffisantes'
        : 'Réserver';
    final mapQuery = trip.latitude != null && trip.longitude != null
        ? '${trip.latitude},${trip.longitude}'
        : '${trip.meeting}, El Jadida, Maroc';
    return Scaffold(
      appBar: AppBar(title: const Text('Détail du trajet')),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${trip.price} DH / place',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                Expanded(
                  child: FilledButton(
                    onPressed: allowed && !_busy ? _reserve : null,
                    child: _busy
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(label),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                DateFormat('EEEE d MMMM', 'fr').format(trip.departure),
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Text(
                trip.type.label,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Hero(
                tag: 'trip-${trip.id}',
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        _TimelineStop(
                          time: time.format(trip.departure),
                          place: trip.origin,
                          end: false,
                        ),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: 65,
                            ),
                            child: Container(
                              width: 2,
                              height: 18,
                              color: theme.colorScheme.outlineVariant,
                            ),
                          ),
                        ),
                        _TimelineStop(
                          time: time.format(trip.arrival),
                          place: trip.destination,
                          end: true,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Semantics(
                  liveRegion: true,
                  child: AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 350),
                    child: Text(
                      trip.remaining == 1
                          ? '1 place restante'
                          : '${trip.remaining} places restantes',
                      key: ValueKey(trip.remaining),
                    ),
                  ),
                ),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          child: Text(
                            trip.driver.isEmpty
                                ? '?'
                                : String.fromCharCode(trip.driver.runes.first),
                          ),
                        ),
                        title: Text(trip.driver),
                        subtitle: Text(
                          trip.rating > 0
                              ? '★ ${trip.rating.toStringAsFixed(1)}'
                              : 'Nouveau profil',
                        ),
                        trailing: trip.verified
                            ? Tooltip(
                                message: 'Profil vérifié · données de démo',
                                child: Icon(
                                  Icons.verified_rounded,
                                  color: theme.colorScheme.primary,
                                ),
                              )
                            : null,
                      ),
                      Text(
                        trip.punctuality
                            ? 'Départ à l’heure'
                            : 'Horaire flexible',
                      ),
                      Text(
                        trip.luggage
                            ? 'Voyage avec un bagage'
                            : 'Voyage sans bagage',
                      ),
                      if (phone != null)
                        Wrap(
                          spacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _open(Uri(scheme: 'tel', path: phone)),
                              icon: const Icon(Icons.call_outlined),
                              label: const Text('Appeler'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _open(
                                Uri.https('wa.me', '/${phone.substring(1)}'),
                              ),
                              icon: const Icon(Icons.chat_outlined),
                              label: const Text('WhatsApp'),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                widget.vehiclePreference.label,
                style: theme.textTheme.titleSmall,
              ),
              if (trip.draft.estimate case final estimate?) ...[
                const SizedBox(height: 6),
                Text(
                  '${estimate.distanceKm.toStringAsFixed(1).replaceAll('.', ',')} km à vol d’oiseau',
                ),
                const SizedBox(height: 8),
                ElJadidaMap(
                  departure: trip.draft.departurePlace,
                  arrival: trip.draft.arrivalPlace,
                ),
              ],
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Point de ralliement',
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(trip.meeting),
                      TextButton.icon(
                        onPressed: () => _open(
                          Uri.https('www.google.com', '/maps/search/', {
                            'api': '1',
                            'query': mapQuery,
                          }),
                        ),
                        icon: const Icon(Icons.map_outlined),
                        label: const Text('Voir sur la carte'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookingDialog extends StatefulWidget {
  const _BookingDialog({
    required this.passengers,
    required this.total,
    required this.accountGender,
    required this.vehiclePreference,
  });

  final int passengers, total;
  final Gender? accountGender;
  final VehiclePreference vehiclePreference;

  @override
  State<_BookingDialog> createState() => _BookingDialogState();
}

class _BookingDialogState extends State<_BookingDialog> {
  late final _genders = List<Gender?>.filled(widget.passengers, null)
    ..[0] = widget.accountGender;
  late var _preference = widget.vehiclePreference;

  @override
  Widget build(BuildContext context) {
    final allowed = _genders.every(
      (gender) => gender != null && _preference.accepts(gender),
    );
    return AlertDialog(
      title: const Text('Confirmer la réservation'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${widget.passengers} place(s) · ${widget.total} DH au total'),
          const SizedBox(height: 12),
          DropdownButtonFormField<VehiclePreference>(
            initialValue: _preference,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Préférence de véhicule',
            ),
            items: [
              for (final preference in VehiclePreference.values)
                if (widget.vehiclePreference == VehiclePreference.mixed ||
                    preference == widget.vehiclePreference)
                  DropdownMenuItem(
                    value: preference,
                    child: Text(preference.label),
                  ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _preference = value);
            },
          ),
          for (var index = 0; index < _genders.length; index++) ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<Gender>(
              key: ValueKey('passenger-gender-$index'),
              initialValue: _genders[index],
              decoration: InputDecoration(
                labelText: index == 0
                    ? 'Votre sexe'
                    : 'Sexe du passager ${index + 1}',
              ),
              items: [
                for (final gender in Gender.values)
                  DropdownMenuItem(value: gender, child: Text(gender.label)),
              ],
              onChanged: index == 0 && widget.accountGender != null
                  ? null
                  : (value) => setState(() => _genders[index] = value),
            ),
          ],
          if (_genders.any(
            (gender) => gender != null && !_preference.accepts(gender),
          ))
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Chaque passager doit respecter la préférence de véhicule.',
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Retour'),
        ),
        FilledButton(
          onPressed: allowed
              ? () => Navigator.pop(context, (
                  genders: _genders.cast<Gender>().toList(),
                  preference: _preference,
                ))
              : null,
          child: const Text('Confirmer'),
        ),
      ],
    );
  }
}

class _TimelineStop extends StatelessWidget {
  const _TimelineStop({
    required this.time,
    required this.place,
    required this.end,
  });
  final String time, place;
  final bool end;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.zero,
      child: Row(
        children: [
          SizedBox(
            width: 54,
            child: Text(time, style: theme.textTheme.titleMedium),
          ),
          Icon(
            end ? Icons.location_on_outlined : Icons.radio_button_checked,
            color: theme.colorScheme.primary,
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(place, style: theme.textTheme.titleMedium)),
        ],
      ),
    );
  }
}

class MyTripsScreen extends StatelessWidget {
  const MyTripsScreen({
    super.key,
    required this.reserved,
    required this.published,
    required this.onOpen,
    required this.onCancel,
    required this.onWithdraw,
  });
  final List<Trip> reserved, published;
  final ValueChanged<Trip> onOpen;
  final Future<void> Function(Trip) onCancel, onWithdraw;

  Future<void> _cancel(BuildContext context, Trip trip, bool own) async {
    final confirmed = await confirmAction(
      context,
      own ? 'Retirer le trajet ?' : 'Annuler la réservation ?',
      own
          ? 'Les réservations liées seront également annulées.'
          : 'Les places seront de nouveau disponibles.',
      own ? 'Retirer' : 'Annuler la réservation',
    );
    if (!confirmed || !context.mounted) return;
    try {
      await (own ? onWithdraw(trip) : onCancel(trip));
    } on TripFailure catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  Widget _list(BuildContext context, List<Trip> trips, bool own) {
    if (trips.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                own
                    ? Icons.directions_car_outlined
                    : Icons.confirmation_number_outlined,
                size: 52,
              ),
              const SizedBox(height: 12),
              Text(
                own ? 'Aucun trajet publié' : 'Aucune réservation',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: trips.length,
      itemBuilder: (context, index) {
        final trip = trips[index];
        return Card(
          child: Column(
            children: [
              ListTile(
                onTap: () => onOpen(trip),
                leading: const Icon(Icons.route_outlined),
                title: Text('${trip.origin} → ${trip.destination}'),
                subtitle: Text(
                  DateFormat('d MMM · HH:mm', 'fr').format(trip.departure),
                ),
                trailing: const Icon(Icons.chevron_right),
              ),
              if (trip.departure.isAfter(DateTime.now()))
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: () => _cancel(context, trip, own),
                    child: Text(own ? 'Retirer le trajet' : 'Annuler'),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            tabs: [
              Tab(text: 'Réservés'),
              Tab(text: 'Publiés'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _list(context, reserved, false),
                _list(context, published, true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
