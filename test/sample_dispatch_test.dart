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

        // Supports dd-MM-yyyy and dd/MM/yyyy manual dates and 2-day default post-delivery follow-up
        expect(
          SampleDispatch.calculateExpectedDeliveryDate(
            dispatchDate: '05-12-2026',
            marketType: 'Domestic',
            location: 'Mumbai, Maharashtra',
          ),
          '2026-12-09',
        );
        expect(SampleDispatch.defaultTrialDays(marketType: 'Domestic'), 2);
        expect(SampleDispatch.addDaysKey('2026-12-09', 2), '2026-12-11');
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
            items: [
              SampleProductItem(
                productName: 'Whole Cumin Seeds (Jeera)',
                sampleWeight: '250g',
                rate: '₹285/kg',
                sourceType: 'Broker',
                supplierName: 'Unjha Broker Patel',
              ),
              SampleProductItem(
                productName: 'Dehydrated Garlic Powder',
                sampleWeight: '500g',
                rate: '₹145/kg',
                sourceType: 'Process House',
                supplierName: 'Manual Garlic Supplier Co',
                supplierPhone: '9825012345',
              ),
            ],
            dispatchDate: '2026-12-05',
            stage: 'Dispatched',
          ),
        );

        expect(p.samples.length, 2);
        final multi = p.samples.first;
        expect(multi.sampleCode, 'SMP-0002');
        expect(multi.expectedDeliveryDate, '2026-12-13');
        expect(multi.effectiveItems.length, 2);
        expect(multi.effectiveItems[0].rate, '₹285/kg');
        expect(multi.effectiveItems[1].rate, '₹145/kg');
        expect(
          multi.effectiveItems[1].supplierName,
          'Manual Garlic Supplier Co',
        );
        expect(
          p.distinctSampleSources.map((e) => e.name),
          containsAll(['Unjha Broker Patel', 'Manual Garlic Supplier Co']),
        );

        // Verify JSON serialization roundtrip preserves multi-product items
        final roundtrip = SampleDispatch.fromJson(multi.toJson());
        expect(roundtrip.effectiveItems.length, 2);
        expect(roundtrip.effectiveItems[1].rate, '₹145/kg');
        expect(
          roundtrip.effectiveItems[1].supplierName,
          'Manual Garlic Supplier Co',
        );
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
            items: [
              SampleProductItem(
                productName: 'Dehydrated Garlic',
                sampleWeight: '250g',
                rate: '₹195/kg',
                sourceType: 'Broker',
                supplierName: 'Ramesh Broker',
                lotOrSpec: 'Mesh 80-100',
              ),
              SampleProductItem(
                productName: 'Dehydrated White Onion Flakes',
                sampleWeight: '500g',
                rate: '₹165/kg',
                sourceType: 'Supplier',
                supplierName: 'Manual Supplier XYZ',
              ),
            ],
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
        expect(find.text('Rate: ₹195/kg'), findsOneWidget);
        expect(find.text('Rate: ₹165/kg'), findsOneWidget);
        expect(find.textContaining('Ramesh Broker'), findsOneWidget);
        expect(find.textContaining('Manual Supplier XYZ'), findsOneWidget);

        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpWidget(MaterialApp(home: DashboardView(provider: p)));
        await tester.pump();
        await tester.ensureVisible(find.text('SMP-0001'));
        expect(find.text('SMP-0001'), findsOneWidget);
        expect(find.text('Rate: ₹165/kg'), findsOneWidget);

        // Interactive dialog check: + Add Product and manual Follow-Up Days live update
        tester.view.physicalSize = const Size(1440, 900);
        await tester.pumpWidget(MaterialApp(home: DashboardView(provider: p)));
        await tester.pump();
        await tester.tap(find.text('Add / Send Sample'));
        await tester.pumpAndSettle();
        expect(find.text('Product #1'), findsOneWidget);

        await tester.tap(find.text('+ Add Product'));
        await tester.pumpAndSettle();
        expect(find.text('Product #2'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextField, 'Expected Delivery (Check Receipt)'),
          '2026-12-09',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Follow-Up Days (After Delivery)'),
          '5',
        );
        await tester.pump();
        expect(find.widgetWithText(TextField, '2026-12-14'), findsOneWidget);
        expect(
          find.text('Pre-Dispatch Sample Qualification (5 Checks)'),
          findsOneWidget,
        );

        const qualifiedSample = SampleDispatch(
          id: 'SMP-Q',
          sampleCode: 'SMP-0099',
          companyName: 'Indo Garlic Foods',
          marketType: 'International',
          qualSpecConfirmed: true,
          qualPriceAccepted: true,
          qualVolumeShared: true,
          qualCourierCovered: true,
          qualFeedbackDateSet: false,
        );
        final roundTrip = SampleDispatch.fromJson(qualifiedSample.toJson());
        expect(roundTrip.qualificationScore, 4);
        expect(roundTrip.isSampleQualified, isTrue);
      },
    );
  });
}
