import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/moroccan_decor.dart';
import '../../../core/route_pricing.dart';
import '../../auth/data/auth_service.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../trips/data/trip_repository.dart';
import '../../trips/domain/trip.dart';

/// Espace administrateur : contrôle des trajets, des prix et des étudiants.
class AdminScreen extends StatelessWidget {
  const AdminScreen({
    required this.repository,
    required this.auth,
    required this.onChanged,
    super.key,
  });

  final TripRepository repository;
  final AuthService auth;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: SafeArea(
      bottom: false,
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: MoroccanHeader(
              title: 'Espace administrateur',
              subtitle: 'Contrôle des trajets, des prix et des étudiants',
            ),
          ),
          const TabBar(
            tabs: [
              Tab(text: 'Trajets'),
              Tab(text: 'Étudiants'),
              Tab(text: 'Tarifs'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _TripsTab(repository: repository, onChanged: onChanged),
                _UsersTab(auth: auth),
                _TariffTab(repository: repository, onChanged: onChanged),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

void _toast(BuildContext context, String text) => ScaffoldMessenger.of(
  context,
).showSnackBar(SnackBar(content: Text(text)));

class _TripsTab extends StatelessWidget {
  const _TripsTab({required this.repository, required this.onChanged});

  final TripRepository repository;
  final VoidCallback onChanged;

  Future<void> _run(BuildContext context, Future<void> Function() action) async {
    try {
      await action();
      onChanged();
    } on TripFailure catch (e) {
      if (context.mounted) _toast(context, e.message);
    }
  }

  Future<void> _editPrice(BuildContext context, Trip trip) async {
    final controller = TextEditingController(
      text: trip.priceOverride?.toString() ?? '',
    );
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Prix imposé par place'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Prix calculé à la publication : ${trip.draft.price} DH.'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Nouveau prix (DH)',
                helperText: 'Laisse vide pour revenir au prix calculé.',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null || !context.mounted) return;
    final price = int.tryParse(result);
    if (result.isNotEmpty && (price == null || price < 0)) {
      _toast(context, 'Prix invalide.');
      return;
    }
    await _run(context, () => repository.setPriceOverride(trip.id, price));
  }

  Future<void> _delete(BuildContext context, Trip trip) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer ce trajet ?'),
        content: Text(
          '${trip.origin} → ${trip.destination} sera supprimé définitivement, '
          'ainsi que ses réservations.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await _run(context, () => repository.deleteTrip(trip.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final trips = repository.allTrips();
    final format = DateFormat('EEE d MMM · HH:mm', 'fr');
    final active = trips.where((t) => !t.suspended).length;
    if (trips.isEmpty) {
      return const Center(child: Text('Aucun trajet publié.'));
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '${trips.length} trajets · $active actifs · '
          '${trips.length - active} suspendus',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        for (final trip in trips)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text('${trip.origin} → ${trip.destination}'),
              subtitle: Text(
                '${trip.driver} · ${format.format(trip.departure)}\n'
                '${trip.price} DH'
                '${trip.priceOverride != null ? ' (imposé)' : ''}'
                ' · ${trip.remaining}/${trip.seats} places'
                '${trip.suspended ? ' · SUSPENDU' : ''}',
              ),
              isThreeLine: true,
              trailing: PopupMenuButton<String>(
                tooltip: 'Actions administrateur',
                onSelected: (value) async {
                  switch (value) {
                    case 'price':
                      await _editPrice(context, trip);
                    case 'suspend':
                      await _run(
                        context,
                        () => repository.setSuspended(trip.id, !trip.suspended),
                      );
                    case 'delete':
                      await _delete(context, trip);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'price',
                    child: Text('Modifier le prix'),
                  ),
                  PopupMenuItem(
                    value: 'suspend',
                    child: Text(trip.suspended ? 'Réactiver' : 'Suspendre'),
                  ),
                  const PopupMenuItem(value: 'delete', child: Text('Supprimer')),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _UsersTab extends StatefulWidget {
  const _UsersTab({required this.auth});

  final AuthService auth;

  @override
  State<_UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<_UsersTab> {
  late Future<List<StudentProfile>> _users = widget.auth.allUsers();

  @override
  Widget build(BuildContext context) => FutureBuilder<List<StudentProfile>>(
    future: _users,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Center(child: Text('Impossible de charger les étudiants.'));
      }
      final users = snapshot.data;
      if (users == null) return const Center(child: CircularProgressIndicator());
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final user in users)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: SwitchListTile(
                title: Text(
                  user.isAdmin ? '${user.name} (admin)' : user.name,
                ),
                subtitle: Text(
                  '${user.email}\n'
                  '${user.field.isEmpty ? 'Filière non renseignée' : user.field}',
                ),
                isThreeLine: true,
                secondary: const Icon(Icons.verified_user_outlined),
                value: user.verified,
                onChanged: (value) async {
                  await widget.auth.setVerified(user.uid, value);
                  if (mounted) {
                    setState(() => _users = widget.auth.allUsers());
                  }
                },
              ),
            ),
        ],
      );
    },
  );
}

class _TariffTab extends StatefulWidget {
  const _TariffTab({required this.repository, required this.onChanged});

  final TripRepository repository;
  final VoidCallback onChanged;

  @override
  State<_TariffTab> createState() => _TariffTabState();
}

class _TariffTabState extends State<_TariffTab> {
  late final _base = TextEditingController(text: Tariff.base.toString());
  late final _perKm = TextEditingController(text: Tariff.perKm.toString());

  @override
  void dispose() {
    _base.dispose();
    _perKm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final base = double.tryParse(_base.text.replaceAll(',', '.'));
    final perKm = double.tryParse(_perKm.text.replaceAll(',', '.'));
    if (base == null || perKm == null || base < 0 || perKm < 0) {
      _toast(context, 'Valeurs invalides.');
      return;
    }
    try {
      await widget.repository.setTariff(base, perKm);
      widget.onChanged();
      if (mounted) _toast(context, 'Tarif enregistré.');
    } on TripFailure catch (e) {
      if (mounted) _toast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text(
        'Tarif par place = prix de base + prix au km × distance.',
        style: Theme.of(context).textTheme.bodyLarge,
      ),
      const SizedBox(height: 4),
      const Text(
        'Il s’applique aux trajets publiés à partir de maintenant. '
        'Pour un trajet existant, utilise « Modifier le prix ».',
      ),
      const SizedBox(height: 16),
      const OrnamentDivider(),
      const SizedBox(height: 16),
      TextField(
        controller: _base,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(labelText: 'Prix de base (DH)'),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _perKm,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(labelText: 'Prix par km (DH)'),
      ),
      const SizedBox(height: 20),
      FilledButton(onPressed: _save, child: const Text('Enregistrer le tarif')),
    ],
  );
}
