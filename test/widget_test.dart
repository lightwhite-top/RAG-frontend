import 'package:baozhirag/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App loads chat tab', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: BaozhiRagApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('对话'), findsWidgets);
  });
}
