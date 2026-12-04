# BodaFleet

Offline-first motorcycle stage dispatch, hire-purchase remittance and maintenance OS in Dart + Flutter. Includes shift estimator, rider/bike roster, service intervals, remittance ledger, role modes and local persistence.

## Run
`flutter pub get && flutter run`

## Vercel
Install Flutter stable and run `flutter build web --wasm --release`; deploy `build/web` with the included `vercel.json`.

## Android
`flutter build apk --release`. Output: `build/app/outputs/flutter-apk/app-release.apk`. GitHub Actions uploads the APK artifact. Publish it at `public/downloads/bodafleet.apk` to activate the APK link.

Local SharedPreferences storage is device/browser scoped. Role switching is a local UI guard, not authentication. Add verified identities, server authorization, encrypted sync and backups before production financial use. Payoff days are principal-only estimates.
