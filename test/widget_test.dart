import 'package:flutter_test/flutter_test.dart';
import 'package:bees_mobile/app_state.dart';
import 'package:bees_mobile/main.dart';

void main() {
  testWidgets('Xush kelibsiz ekrani ochiladi', (tester) async {
    await tester.pumpWidget(const BeesApp());
    expect(find.text('Davom etish'), findsOneWidget);
    appState.dispose(); // demo jonli navbat taymerini to'xtatish
  });
}
