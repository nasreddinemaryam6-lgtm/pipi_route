# Brancher Firebase sur Pipi Route

## 1. Créer le projet Firebase
1. https://console.firebase.google.com → **Ajouter un projet** (ex. `pipi-route`).
2. **Build → Authentication → Get started → Sign-in method → E-mail/Mot de passe → Activer**.
3. **Build → Firestore Database → Créer une base** (région `eur3` ou `europe-west`), mode production.
4. Onglet **Règles** de Firestore : colle le contenu de `firestore.rules` puis **Publier**.

## 2. Enregistrer l'application Android
1. Paramètres du projet → **Ajouter une application → Android**.
2. Nom du package : `ma.pipiroute.pipi_route`.
3. Télécharge `google-services.json` et place-le dans `android/app/google-services.json`.
   (Ne pas le mettre dans un dépôt public si la clé est sensible : il est ici sans secret serveur, mais restreins la clé API dans Google Cloud si possible.)

## 3. Lancer
```sh
flutter pub get        # si une version échoue : flutter pub add firebase_core firebase_auth cloud_firestore
flutter run
flutter build apk --release
```
Si Gradle signale une version incompatible du plugin `com.google.gms.google-services`, mets à jour
la version dans `android/settings.gradle.kts`.

## 4. Créer le compte administrateur
1. Dans l'application, **crée un compte normal** (ex. `admin@pipiroute.ma`).
2. Console Firebase → Firestore → collection `users` → document dont l'ID = l'UID du compte
   → modifie le champ `role` : `student` → `admin`.
3. Déconnecte-toi puis reconnecte-toi : l'onglet **Admin** apparaît.

Seul un admin peut (grâce aux règles) : suspendre/supprimer un trajet, imposer un prix,
modifier le tarif global (`settings/pricing`), attribuer le badge « vérifié ».

## 5. Structure Firestore
| Collection | Contenu |
|---|---|
| `users/{uid}` | name, email, field, year, gender, punctuality, luggage, verified, **role** |
| `trips/{id}` | ownerId, driver, origin, destination, meeting, phone, departure, arrival, seats, remaining, price, **priceOverride**, **suspended**, bookings{uid: {seats, genders, preference}} |
| `settings/pricing` | base, perKm |

La réservation utilise une **transaction Firestore** : le décompte des places est atomique
(impossible de réserver la dernière blassa à deux).
