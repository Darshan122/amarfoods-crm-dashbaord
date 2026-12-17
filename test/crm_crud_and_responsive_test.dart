import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:buyer_crm_app/models/buyer.dart';
import 'package:buyer_crm_app/models/crm_activity.dart';
import 'package:buyer_crm_app/models/planner_task.dart';
import 'package:buyer_crm_app/models/quotation_order.dart';
import 'package:buyer_crm_app/models/rfq_item.dart';
import 'package:buyer_crm_app/models/sample_dispatch.dart';
import 'package:buyer_crm_app/providers/buyer_provider.dart';
import 'package:buyer_crm_app/views/dashboard_view.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('CRM CRUD, Planner Enforcement & Responsive Layout Tests', () {
    test('CRUD preserves permanent IDs on delete and blocks lunch tasks', () async {
      final p = BuyerProvider(autoLoad: false);
      addTearDown(p.dispose);

      await p.saveBuyer(
        Buyer(
          id: '',
          srNo: 0,
          company: 'Alpha Foods',
          email: 'a@alpha.com',
          connectionDate: '2026-12-01',
          firstEmailDate: '',
          nextDueDate: '2026-12-05',
          lastEmailDate: '',
          status: 'New',
          notes: '',
          marketType: 'International',
          country: 'USA',
        ),
      );

      await p.saveBuyer(
        Buyer(
          id: '',
          srNo: 0,
          company: 'Beta Masala',
          email: 'b@beta.in',
          connectionDate: '2026-12-02',
          firstEmailDate: '',
          nextDueDate: '2099-12-31',
          lastEmailDate: '',
          status: 'New',
          notes: '',
          marketType: 'Domestic',
          state: 'Gujarat',
        ),
      );

      expect(p.buyers.length, 2);
      expect(p.buyers[0].id, 'AF-00001');
      expect(p.buyers[1].id, 'AF-00002');

      // Deleting AF-00001 must NOT renumber AF-00002!
      await p.deleteBuyer('AF-00001');
      expect(p.buyers.length, 1);
      expect(p.buyers[0].id, 'AF-00002');
      expect(p.maxSrNo, 2);

      // Logging a domestic Call activity increments callsMade on AF-00002
      await p.addActivity(
        const CrmActivity(
          id: '',
          buyerId: 'AF-00002',
          companyName: 'Beta Masala',
          marketType: 'Domestic',
          type: 'Call',
          outcome: 'Connected',
          date: '2026-12-05',
        ),
      );
      expect(p.buyers[0].callsMade, 1);

      // RFQ & Quotation CRUD
      await p.saveRfq(
        const RfqItem(
          id: '',
          buyerId: 'AF-00002',
          companyName: 'Beta Masala',
          marketType: 'Domestic',
          productName: 'Dehydrated Red Onion',
          quantity: 5,
          createdAt: '2026-12-05',
        ),
      );
      expect(p.rfqs.length, 1);

      await p.saveQuotation(
        const QuotationOrder(
          id: '',
          buyerId: 'AF-00002',
          companyName: 'Beta Masala',
          marketType: 'Domestic',
          productName: 'Dehydrated Red Onion',
          amount: 150000,
          currency: 'INR',
          status: 'Won',
          quoteDate: '2026-12-05',
        ),
      );
      expect(p.metrics.wonOrders, 1);
      expect(p.metrics.confirmedSalesValueInr, 150000);

      // Planner blocks lunch hour (13:00)
      final lunchErr = await p.savePlannerTask(
        const PlannerTask(
          id: '',
          title: 'Lunch Call',
          marketType: 'Domestic',
          scheduledDate: '2026-12-05',
          startHour: 13,
        ),
      );
      expect(lunchErr, isNotNull);
      expect(p.plannerTasks, isEmpty);

      // Planner accepts Domestic task at 11:30 and International task at 14:30
      final validDomErr = await p.savePlannerTask(
        const PlannerTask(
          id: '',
          title: 'Call Beta Masala',
          marketType: 'Domestic',
          scheduledDate: '2026-12-05',
          startHour: 11,
          startMinute: 30,
        ),
      );
      expect(validDomErr, isNull);
      final validIntlErr = await p.savePlannerTask(
        const PlannerTask(
          id: '',
          title: 'Email EU Onion Importer',
          marketType: 'International',
          scheduledDate: '2026-12-05',
          startHour: 14,
          startMinute: 30,
        ),
      );
      expect(validIntlErr, isNull);
      expect(p.plannerTasks.length, 2);

      // Save an overdue contacted buyer & qualified flag, then reset both to 0
      await p.saveBuyer(
        Buyer(
          id: '',
          srNo: 0,
          company: 'Overdue Qualified Buyer',
          email: 'oq@test.com',
          connectionDate: '2026-11-01',
          firstEmailDate: '2026-11-02',
          nextDueDate: '2026-11-09',
          lastEmailDate: '2026-11-02',
          followupCount: 1,
          status: 'Qualified',
          qualified: true,
          notes: '',
          marketType: 'International',
        ),
      );
      expect(p.metrics.overdueFollowups, 1);
      expect(p.metrics.qualifiedLeads, 1);

      final moved = await p.rescheduleAllOverdueToToday();
      expect(moved, 1);
      expect(p.metrics.overdueFollowups, 0);
      expect(p.metrics.followupsDueToday, 1);

      final clearedFollowups = await p.clearAllFollowups();
      expect(clearedFollowups, 2);
      expect(p.metrics.overdueFollowups, 0);
      expect(p.metrics.followupsDueToday, 0);
      expect(p.metrics.upcomingFollowupList, isEmpty);
      expect(p.metrics.completedFollowupList, isEmpty);
      expect(p.allFollowupQueueBuyers, isEmpty);

      final cleared = await p.resetQualifiedLeads();
      expect(cleared, 1);
      expect(p.metrics.qualifiedLeads, 0);

      // Firestore doc.id preservation when ID is missing in document payload
      final preserved = Buyer.fromJson(
        {'Company Name': 'Custom Doc Corp'},
        1,
        'CUSTOM-DOC-99',
      );
      expect(preserved.id, 'CUSTOM-DOC-99');

      // Two distinct companies both using linkedin.com / alibaba.com URLs must NOT merge as duplicates
      await p.saveBuyer(
        Buyer(
          id: '',
          srNo: 0,
          company: 'Berlin Spice Trading',
          website: 'https://www.linkedin.com/company/berlin-spice',
          email: '',
          connectionDate: '2026-12-12',
          firstEmailDate: '',
          nextDueDate: '',
          lastEmailDate: '',
          status: 'New',
          notes: '',
          marketType: 'International',
          country: 'Germany',
        ),
      );
      final intlBefore = p.internationalCount;
      await p.saveBuyer(
        Buyer(
          id: '',
          srNo: 0,
          company: 'Dubai Food Traders',
          website: 'https://www.linkedin.com/in/dubai-buyer',
          email: '',
          connectionDate: '2026-12-12',
          firstEmailDate: '',
          nextDueDate: '',
          lastEmailDate: '',
          status: 'New',
          notes: '',
          marketType: 'International',
          country: 'UAE',
        ),
      );
      expect(p.internationalCount, intlBefore + 1);
      expect(p.metrics.intlTotalCompanies, intlBefore + 1);

      // Today's added record with an earlier srNo shows LAST under default latest_last sort
      final b204 = Buyer(
        id: 'AF-00204',
        srNo: 204,
        company: 'PT FOODEX INTI INGREDIENTS',
        email: '',
        connectionDate: '2026-12-12',
        firstEmailDate: '',
        nextDueDate: '',
        lastEmailDate: '',
        createdAt: '2026-12-12',
        status: 'New',
        notes: '',
        marketType: 'International',
      );
      final b205 = Buyer(
        id: 'AF-00205',
        srNo: 205,
        company: 'Older Expo Lead',
        email: '',
        connectionDate: '',
        firstEmailDate: '',
        nextDueDate: '',
        lastEmailDate: '',
        createdAt: '',
        status: 'New',
        notes: 'Met: Someone',
        marketType: 'Domestic',
      );
      SharedPreferences.setMockInitialValues({
        'amar_crm_local_buyers_v8': jsonEncode([b204.toJson(), b205.toJson()]),
      });
      final pSort = BuyerProvider(autoLoad: false);
      addTearDown(pSort.dispose);
      await pSort.loadBuyers();
      expect(pSort.filteredBuyers.length, 2);
      expect(pSort.filteredBuyers.last.company, 'PT FOODEX INTI INGREDIENTS');
      pSort.setSortOrder('latest_first');
      expect(pSort.filteredBuyers.first.company, 'PT FOODEX INTI INGREDIENTS');
      pSort.setSortOrder('sr_no');
      expect(pSort.filteredBuyers.first.company, 'PT FOODEX INTI INGREDIENTS');
      expect(pSort.filteredBuyers.last.company, 'Older Expo Lead');
    });

    test(
      'Re-sequenced SR_NO never collides with higher AF-xxxxx document IDs',
      () async {
        final seeded = Buyer(
          id: 'AF-00244',
          srNo: 10,
          company: 'High ID Existing Corp',
          email: 'high@test.com',
          connectionDate: '2026-12-01',
          firstEmailDate: '',
          nextDueDate: '',
          lastEmailDate: '',
          status: 'New',
          notes: '',
          marketType: 'International',
        );
        SharedPreferences.setMockInitialValues({
          'amar_crm_local_buyers_v8': jsonEncode([seeded.toJson()]),
        });
        final p2 = BuyerProvider(autoLoad: false);
        addTearDown(p2.dispose);
        await p2.loadBuyers();

        await p2.saveBuyer(
          Buyer(
            id: '',
            srNo: 0,
            company: 'Next New Corp',
            email: 'next@test.com',
            connectionDate: '2026-12-11',
            firstEmailDate: '',
            nextDueDate: '',
            lastEmailDate: '',
            status: 'New',
            notes: '',
            marketType: 'International',
          ),
        );
        expect(p2.buyers.last.srNo, 11);
        expect(p2.buyers.last.id, 'AF-00245');
      },
    );

    testWidgets(
      'Renders cleanly across Desktop (1440x900) and Mobile (390x844) layouts',
      (WidgetTester tester) async {
        final p = BuyerProvider(autoLoad: false);
        addTearDown(p.dispose);
        await p.saveBuyer(
          Buyer(
            id: 'AF-00001',
            srNo: 1,
            company: 'Overdue Test Co',
            email: 'over@test.com',
            connectionDate: '2026-11-01',
            firstEmailDate: '2026-11-02',
            nextDueDate: '2026-11-09',
            lastEmailDate: '2026-11-02',
            followupCount: 1,
            status: 'First Email Sent',
            notes: '',
            marketType: 'International',
          ),
        );
        await p.saveSample(
          const SampleDispatch(
            id: '',
            sampleCode: '',
            companyName: 'Overdue Test Co',
            marketType: 'International',
            destinationLocation: 'Germany',
            productName: 'Dehydrated White Onion Flakes',
            dispatchDate: '2026-11-01',
            stage: 'Dispatched',
          ),
          logActivity: false,
        );

        // Desktop layout
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(MaterialApp(home: DashboardView(provider: p)));
        await tester.pump();
        expect(find.text('Executive Summary'), findsOneWidget);
        expect(find.text('Today’s Export Time Table (IST)'), findsOneWidget);
        expect(
          find.text('1 Sample Follow-Up(s) Due / Overdue Today'),
          findsOneWidget,
        );
        expect(find.text('Set to 0'), findsOneWidget);
        expect(find.text('International Sales (Export)'), findsOneWidget);
        expect(find.text('Domestic Sales (India)'), findsOneWidget);
        expect(find.text('Tasks & Planner'), findsOneWidget);

        // Switch to Tasks & Planner
        await tester.tap(find.text('Tasks & Planner'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            '10:00 AM – 11:30 AM IST  •  International Sales (SE Asia & GCC)',
          ),
          findsOneWidget,
        );
        expect(
          find.text('11:30 AM – 1:00 PM IST  •  Domestic Sales (India)'),
          findsOneWidget,
        );
        expect(
          find.text('1:00 PM – 2:00 PM IST  •  Lunch Break'),
          findsOneWidget,
        );
        expect(
          find.text(
            '2:00 PM – 7:00 PM IST  •  International Sales (Research, EU, UK & USA)',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            'Daily Export Playbook (Countries • Hero Products • Daily Counts)',
          ),
          findsOneWidget,
        );

        // Mobile layout across key modules
        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpWidget(MaterialApp(home: DashboardView(provider: p)));
        await tester.pump();
        expect(find.byIcon(Icons.menu_rounded), findsOneWidget);

        p.setActiveTab(MainTab.dashboard);
        await tester.pump();
        expect(find.text('Executive Summary'), findsOneWidget);
        expect(find.text('Today’s Export Time Table (IST)'), findsOneWidget);
        expect(
          find.text('1 Sample Follow-Up(s) Due / Overdue Today'),
          findsOneWidget,
        );

        p.setActiveTab(MainTab.allImporters);
        await tester.pump();
        expect(find.text('Company Database'), findsOneWidget);

        // Add Company dialog works cleanly for International buyer without email & increments count
        tester.view.physicalSize = const Size(1440, 900);
        await tester.pumpWidget(MaterialApp(home: DashboardView(provider: p)));
        await tester.pump();
        final beforeIntl = p.internationalCount;
        await tester.tap(find.text('Add Company'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Company Name'),
          'Global Harvest Export Co',
        );
        await tester.tap(find.text('Create Importer Lead'));
        await tester.pumpAndSettle();
        expect(p.internationalCount, beforeIntl + 1);
        expect(
          p.buyers.any((b) => b.company == 'Global Harvest Export Co'),
          isTrue,
        );

        p.setActiveTab(MainTab.priceList);
        await tester.pump();
        expect(find.text('Product Master & Price List'), findsOneWidget);
      },
    );
  });
}
