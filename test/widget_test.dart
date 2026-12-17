
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:contacts_manager/app.dart';

void main() {
  testWidgets('Contacts Manager app loads', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: ContactsManagerApp(),
      ),
    );

    // Allow the initial frame and database stream to render.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('My Contacts'), findsOneWidget);
  });
}
