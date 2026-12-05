import 'package:intl/intl.dart';
import '../models/buyer.dart';
import '../models/crm_activity.dart';
import '../models/product_catalog.dart';
import '../models/quotation_order.dart';
import '../models/rfq_item.dart';
import 'ist_schedule.dart';

class MonthlyPoint {
  final String monthKey; // yyyy-MM
  final String label; // e.g. Dec 26
  final double internationalValue;
  final double domesticValue;

  const MonthlyPoint({
    required this.monthKey,
    required this.label,
    this.internationalValue = 0,
    this.domesticValue = 0,
  });

  double get total => internationalValue + domesticValue;
}

class RankedBreakdownItem {
  final String label;
  final int count;
  final bool? isOwnManufactured;

  const RankedBreakdownItem({
    required this.label,
    required this.count,
    this.isOwnManufactured,
  });
}

/// Pure, unit-testable computation of all Amar Foods CRM dashboard KPIs & charts.
class DashboardMetrics {
  // Main Summary (10)
  final int totalCompanies;
  final int qualifiedLeads;
  final int newLeadsThisMonth;
  final int followupsDueToday;
  final int overdueFollowups;
  final int activeRfqs;
  final int openQuotations;
  final int wonOrders;
  final int lostLeads;
  final double confirmedSalesValueInr;

  // International Sales (8)
  final int intlTotalCompanies;
  final int intlQualifiedLeads;
  final int intlDecisionMakers;
  final int intlCompaniesContacted;
  final int intlRepliesReceived;
  final int intlActiveRfqs;
  final int intlOpenQuotations;
  final int intlConfirmedExportOrders;

  // Domestic Sales (9)
  final int domTotalCompanies;
  final int domQualifiedLeads;
  final int domDecisionMakers;
  final int domCompaniesContacted;
  final int domCallsMade;
  final int domRepliesReceived;
  final int domActiveRfqs;
  final int domOpenQuotations;
  final int domConfirmedOrders;

  // Follow-up lists
  final List<Buyer> overdueFollowupList;
  final List<Buyer> dueTodayFollowupList;
  final List<Buyer> upcomingFollowupList;
  final List<Buyer> completedFollowupList;

  // Charts
  final List<MonthlyPoint> monthlyLeadGeneration;
  final List<MonthlyPoint> monthlyRfqs;
  final List<MonthlyPoint> monthlyQuotations;
  final List<MonthlyPoint> monthlyOrders;
  final List<MonthlyPoint> monthlySalesValueInr;
  final List<RankedBreakdownItem> countryWiseLeads;
  final List<RankedBreakdownItem> stateWiseLeads;
  final List<RankedBreakdownItem> productWiseRequirements;

  const DashboardMetrics({
    required this.totalCompanies,
    required this.qualifiedLeads,
    required this.newLeadsThisMonth,
    required this.followupsDueToday,
    required this.overdueFollowups,
    required this.activeRfqs,
    required this.openQuotations,
    required this.wonOrders,
    required this.lostLeads,
    required this.confirmedSalesValueInr,
    required this.intlTotalCompanies,
    required this.intlQualifiedLeads,
    required this.intlDecisionMakers,
    required this.intlCompaniesContacted,
    required this.intlRepliesReceived,
    required this.intlActiveRfqs,
    required this.intlOpenQuotations,
    required this.intlConfirmedExportOrders,
    required this.domTotalCompanies,
    required this.domQualifiedLeads,
    required this.domDecisionMakers,
    required this.domCompaniesContacted,
    required this.domCallsMade,
    required this.domRepliesReceived,
    required this.domActiveRfqs,
    required this.domOpenQuotations,
    required this.domConfirmedOrders,
    required this.overdueFollowupList,
    required this.dueTodayFollowupList,
    required this.upcomingFollowupList,
    required this.completedFollowupList,
    required this.monthlyLeadGeneration,
    required this.monthlyRfqs,
    required this.monthlyQuotations,
    required this.monthlyOrders,
    required this.monthlySalesValueInr,
    required this.countryWiseLeads,
    required this.stateWiseLeads,
    required this.productWiseRequirements,
  });

  factory DashboardMetrics.compute({
    required List<Buyer> buyers,
    required List<RfqItem> rfqs,
    required List<QuotationOrder> quotations,
    required List<CrmActivity> activities,
    double usdToInrRate = 88.0,
    DateTime? referenceUtc,
  }) {
    final nowIst = IstSchedule.nowIst(referenceUtc);
    final currentMonthKey = DateFormat('yyyy-MM').format(nowIst);

    final intlBuyers = buyers.where((b) => b.isInternational).toList();
    final domBuyers = buyers.where((b) => b.isDomestic).toList();

    final overdueList = <Buyer>[];
    final dueTodayList = <Buyer>[];
    final upcomingList = <Buyer>[];
    final completedList = <Buyer>[];

    int newThisMonth = 0;
    for (final b in buyers) {
      final createdRaw = b.createdAt.trim().isNotEmpty
          ? b.createdAt
          : b.connectionDate;
      final createdDt = Buyer.parseDate(createdRaw);
      if (createdDt != null &&
          DateFormat('yyyy-MM').format(createdDt) == currentMonthKey) {
        newThisMonth++;
      }

      if (b.isOverdue(referenceUtc)) {
        overdueList.add(b);
      } else if (b.isStrictlyDueToday(referenceUtc)) {
        dueTodayList.add(b);
      } else if (b.isUpcoming(referenceUtc)) {
        upcomingList.add(b);
      }

      if (b.isCompletedFollowup(referenceUtc)) {
        completedList.add(b);
      }
    }

    // Sort follow-up lists chronologically by nextDueDate
    int compareByDueDate(Buyer a, Buyer b) {
      final da = Buyer.parseDate(a.nextDueDate) ?? DateTime(2099);
      final db = Buyer.parseDate(b.nextDueDate) ?? DateTime(2099);
      return da.compareTo(db);
    }

    overdueList.sort(compareByDueDate);
    dueTodayList.sort(compareByDueDate);
    upcomingList.sort(compareByDueDate);

    // Domestic Calls Made = buyer.callsMade sum + standalone domestic call activities (without buyerId)
    final domBuyerCalls = domBuyers.fold<int>(0, (sum, b) => sum + b.callsMade);
    final standaloneDomCallActivities = activities
        .where(
          (a) =>
              a.marketType == 'Domestic' &&
              a.type.toLowerCase() == 'call' &&
              a.buyerId.trim().isEmpty,
        )
        .length;

    final activeRfqsList = rfqs.where((r) => r.isActive).toList();
    final openQuotesList = quotations.where((q) => q.isOpen).toList();
    final wonOrdersList = quotations.where((q) => q.isWon).toList();

    final confirmedValueInr = wonOrdersList.fold<double>(
      0.0,
      (sum, q) => sum + q.effectiveInrValue(usdToInrRate),
    );

    // Build last 6 IST months window
    final months = List.generate(6, (idx) {
      final offset = 5 - idx;
      final mDate = DateTime(nowIst.year, nowIst.month - offset, 1);
      return (
        key: DateFormat('yyyy-MM').format(mDate),
        label: DateFormat('MMM yy').format(mDate),
      );
    });

    List<MonthlyPoint> aggregateMonthly<T>(
      List<T> items,
      String? Function(T item) rawDateOf,
      bool Function(T item) isDomesticOf,
      double Function(T item) valueOf,
    ) {
      final intlMap = <String, double>{};
      final domMap = <String, double>{};
      for (final item in items) {
        final dt = Buyer.parseDate(rawDateOf(item));
        if (dt == null) continue;
        final key = DateFormat('yyyy-MM').format(dt);
        final val = valueOf(item);
        if (isDomesticOf(item)) {
          domMap[key] = (domMap[key] ?? 0) + val;
        } else {
          intlMap[key] = (intlMap[key] ?? 0) + val;
        }
      }
      return months
          .map(
            (m) => MonthlyPoint(
              monthKey: m.key,
              label: m.label,
              internationalValue: intlMap[m.key] ?? 0,
              domesticValue: domMap[m.key] ?? 0,
            ),
          )
          .toList();
    }

    // Country-wise leads (International)
    final countryCounts = <String, int>{};
    for (final b in intlBuyers) {
      final c = b.country.trim().isNotEmpty ? b.country.trim() : 'Unspecified';
      countryCounts[c] = (countryCounts[c] ?? 0) + 1;
    }

    // State-wise leads (Domestic)
    final stateCounts = <String, int>{};
    for (final b in domBuyers) {
      final s = b.state.trim().isNotEmpty ? b.state.trim() : 'Unspecified';
      stateCounts[s] = (stateCounts[s] ?? 0) + 1;
    }

    // Product-wise requirements (RFQs + Buyer interestedProducts)
    final productCounts = <String, int>{};
    for (final r in rfqs) {
      final name = r.productName.trim();
      if (name.isNotEmpty) {
        productCounts[name] = (productCounts[name] ?? 0) + 1;
      }
    }
    for (final b in buyers) {
      for (final prod in b.interestedProducts) {
        final name = prod.trim();
        if (name.isNotEmpty) {
          productCounts[name] = (productCounts[name] ?? 0) + 1;
        }
      }
    }

    List<RankedBreakdownItem> toRanked(
      Map<String, int> map, {
      bool classifyProduct = false,
    }) {
      final entries = map.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      return entries
          .take(8)
          .map(
            (e) => RankedBreakdownItem(
              label: e.key,
              count: e.value,
              isOwnManufactured: classifyProduct
                  ? AmarFoodsCatalog.classifyProductName(e.key) ==
                        ProductSourceType.ownManufactured
                  : null,
            ),
          )
          .toList();
    }

    return DashboardMetrics(
      totalCompanies: buyers.length,
      qualifiedLeads: buyers.where((b) => b.isQualifiedLead).length,
      newLeadsThisMonth: newThisMonth,
      followupsDueToday: dueTodayList.length,
      overdueFollowups: overdueList.length,
      activeRfqs: activeRfqsList.length,
      openQuotations: openQuotesList.length,
      wonOrders: wonOrdersList.length,
      lostLeads: buyers.where((b) => b.isLostLead).length,
      confirmedSalesValueInr: confirmedValueInr,
      intlTotalCompanies: intlBuyers.length,
      intlQualifiedLeads: intlBuyers.where((b) => b.isQualifiedLead).length,
      intlDecisionMakers: intlBuyers.fold(0, (s, b) => s + b.contacts.length),
      intlCompaniesContacted: intlBuyers.where((b) => b.isContacted).length,
      intlRepliesReceived: intlBuyers.where((b) => b.hasReply).length,
      intlActiveRfqs: activeRfqsList
          .where((r) => r.marketType == 'International')
          .length,
      intlOpenQuotations: openQuotesList
          .where((q) => q.marketType == 'International')
          .length,
      intlConfirmedExportOrders: wonOrdersList
          .where((q) => q.marketType == 'International')
          .length,
      domTotalCompanies: domBuyers.length,
      domQualifiedLeads: domBuyers.where((b) => b.isQualifiedLead).length,
      domDecisionMakers: domBuyers.fold(0, (s, b) => s + b.contacts.length),
      domCompaniesContacted: domBuyers.where((b) => b.isContacted).length,
      domCallsMade: domBuyerCalls + standaloneDomCallActivities,
      domRepliesReceived: domBuyers.where((b) => b.hasReply).length,
      domActiveRfqs: activeRfqsList
          .where((r) => r.marketType == 'Domestic')
          .length,
      domOpenQuotations: openQuotesList
          .where((q) => q.marketType == 'Domestic')
          .length,
      domConfirmedOrders: wonOrdersList
          .where((q) => q.marketType == 'Domestic')
          .length,
      overdueFollowupList: overdueList,
      dueTodayFollowupList: dueTodayList,
      upcomingFollowupList: upcomingList,
      completedFollowupList: completedList,
      monthlyLeadGeneration: aggregateMonthly(
        buyers,
        (b) => b.createdAt.isNotEmpty ? b.createdAt : b.connectionDate,
        (b) => b.isDomestic,
        (_) => 1.0,
      ),
      monthlyRfqs: aggregateMonthly(
        rfqs,
        (r) => r.createdAt,
        (r) => r.marketType == 'Domestic',
        (_) => 1.0,
      ),
      monthlyQuotations: aggregateMonthly(
        quotations,
        (q) => q.quoteDate,
        (q) => q.marketType == 'Domestic',
        (_) => 1.0,
      ),
      monthlyOrders: aggregateMonthly(
        wonOrdersList,
        (q) => q.orderDate.isNotEmpty ? q.orderDate : q.quoteDate,
        (q) => q.marketType == 'Domestic',
        (_) => 1.0,
      ),
      monthlySalesValueInr: aggregateMonthly(
        wonOrdersList,
        (q) => q.orderDate.isNotEmpty ? q.orderDate : q.quoteDate,
        (q) => q.marketType == 'Domestic',
        (q) => q.effectiveInrValue(usdToInrRate),
      ),
      countryWiseLeads: toRanked(countryCounts),
      stateWiseLeads: toRanked(stateCounts),
      productWiseRequirements: toRanked(productCounts, classifyProduct: true),
    );
  }
}
