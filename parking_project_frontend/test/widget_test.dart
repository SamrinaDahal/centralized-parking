import 'package:flutter_test/flutter_test.dart';
import 'package:parking_mobile_app/main.dart';

void main() {
  testWidgets('Parking app loads successfully', (WidgetTester tester) async {
    await tester.pumpWidget(ParkingApp());

    expect(find.byType(ParkingApp), findsOneWidget);
  });
}
