import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buyer_crm_app/providers/buyer_provider.dart';
import 'package:buyer_crm_app/views/dashboard_view.dart';

void main() {
  testWidgets('Amar Foods CRM Dashboard smoke test', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final provider = BuyerProvider(autoLoad: false);
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      MaterialApp(home: DashboardView(provider: provider)),
    );
    await tester.pump();

    expect(find.text('AMAR FOODS'), findsOneWidget);
    expect(find.text('Amar Foods CRM Dashboard'), findsOneWidget);
    expect(find.text('Executive Summary'), findsOneWidget);
  });
}
