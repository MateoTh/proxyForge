import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/main.dart';

void main() {
  testWidgets('the app boots to a placeholder shell', (tester) async {
    await tester.pumpWidget(const MainApp());
    expect(find.byType(MainApp), findsOneWidget);
  });
}
