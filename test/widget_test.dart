import 'package:flutter_test/flutter_test.dart';
import 'package:masdan_aplikasi/main.dart';

void main() {
  testWidgets('App navigation smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that our welcome screen elements are shown.
    expect(find.text('MASDAN PASSWORD'), findsOneWidget);
    expect(find.text('Mulai Kelola Sandi'), findsOneWidget);
    
    // Tap the 'Mulai Kelola Sandi' button and trigger a frame.
    await tester.tap(find.text('Mulai Kelola Sandi'));
    await tester.pumpAndSettle(); // Wait for navigation transition to finish

    // Verify that we are on the auth screen
    expect(find.text('Selamat Datang'), findsOneWidget);
    expect(find.text('Email & Password'), findsOneWidget);
    expect(find.text('Username & Password'), findsOneWidget);
  });
}
