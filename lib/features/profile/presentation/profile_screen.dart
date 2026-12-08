import 'package:material_ui/material_ui.dart';

import '../../../core/vehicle_preferences.dart';

enum UserRole { student, admin }

@immutable
class StudentProfile {
  const StudentProfile({
    required this.name,
    required this.email,
    this.field = '',
    this.year = '',
    this.punctuality = false,
    this.luggage = false,
    this.verified = false,
    this.gender,
    this.uid = '',
    this.role = UserRole.student,
  });

  final String uid;
  final UserRole role;
  bool get isAdmin => role == UserRole.admin;
  final String name;
  final String email;
  final String field;
  final String year;
  final bool punctuality;
  final bool luggage;
  final bool verified;
  final Gender? gender;

  StudentProfile copyWith({
    String? name,
    String? email,
    String? field,
    String? year,
    bool? punctuality,
    bool? luggage,
    bool? verified,
    Gender? gender,
    UserRole? role,
  }) => StudentProfile(
    uid: uid,
    role: role ?? this.role,
    name: name ?? this.name,
    email: email ?? this.email,
    field: field ?? this.field,
    year: year ?? this.year,
    punctuality: punctuality ?? this.punctuality,
    luggage: luggage ?? this.luggage,
    verified: verified ?? this.verified,
    gender: gender ?? this.gender,
  );
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    required this.profile,
    required this.onSave,
    required this.onSignOut,
    required this.themeMode,
    required this.onThemeChanged,
    super.key,
  });

  final StudentProfile profile;
  final ValueChanged<StudentProfile> onSave;
  final VoidCallback onSignOut;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;

  Future<void> _edit(BuildContext context) async {
    final result = await showModalBottomSheet<StudentProfile>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _ProfileEditor(profile: profile),
    );
    if (context.mounted && result != null) onSave(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = profile.name.trim();
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 35,
                        backgroundColor: colors.primary,
                        foregroundColor: colors.onPrimary,
                        child: Text(
                          name.isEmpty
                              ? '?'
                              : name.characters.first.toUpperCase(),
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: colors.onPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        profile.name,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: colors.onPrimaryContainer,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        profile.email,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: colors.onPrimaryContainer),
                      ),
                      if (profile.verified) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 6,
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Icon(
                              Icons.verified_rounded,
                              size: 18,
                              color: colors.onPrimaryContainer,
                            ),
                            Text(
                              'Profil vérifié',
                              style: TextStyle(
                                color: colors.onPrimaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () => _edit(context),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Modifier mon profil'),
                ),
                const SizedBox(height: 20),
                Text('Études', style: theme.textTheme.titleLarge),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.school_outlined),
                  title: const Text('Filière'),
                  subtitle: Text(
                    profile.field.isEmpty ? 'À renseigner' : profile.field,
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: const Text('Année d’étude'),
                  subtitle: Text(
                    profile.year.isEmpty ? 'À renseigner' : profile.year,
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.person_outline_rounded),
                  title: const Text('Genre'),
                  subtitle: Text(profile.gender?.label ?? 'À renseigner'),
                ),
                const Divider(),
                const SizedBox(height: 12),
                Text(
                  'Préférences de trajet',
                  style: theme.textTheme.titleLarge,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule_outlined),
                  title: const Text('Ponctualité'),
                  subtitle: Text(
                    profile.punctuality
                        ? 'Départ à l’heure'
                        : 'Horaire flexible',
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.luggage_outlined),
                  title: const Text('Bagages'),
                  subtitle: Text(
                    profile.luggage
                        ? 'Je voyage avec un bagage'
                        : 'Sans bagage',
                  ),
                ),
                const Divider(),
                const SizedBox(height: 12),
                DropdownButtonFormField<ThemeMode>(
                  initialValue: themeMode,
                  decoration: const InputDecoration(
                    labelText: 'Apparence',
                    prefixIcon: Icon(Icons.contrast_rounded),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: ThemeMode.system,
                      child: Text('Système'),
                    ),
                    DropdownMenuItem(
                      value: ThemeMode.light,
                      child: Text('Clair'),
                    ),
                    DropdownMenuItem(
                      value: ThemeMode.dark,
                      child: Text('Sombre'),
                    ),
                  ],
                  onChanged: (mode) {
                    if (mode != null) onThemeChanged(mode);
                  },
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: onSignOut,
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Se déconnecter'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileEditor extends StatefulWidget {
  const _ProfileEditor({required this.profile});

  final StudentProfile profile;

  @override
  State<_ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<_ProfileEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.name);
  late final _field = TextEditingController(text: widget.profile.field);
  late final _year = TextEditingController(text: widget.profile.year);
  late bool _punctuality = widget.profile.punctuality;
  late bool _luggage = widget.profile.luggage;
  late Gender? _gender = widget.profile.gender;

  @override
  void dispose() {
    _name.dispose();
    _field.dispose();
    _year.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      widget.profile.copyWith(
        name: _name.text.trim(),
        field: _field.text.trim(),
        year: _year.text.trim(),
        punctuality: _punctuality,
        luggage: _luggage,
        gender: _gender,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          4,
          24,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Modifier le profil',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Prénom affiché'),
                textInputAction: TextInputAction.next,
                validator: (value) =>
                    (value ?? '').trim().isEmpty ? 'Saisis ton prénom.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _field,
                decoration: const InputDecoration(labelText: 'Filière'),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _year,
                decoration: const InputDecoration(labelText: 'Année d’étude'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<Gender>(
                initialValue: _gender,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Genre'),
                items: [
                  for (final gender in [Gender.woman, Gender.man])
                    DropdownMenuItem(value: gender, child: Text(gender.label)),
                ],
                onChanged: (gender) => _gender = gender,
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Départ à l’heure'),
                value: _punctuality,
                onChanged: (value) => setState(() => _punctuality = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Je voyage avec un bagage'),
                value: _luggage,
                onChanged: (value) => setState(() => _luggage = value),
              ),
              const SizedBox(height: 12),
              FilledButton(onPressed: _save, child: const Text('Enregistrer')),
            ],
          ),
        ),
      ),
    );
  }
}
