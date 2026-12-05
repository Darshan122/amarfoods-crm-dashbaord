import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buyer_crm_app/models/sample_dispatch.dart';
import 'package:buyer_crm_app/providers/buyer_provider.dart';
import 'package:buyer_crm_app/views/dashboard_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SampleDispatch Transit SLA & Provider Tests', () {
    test(
      'Calculates 1 day for Gujarat, 4 days for Rest of India, 8 days for International',
      () {
        expect(
          SampleDispatch.calculateTransitDays(
            marketType: 'Domestic',
            location: 'Ahmedabad, Gujarat',
          ),
          1,
        );
        expect(
          SampleDispatch.calculateExpectedDeliveryDate(
            dispatchDate: '2026-12-05',
            marketType: 'Domestic',
            location: 'Unjha, Gujarat',
          ),
          '2026-12-06',
        );

        expect(
          SampleDispatch.calculateTransitDays(
            marketType: 'Domestic',
            location: 'Mumbai, Maharashtra',
          ),
          4,
        );
        expect(
          SampleDispatch.calculateExpectedDeliveryDate(
            dispatchDate: '2026-12-05',
            marketType: 'Domestic',
            location: 'Mumbai, Maharashtra',
          ),
          '2026-12-09',
        );

        expect(
          SampleDispatch.calculateTransitDays(
            marketType: 'International',
            location: 'Germany',
          ),
          8,
        );
        expect(
          SampleDispatch.calculateExpectedDeliveryDate(
            dispatchDate: '2026-12-05',
            marketType: 'International',
            location: 'Germany',
          ),
          '2026-12-13',
        );
      },
    );

    test(
      'Saves samples with sequential SMP code, remembers broker sources, and computes follow-up',
      () async {
        final p = BuyerProvider(autoLoad: false);
        addTearDown(p.dispose);

        await p.saveSample(
          const SampleDispatch(
            id: '',
            sampleCode: '',
            companyName: 'Gujarat Masala Co',
            marketType: 'Domestic',
            destinationLocation: 'Rajkot, Gujarat',
            productName: 'Dehydrated White Onion Flakes',
            sourceType: 'Process House',
            sourcePartyName: 'Mahuva Dehydrators',
            sourcePartyPhone: '9876543210',
            sourceLotOrSpec: 'Lot-22 Grade A',
            sourceRate: '₹180/kg',
            dispatchDate: '2026-12-01',
            stage: 'Dispatched',
          ),
        );

        expect(p.samples.length, 1);
        final first = p.samples.first;
        expect(first.sampleCode, 'SMP-0001');
        expect(first.expectedDeliveryDate, '2026-12-02');
        expect(first.nextFollowupDate, '2026-12-02');
        expect(p.distinctSampleSources.length, 1);
        expect(p.distinctSampleSources.first.name, 'Mahuva Dehydrators');

        await p.saveSample(
          const SampleDispatch(
            id: '',
            sampleCode: '',
            companyName: 'Euro Spice GmbH',
            marketType: 'International',
            destinationLocation: 'Germany',
            productName: 'Whole Cumin Seeds (Jeera)',
            sourceType: 'Broker',
            sourcePartyName: 'Unjha Broker Patel',
            dispatchDate: '2026-12-05',
            stage: 'Dispatched',
          ),
        );

        expect(p.samples.length, 2);
        expect(p.samples.first.sampleCode, 'SMP-0002');
        expect(p.samples.first.expectedDeliveryDate, '2026-12-13');
      },
    );

    testWidgets(
      'Samples sidebar tab renders cleanly on Desktop and Mobile with sample data',
      (WidgetTester tester) async {
        final p = BuyerProvider(autoLoad: false);
        addTearDown(p.dispose);

        await p.saveSample(
          const SampleDispatch(
            id: '',
            sampleCode: '',
            companyName: 'Alpha Foods India',
            marketType: 'Domestic',
            destinationLocation: 'Pune, Maharashtra',
            productName: 'Dehydrated Garlic',
            sourceType: 'Broker',
            sourcePartyName: 'Ramesh Broker',
            sourceLotOrSpec: 'Mesh 80-100',
            sourceRate: '₹195/kg',
            dispatchDate: '2026-12-05',
            stage: 'Dispatched',
          ),
        );

        p.setActiveTab(MainTab.samples);

        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(MaterialApp(home: DashboardView(provider: p)));
        await tester.pump();
        expect(
          find.text('Samples Tracker (Source → Buyer → Follow-Up)'),
          findsOneWidget,
        );
        expect(find.text('SMP-0001'), findsOneWidget);
        expect(find.text('Ramesh Broker'), findsOneWidget);

        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpWidget(MaterialApp(home: DashboardView(provider: p)));
        await tester.pump();
        expect(find.text('SMP-0001'), findsOneWidget);
      },
    );
  });
}
