# Pipi Route

Pipi Route est une application Flutter de covoiturage étudiant et de partage de grand taxi au Maroc. Une « blassa » correspond à une place. Les trajets de démonstration sont générés à El Jadida pour les prochains jours.

## Lancer la démo

Installe Flutter stable 3.50.1 ou une version plus récente et lance `flutter doctor`. Pour Android, installe le SDK Android et un JDK avec compilateur Java, puis démarre un émulateur ou branche un appareil. Pour iOS, utilise un Mac équipé de Xcode et démarre le simulateur.

```sh
flutter pub get
flutter run
```

Pour essayer dans un navigateur avec Chrome installé, lance `flutter run -d chrome`.

1. Passe l’onboarding ou déroule les trois présentations.
2. Connecte-toi avec `etudiant@demo.ma` et un mot de passe fictif d’au moins six caractères, par exemple `demopipi`.
3. Recherche Plateau → Faculté des Sciences d’El Jadida, puis réserve un trajet. Ouvre « Mes trajets » pour retrouver ou annuler la réservation.
4. Depuis « Publier », crée un trajet futur et retrouve-le sous l’onglet « Publiés ». Connecte-toi avec une autre adresse fictive pendant la même exécution pour le réserver.

**Version Firebase** : l'application utilise Firebase Authentication et Cloud Firestore (voir `FIREBASE_SETUP.md`). Un compte *admin* contrôle les trajets, les prix et les étudiants. Les tests utilisent des versions en mémoire (`MemoryAuthService`, `MemoryTripRepository`, compte `etudiant@demo.ma`).

Ancienne démo : les comptes, profils, trajets et réservations étaient simulés en mémoire. Le badge de vérification, les notes et les coordonnées des trajets préchargés sont fictifs. Les boutons de contact ouvrent le gestionnaire de liens de l’appareil. Les points de départ et d’arrivée se sélectionnent dans la carte OpenStreetMap. Le point de rendez-vous peut aussi s’ouvrir dans Google Maps.

## Carte, tarif et composition du véhicule

Sur l’accueil ou dans le formulaire de publication, choisis un départ et une arrivée sur la carte d’El Jadida. La recherche utilise les lieux saisis ou cherche des arrêts dans un rayon de 1 km autour des points sélectionnés sur la carte. Le fond OpenStreetMap et la recherche d’adresses Nominatim nécessitent Internet. Les suggestions locales et les coordonnées sélectionnées restent utilisables si la recherche d’adresses est indisponible.

La distance Haversine est calculée à vol d’oiseau. La carte relie les deux points par un segment. Le tarif par place est arrondi au dirham le plus proche et applique 5 DH de base + 2 DH/km aux deux types de véhicule. Modifie `baseFareDh` et `farePerKmDh` dans `lib/core/route_pricing.dart` pour changer ces valeurs. Les anciens trajets sans coordonnées conservent leur tarif enregistré.

Le sexe peut être renseigné au profil et les personnes supplémentaires sont déclarées lors de la réservation. La préférence de véhicule couvre le conducteur et chaque passager. Une réservation restrictive peut bloquer le véhicule pour ce groupe dès lors que tous les occupants sont compatibles. L’annulation de la dernière réservation restrictive libère cette règle pour un trajet publié en mode mixte.

## Vérifier le projet

```sh
dart run build_runner build
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
flutter test integration_test/booking_test.dart -d <appareil>
flutter build web --no-web-resources-cdn
```

Un APK de démonstration se génère avec `flutter build apk --debug`.

Le test d’intégration utilise un dépôt en mémoire et couvre le parcours recherche, réservation et annulation. Les tests unitaires vérifient les conflits sur la dernière place, l’annulation répétée, la recherche et les validations. Les tests de widgets couvrent les écrans d’entrée, le profil et la recherche.

## Organisation

- `lib/core` contient le thème Material 3. La police Plus Jakarta Sans est embarquée avec sa licence OFL.
- `lib/features` contient les écrans organisés par fonctionnalité. Le domaine des trajets définit des modèles immuables, les filtres, les validations et les erreurs métier. `TripDraft` dispose d’un adaptateur JSON généré.
- `TripRepository` définit le contrat des opérations. `MemoryTripRepository` simule la latence et applique les mutations sans interruption entre lecture de la capacité et mise à jour.
- `lib/main.dart` relie la session Riverpod, les routes GoRouter et les écrans. Le mode sombre est sélectionnable depuis le profil.
- Les composants Material et sélecteurs utilisent la locale française, via `flutter_localizations` et `intl`. Pour ajouter l’arabe ou l’anglais, extraire les libellés des écrans dans des fichiers ARB, ajouter les locales et vérifier en particulier les dispositions directionnelles et les horaires.

## Ajouter un backend

Remplacer l’implémentation du fournisseur `tripRepositoryProvider` par un dépôt Firebase ou Supabase. Faire évoluer les lectures synchrones du mock vers un cache alimenté par un flux ou une API, avec état de chargement. Séparer l’authentification et les profils du module de session mock, puis employer des identifiants émis par le backend.

Exécuter la réservation, l’annulation et le retrait dans des transactions côté serveur. Contrôler les droits sur les trajets et les réservations, appliquer une contrainte d’unicité sur les réservations actives et limiter l’accès au numéro et au lieu de rendez-vous. Faire porter le badge vérifié par le serveur. Les prochaines évolutions peuvent ensuite inclure les notifications, la notation, le chat, le paiement et la carte en temps réel.
