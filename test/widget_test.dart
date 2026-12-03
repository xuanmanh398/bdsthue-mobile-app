import 'package:flutter_test/flutter_test.dart';
import 'package:bdsthue_app/main.dart';

void main() {
  testWidgets('BdsThueApp renders login screen when logged out', (tester) async {
    await tester.pumpWidget(const BdsThueApp());
    expect(find.text('BDSTHUE.COM'), findsOneWidget);
  });
}
