import 'package:app_drop/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AppVault renders', (WidgetTester tester) async {
    await tester.pumpWidget(const AppVaultApp());
    expect(find.text('AppVault'), findsWidgets);
  });
}
