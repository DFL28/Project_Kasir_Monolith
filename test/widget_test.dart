// This is a basic Flutter widget test.

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_aplikasi/main.dart';

void main() {
  testWidgets('App loads smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const KasirApp());

    // Verify that Login Screen is displayed.
    expect(find.text('Toko Baju Serba'), findsWidgets);
    expect(find.text('Login'), findsWidgets);
  });
}


