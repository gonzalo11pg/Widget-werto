import 'package:flutter_test/flutter_test.dart';
import 'package:huerto/main.dart';

void main() {
  testWidgets('the app starts', (tester) async {
    await tester.pumpWidget(const HuertoApp());
    expect(find.text('Huerto'), findsOneWidget);
  });
}
