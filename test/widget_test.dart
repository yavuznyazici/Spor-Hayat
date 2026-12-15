import 'package:flutter_test/flutter_test.dart';
import 'package:spor_hayat/main.dart';

void main() {
  testWidgets('Spor Hayat ana uygulaması oluşturulur', (tester) async {
    await tester.pumpWidget(const SporHayatApp());
    expect(find.byType(SporHayatApp), findsOneWidget);
  });
}
