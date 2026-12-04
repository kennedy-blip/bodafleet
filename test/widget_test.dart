import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bodafleet/main.dart';
import 'package:bodafleet/storage/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('BodaFleet starts and shows its shift workspace', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = FleetStore();
    await store.init();

    await tester.pumpWidget(BodaFleet(store: store));
    await tester.pumpAndSettle();

    expect(find.text('Shift command'), findsOneWidget);
    expect(find.text('Register a bike in Fleet to begin.'), findsOneWidget);
  });
}
