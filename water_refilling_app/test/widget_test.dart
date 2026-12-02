import 'package:flutter_test/flutter_test.dart';
import 'package:water_refilling_app/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const AquaFreshApp());
    expect(find.byType(AquaFreshApp), findsOneWidget);
  });
}
