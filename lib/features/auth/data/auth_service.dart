import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/vehicle_preferences.dart';
import '../../profile/presentation/profile_screen.dart';

class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract interface class AuthService {
  /// Profil de la session déjà ouverte (Firebase mémorise la connexion).
  Future<StudentProfile?> restore();
  Future<StudentProfile> signIn(String email, String password);
  Future<StudentProfile> register({
    required String name,
    required String email,
    required String password,
    required Gender gender,
  });
  Future<void> saveProfile(StudentProfile profile);
  Future<void> signOut();
  Future<void> resetPassword(String email);

  // Administration
  Future<List<StudentProfile>> allUsers();
  Future<void> setVerified(String uid, bool verified);
}

StudentProfile profileFromMap(String uid, Map<String, dynamic> data) =>
    StudentProfile(
      uid: uid,
      name: (data['name'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      field: (data['field'] as String?) ?? '',
      year: (data['year'] as String?) ?? '',
      punctuality: (data['punctuality'] as bool?) ?? false,
      luggage: (data['luggage'] as bool?) ?? false,
      verified: (data['verified'] as bool?) ?? false,
      gender: Gender.values
          .where((g) => g.name == data['gender'])
          .firstOrNull,
      role: data['role'] == 'admin' ? UserRole.admin : UserRole.student,
    );

class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? auth, FirebaseFirestore? db})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection('users').doc(uid);

  Future<StudentProfile> _load(User user) async {
    final snap = await _doc(user.uid).get();
    if (!snap.exists) {
      // Compte Auth sans profil (ex. créé depuis la console) : on le crée.
      final profile = StudentProfile(
        uid: user.uid,
        name: user.displayName ?? (user.email ?? '').split('@').first,
        email: (user.email ?? '').toLowerCase(),
      );
      await _doc(user.uid).set(_toMap(profile));
      return profile;
    }
    return profileFromMap(user.uid, snap.data()!);
  }

  Map<String, dynamic> _toMap(StudentProfile p) => {
    'name': p.name,
    'email': p.email.trim().toLowerCase(),
    'field': p.field,
    'year': p.year,
    'punctuality': p.punctuality,
    'luggage': p.luggage,
    'verified': p.verified,
    'gender': p.gender?.name,
    'role': p.role.name,
  };

  AuthFailure _translate(FirebaseAuthException e) => AuthFailure(
    switch (e.code) {
      'invalid-email' => 'Adresse e-mail invalide.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => 'E-mail ou mot de passe incorrect.',
      'email-already-in-use' => 'Cette adresse est déjà utilisée.',
      'weak-password' => 'Mot de passe trop faible (6 caractères minimum).',
      'user-disabled' => 'Ce compte a été désactivé par l’administrateur.',
      'too-many-requests' => 'Trop de tentatives. Réessaie plus tard.',
      'network-request-failed' => 'Pas de connexion Internet.',
      _ => 'Erreur d’authentification (${e.code}).',
    },
  );

  @override
  Future<StudentProfile?> restore() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    try {
      return await _load(user);
    } on Object {
      return null;
    }
  }

  @override
  Future<StudentProfile> signIn(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return await _load(cred.user!);
    } on FirebaseAuthException catch (e) {
      throw _translate(e);
    }
  }

  @override
  Future<StudentProfile> register({
    required String name,
    required String email,
    required String password,
    required Gender gender,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final profile = StudentProfile(
        uid: cred.user!.uid,
        name: name.trim(),
        email: email.trim().toLowerCase(),
        gender: gender,
      );
      await _doc(profile.uid).set({
        ..._toMap(profile),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return profile;
    } on FirebaseAuthException catch (e) {
      throw _translate(e);
    }
  }

  @override
  Future<void> saveProfile(StudentProfile profile) =>
      // `role` et `verified` ne sont jamais modifiables par l'étudiant
      // (les règles Firestore le refusent) : on n'envoie que le reste.
      _doc(profile.uid).update({
        'name': profile.name,
        'field': profile.field,
        'year': profile.year,
        'punctuality': profile.punctuality,
        'luggage': profile.luggage,
        'gender': profile.gender?.name,
      });

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _translate(e);
    }
  }

  @override
  Future<List<StudentProfile>> allUsers() async {
    final snap = await _db.collection('users').get();
    return [for (final d in snap.docs) profileFromMap(d.id, d.data())];
  }

  @override
  Future<void> setVerified(String uid, bool verified) =>
      _doc(uid).update({'verified': verified});
}

/// Version en mémoire : utilisée par les tests, sans Firebase.
class MemoryAuthService implements AuthService {
  final _users = <String, StudentProfile>{
    'etudiant@demo.ma': const StudentProfile(
      uid: 'etudiant@demo.ma',
      name: 'Amine El Mansouri',
      email: 'etudiant@demo.ma',
      field: 'Informatique',
      year: '2e année',
      verified: true,
      punctuality: true,
      gender: Gender.man,
    ),
    'admin@demo.ma': const StudentProfile(
      uid: 'admin@demo.ma',
      name: 'Admin Pipi',
      email: 'admin@demo.ma',
      role: UserRole.admin,
      verified: true,
    ),
  };

  @override
  Future<StudentProfile?> restore() async => null;

  @override
  Future<StudentProfile> signIn(String email, String password) async {
    final key = email.trim().toLowerCase();
    return _users[key] ??
        (_users[key] = StudentProfile(
          uid: key,
          name: key.split('@').first,
          email: key,
        ));
  }

  @override
  Future<StudentProfile> register({
    required String name,
    required String email,
    required String password,
    required Gender gender,
  }) async {
    final key = email.trim().toLowerCase();
    if (_users.containsKey(key)) {
      throw const AuthFailure('Cette adresse est déjà utilisée.');
    }
    return _users[key] = StudentProfile(
      uid: key,
      name: name.trim(),
      email: key,
      gender: gender,
    );
  }

  @override
  Future<void> saveProfile(StudentProfile profile) async =>
      _users[profile.uid] = profile;

  @override
  Future<void> signOut() async {}

  @override
  Future<void> resetPassword(String email) async {}

  @override
  Future<List<StudentProfile>> allUsers() async => _users.values.toList();

  @override
  Future<void> setVerified(String uid, bool verified) async {
    final u = _users[uid];
    if (u != null) _users[uid] = u.copyWith(verified: verified);
  }
}
