# Firebase setup
This archive contains source only (the original archive had no Android/Linux platform directories).
From project root:

    flutter create --platforms=linux,android .
    rm -f test/widget_test.dart
    flutter pub get
    flutterfire configure --project=grocery-shop-44297 --platforms=android
    firebase deploy --only firestore:rules --project grocery-shop-44297
    flutter analyze --no-fatal-infos
    flutter devices
    flutter run -d linux

For Android, add INTERNET, ACCESS_FINE_LOCATION, ACCESS_COARSE_LOCATION permissions to AndroidManifest.xml (or use scripts/setup.sh before configuring Firebase), then flutter run -d <android-device-id>.

Review rules before deployment: they allow only owner profile creation/read and deny all other Firestore collections. Android email/password accounts and profiles are online; products, orders, favorites, addresses, signatures remain local. No cross-device order/stock sync. Existing local accounts are not automatically linked; a phone collision on the same database must be resolved manually without overwriting an account. Local demo admin remains in SQLite; Android admin requires a trusted custom claim. Birth date is self-reported, not identity verification. No production commerce or age verification is implied. Flutter SDK was unavailable in the editing environment; build and tests must be run locally.
