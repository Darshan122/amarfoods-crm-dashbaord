import 'package:flutter_test/flutter_test.dart';
import 'package:buyer_crm_app/models/buyer.dart';
import 'package:buyer_crm_app/models/crm_activity.dart';
import 'package:buyer_crm_app/models/product_catalog.dart';
import 'package:buyer_crm_app/models/quotation_order.dart';
import 'package:buyer_crm_app/models/rfq_item.dart';
import 'package:buyer_crm_app/utils/dashboard_metrics.dart';

void main() {
  group('DashboardMetrics & Product Master Tests', () {
    test(
      'Computes Main, International, Domestic, Follow-up & Chart metrics accurately',
      () {
        // Fixed reference time: 2026-12-05 06:30 UTC -> 2026-12-05 12:00 IST
        final refUtc = DateTime.utc(2026, 12, 5, 6, 30);

        final buyers = [
          // 1. Intl, Overdue, Qualified, 2 contacts, created this month
          Buyer(
            id: 'AF-00001',
            srNo: 1,
            company: 'Euro Spice GmbH',
            email: 'buy@eurospice.de',
            connectionDate: '2026-12-01',
            firstEmailDate: '2026-12-01',
            lastEmailDate: '2026-12-01',
            nextDueDate: '2026-12-03', // overdue vs 2026-12-05
            followupCount: 1,
            status: 'Qualified',
            clientReply: 'Yes',
            marketType: 'International',
            country: 'Germany',
            buyerCategory: 'Importer',
            interestedProducts: const ['Dehydrated White Onion'],
            qualified: true,
            notes:
                '<<<CONTACTS_START>>>\nName: Hans | Role: Procurement\nName: Anna | Role: R&D\n<<<CONTACTS_END>>>',
          ),
          // 2. Intl, Due Today, Lost? No, active follow-up due today
          Buyer(
            id: 'AF-00002',
            srNo: 2,
            company: 'Asia Foods Ltd',
            email: 'sourcing@asiafoods.vn',
            connectionDate: '2026-11-15',
            firstEmailDate: '2026-11-16',
            lastEmailDate: '2026-11-28',
            nextDueDate: '2026-12-05', // due today
            followupCount: 1,
            status: 'Follow-Up 1 Sent',
            clientReply: 'Pending',
            marketType: 'International',
            country: 'Vietnam',
            interestedProducts: const ['Dehydrated Garlic'],
            notes: '',
          ),
          // 3. Intl, Lost Lead
          Buyer(
            id: 'AF-00003',
            srNo: 3,
            company: 'Declined Corp',
            email: 'no@declined.com',
            connectionDate: '2026-10-10',
            firstEmailDate: '2026-10-10',
            lastEmailDate: '2026-10-10',
            nextDueDate: '2026-10-17',
            status: 'Lost',
            clientReply: 'No Interest',
            marketType: 'International',
            country: 'Germany',
            notes: '',
          ),
          // 4. Domestic, Upcoming, Calls Made = 3, Qualified, 1 contact
          Buyer(
            id: 'AF-00004',
            srNo: 4,
            company: 'Shree Masala House',
            email: 'purchase@shreemasala.in',
            connectionDate: '2026-12-02',
            firstEmailDate: '2026-12-05',
            lastEmailDate: '2026-12-05',
            nextDueDate: '2026-12-12', // upcoming & completed today
            followupCount: 1,
            callsMade: 3,
            status: 'Replied',
            clientReply: 'Pending',
            marketType: 'Domestic',
            state: 'Gujarat',
            city: 'Unjha',
            industrialCluster: 'Unjha Spice Market',
            buyerCategory: 'Masala Manufacturer',
            interestedProducts: const ['Cumin', 'Dehydrated Red Onion'],
            qualified: true,
            notes:
                '<<<CONTACTS_START>>>\nName: Ramesh Patel | Role: Owner\n<<<CONTACTS_END>>>',
          ),
        ];

        // Uncontacted New lead with old default nextDueDate must NOT be Overdue or Qualified
        final uncontacted = Buyer(
          id: 'AF-00099',
          srNo: 99,
          company: 'Uncontacted Lead',
          email: 'u@test.com',
          connectionDate: '2026-10-01',
          firstEmailDate: '',
          nextDueDate: '2026-10-01',
          lastEmailDate: '',
          status: 'New',
          notes: '',
        );
        expect(uncontacted.isOverdue(refUtc), isFalse);
        expect(uncontacted.isQualifiedLead, isFalse);

        // Hold / On Hold / Closed / Completed / Replied with past nextDueDate must NOT be Overdue
        for (final st in [
          'Hold',
          'On Hold',
          'Closed',
          'Completed',
          'Replied',
        ]) {
          final pausedOrReplied = Buyer(
            id: 'AF-00100-$st',
            srNo: 100,
            company: '$st Lead',
            email: 'p@test.com',
            connectionDate: '2026-10-01',
            firstEmailDate: '2026-10-02',
            nextDueDate: '2026-10-09',
            lastEmailDate: '2026-10-02',
            followupCount: 1,
            status: st,
            notes: '',
          );
          expect(
            pausedOrReplied.isOverdue(refUtc),
            isFalse,
            reason: '$st must not be counted as overdue',
          );
        }

        final rfqs = [
          RfqItem(
            id: 'RFQ-1',
            buyerId: 'AF-00001',
            companyName: 'Euro Spice GmbH',
            marketType: 'International',
            location: 'Germany',
            productName: 'Dehydrated White Onion',
            quantity: 24,
            status: 'Active',
            createdAt: '2026-12-04',
          ),
          RfqItem(
            id: 'RFQ-2',
            buyerId: 'AF-00004',
            companyName: 'Shree Masala House',
            marketType: 'Domestic',
            location: 'Gujarat',
            productName: 'Cumin',
            quantity: 10,
            status: 'Active',
            createdAt: '2026-12-05',
          ),
        ];

        final quotes = [
          QuotationOrder(
            id: 'QT-1',
            buyerId: 'AF-00001',
            companyName: 'Euro Spice GmbH',
            marketType: 'International',
            productName: 'Dehydrated White Onion',
            amount: 10000,
            currency: 'USD',
            status: 'Won',
            quoteDate: '2026-12-02',
            orderDate: '2026-12-04',
          ),
          QuotationOrder(
            id: 'QT-2',
            buyerId: 'AF-00002',
            companyName: 'Asia Foods Ltd',
            marketType: 'International',
            productName: 'Dehydrated Garlic',
            amount: 5000,
            currency: 'USD',
            status: 'Open',
            quoteDate: '2026-12-05',
          ),
          QuotationOrder(
            id: 'QT-3',
            buyerId: 'AF-00004',
            companyName: 'Shree Masala House',
            marketType: 'Domestic',
            productName: 'Cumin',
            amount: 250000,
            currency: 'INR',
            status: 'Won',
            quoteDate: '2026-12-03',
            orderDate: '2026-12-05',
          ),
        ];

        final activities = [
          CrmActivity(
            id: 'ACT-1',
            buyerId: '',
            companyName: 'Walk-in Masala Buyer',
            marketType: 'Domestic',
            type: 'Call',
            outcome: 'Connected',
            date: '2026-12-05',
          ),
        ];

        final m = DashboardMetrics.compute(
          buyers: buyers,
          rfqs: rfqs,
          quotations: quotes,
          activities: activities,
          usdToInrRate: 88.0,
          referenceUtc: refUtc,
        );

        // Main summary (10)
        expect(m.totalCompanies, 4);
        expect(m.qualifiedLeads, 2);
        expect(m.newLeadsThisMonth, 2);
        expect(m.followupsDueToday, 1); // AF-00002
        expect(
          m.overdueFollowups,
          0,
        ); // AF-00001 has clientReply == 'Yes' so converted; AF-00003 is Lost
        expect(m.activeRfqs, 2);
        expect(m.openQuotations, 1);
        expect(m.wonOrders, 2);
        expect(m.lostLeads, 1);
        expect(m.confirmedSalesValueInr, closeTo(10000 * 88.0 + 250000, 0.01));

        // International (8)
        expect(m.intlTotalCompanies, 3);
        expect(m.intlQualifiedLeads, 1);
        expect(m.intlDecisionMakers, 2);
        expect(m.intlCompaniesContacted, 3);
        expect(m.intlRepliesReceived, 1);
        expect(m.intlActiveRfqs, 1);
        expect(m.intlOpenQuotations, 1);
        expect(m.intlConfirmedExportOrders, 1);

        // Domestic (9)
        expect(m.domTotalCompanies, 1);
        expect(m.domQualifiedLeads, 1);
        expect(m.domDecisionMakers, 1);
        expect(m.domCompaniesContacted, 1);
        expect(
          m.domCallsMade,
          4,
        ); // 3 on buyer + 1 standalone domestic call activity
        expect(m.domRepliesReceived, 1);
        expect(m.domActiveRfqs, 1);
        expect(m.domOpenQuotations, 0);
        expect(m.domConfirmedOrders, 1);

        // Country / State / Product breakdowns
        expect(m.countryWiseLeads.first.label, 'Germany');
        expect(m.countryWiseLeads.first.count, 2);
        expect(m.stateWiseLeads.first.label, 'Gujarat');
        expect(m.productWiseRequirements.isNotEmpty, isTrue);
      },
    );

    test(
      'Product Master separates Own-Manufactured vs Sourced/Trader including Fennel',
      () {
        expect(
          AmarFoodsCatalog.classifyProductName('Dehydrated White Onion Flakes'),
          ProductSourceType.ownManufactured,
        );
        expect(
          AmarFoodsCatalog.classifyProductName('Crispy Fried Onion (Birista)'),
          ProductSourceType.ownManufactured,
        );
        expect(
          AmarFoodsCatalog.classifyProductName('Whole Fennel Seeds (Saunf)'),
          ProductSourceType.sourcedTrader,
        );
        expect(
          AmarFoodsCatalog.classifyProductName('Whole Cumin Seeds (Jeera)'),
          ProductSourceType.sourcedTrader,
        );
        expect(
          AmarFoodsCatalog.products.any(
            (p) => p.name.toLowerCase().contains('fennel'),
          ),
          isTrue,
        );
      },
    );
  });
}
