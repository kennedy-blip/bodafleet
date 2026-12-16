# BodaFleet

Offline-first motorcycle stage dispatch, hire-purchase remittance and maintenance OS in Dart + Flutter. Includes shift estimator, rider/bike roster, service intervals, remittance ledger, role modes and local persistence.

## Run
`flutter pub get && flutter run`

## Vercel
Install Flutter stable and run `flutter build web --wasm --release`; deploy `build/web` with the included `vercel.json`.

## Android
`flutter build apk --release`. Output: `build/app/outputs/flutter-apk/app-release.apk`. GitHub Actions uploads the APK artifact. Publish it at `public/downloads/bodafleet.apk` to activate the APK link.

Local SharedPreferences storage is device/browser scoped. Role switching is a local UI guard, not authentication. Add verified identities, server authorization, encrypted sync and backups before production financial use. Payoff days are principal-only estimates.

## Home Beacon

The app includes a native Flutter announcements and feedback screen. It calls the public Home Beacon RPC endpoints over HTTPS:
- `home_beacon_public_feed` for current announcements.
- `home_beacon_public_config` for maintenance mode and feedback availability.
- `home_beacon_submit_feedback` for visitor feedback when enabled by the house owner.

The project UUID, Supabase URL and publishable key are configured in `lib/integrations/home_beacon.dart`. The publishable key is intended for client applications; never add a Supabase service-role key. Feedback requires a sender name and is limited to 80 characters for the name and 1,200 for the message. Announcements refresh on screen entry and by pull-to-refresh. Offline BodaFleet records remain stored locally; Home Beacon requests require connectivity.
