import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/main.dart';

void main() {
  testWidgets('shows the TONYX name', (tester) async {
    await tester.pumpWidget(const TonyxApp());

    expect(find.text('TONYX'), findsOneWidget);
  });
}