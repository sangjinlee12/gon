import 'package:flutter_test/flutter_test.dart';
import 'package:build_scheduler/main.dart';

void main() {
  testWidgets('Build Scheduler App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const BuildSchedulerApp());
    expect(find.byType(BuildSchedulerApp), findsOneWidget);
  });
}
