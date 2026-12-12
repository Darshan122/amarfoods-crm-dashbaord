import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/buyer.dart';
import '../providers/buyer_provider.dart';
import '../services/url_utils.dart';
import '../utils/crm_theme.dart';
import 'buyer_dialog.dart';
import 'widgets/crm_dashboard_home_view.dart';
import 'widgets/crm_modules_views.dart';
import 'widgets/daily_work_area_view.dart';
import 'widgets/email_templates_view.dart';
import 'widgets/expos_visited_view.dart';
import 'widgets/price_list_view.dart';
import 'widgets/samples_view.dart';

enum DisplayLayout { table, kanban }

class DashboardView extends StatefulWidget {
  final BuyerProvider provider;

  const DashboardView({super.key, required this.provider});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  late ScrollController _scrollController;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_onScroll);
    // Listen to provider: when searchQuery is cleared (tab switch), clear the text field too
    widget.provider.addListener(_syncSearchController);
  }

  void _syncSearchController() {
    // If provider's search was cleared (e.g. tab switched) and our TextField still shows text, clear it
    if (widget.provider.searchQuery.isEmpty &&
        _searchController.text.isNotEmpty) {
      _searchController.clear();
    }
  }

  @override
  void dispose() {
    widget.provider.removeListener(_syncSearchController);
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300) {
      widget.provider.loadMoreCategory('first_emails');
      widget.provider.loadMoreCategory('all_followup_queue');
      widget.provider.loadMoreCategory('filtered');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.provider;
    return ListenableBuilder(
      listenable: p,
      builder: (context, _) {
        final screenWidth = MediaQuery.of(context).size.width;
        final isDesktop = screenWidth >= 1024;

        return Scaffold(
          backgroundColor: CrmColors.canvas,
          drawer: isDesktop
              ? null
              : Drawer(child: _buildSidebarNav(context, p, isDrawer: true)),
          body: SafeArea(
            child: Row(
              children: [
                if (isDesktop)
                  SizedBox(width: 240, child: _buildSidebarNav(context, p)),
                Expanded(
                  child: Column(
                    children: [
                      _buildTopExecutiveBar(
                        context,
                        p,
                        showMenuButton: !isDesktop,
                      ),
                      _buildMarketSegmentBar(p),
                      Expanded(
                        child: SelectionArea(
                          child: p.isLoading
                              ? const Center(
                                  child: CircularProgressIndicator(
                                    color: CrmColors.navy,
                                  ),
                                )
                              : _buildActiveModule(p),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildActiveModule(BuyerProvider p) {
    switch (p.activeTab) {
      case MainTab.dashboard:
      case MainTab.analytics:
        return CrmDashboardHomeView(provider: p);
      case MainTab.dailyWorkArea:
        return DailyWorkAreaView(provider: p);
      case MainTab.allImporters:
        return _buildAllImportersView(p);
      case MainTab.contacts:
        return ContactsDirectoryView(provider: p);
      case MainTab.activityLog:
        return ActivityLogView(provider: p);
      case MainTab.rfqs:
        return RfqsView(provider: p);
      case MainTab.samples:
        return SamplesView(provider: p);
      case MainTab.quotations:
        return QuotationsOrdersView(provider: p);
      case MainTab.priceList:
        return PriceListView(provider: p);
      case MainTab.exposVisited:
        return ExposVisitedView(provider: p);
      case MainTab.emailTemplates:
        return const EmailTemplatesView();
      case MainTab.reports:
        return ReportsView(provider: p);
      case MainTab.settings:
        return SettingsView(provider: p);
    }
  }

  Widget _buildSidebarNav(
    BuildContext context,
    BuyerProvider p, {
    bool isDrawer = false,
  }) {
    final metrics = p.metrics;
    final navItems = [
      (
        tab: MainTab.dashboard,
        label: 'Dashboard',
        icon: Icons.dashboard_rounded,
        badge: null,
      ),
      (
        tab: MainTab.allImporters,
        label: 'Company Database',
        icon: Icons.apartment_rounded,
        badge: '${p.totalBuyersCount}',
      ),
      (
        tab: MainTab.contacts,
        label: 'Contacts',
        icon: Icons.contacts_rounded,
        badge: null,
      ),
      (
        tab: MainTab.activityLog,
        label: 'Activity Log',
        icon: Icons.history_rounded,
        badge: p.activities.isNotEmpty ? '${p.activities.length}' : null,
      ),
      (
        tab: MainTab.rfqs,
        label: 'Requirements / RFQs',
        icon: Icons.assignment_rounded,
        badge: metrics.activeRfqs > 0 ? '${metrics.activeRfqs}' : null,
      ),
      (
        tab: MainTab.samples,
        label: 'Samples',
        icon: Icons.science_rounded,
        badge: p.sampleFollowupAlertCount > 0
            ? '${p.sampleFollowupAlertCount}'
            : (p.samples.isNotEmpty ? '${p.samples.length}' : null),
      ),
      (
        tab: MainTab.quotations,
        label: 'Quotations & Orders',
        icon: Icons.request_quote_rounded,
        badge: metrics.openQuotations > 0 ? '${metrics.openQuotations}' : null,
      ),
      (
        tab: MainTab.priceList,
        label: 'Product Master',
        icon: Icons.inventory_2_rounded,
        badge: null,
      ),
      (
        tab: MainTab.dailyWorkArea,
        label: 'Tasks & Planner',
        icon: Icons.event_note_rounded,
        badge: (metrics.overdueFollowups + metrics.followupsDueToday) > 0
            ? '${metrics.overdueFollowups + metrics.followupsDueToday}'
            : null,
      ),
      (
        tab: MainTab.exposVisited,
        label: 'Expos Visited',
        icon: Icons.business_center_rounded,
        badge: p.expos.isNotEmpty ? '${p.expos.length}' : null,
      ),
      (
        tab: MainTab.emailTemplates,
        label: 'Email Templates',
        icon: Icons.mark_email_read_rounded,
        badge: null,
      ),
      (
        tab: MainTab.reports,
        label: 'Reports',
        icon: Icons.summarize_rounded,
        badge: null,
      ),
      (
        tab: MainTab.settings,
        label: 'Settings',
        icon: Icons.settings_rounded,
        badge: null,
      ),
    ];

    return Container(
      color: CrmColors.navy,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            decoration: const BoxDecoration(
              color: CrmColors.navyDark,
              border: Border(bottom: BorderSide(color: Colors.white12)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Image.asset(
                    'assets/images/amar_foods_logo.png',
                    height: 26,
                    fit: BoxFit.contain,
                    errorBuilder: (ctx, err, stack) => const Icon(
                      Icons.business_rounded,
                      color: CrmColors.navy,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AMAR FOODS',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          letterSpacing: 0.4,
                        ),
                      ),
                      Text(
                        'B2B Sales CRM',
                        style: TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              children: navItems.map((item) {
                final isActive =
                    p.activeTab == item.tab ||
                    (item.tab == MainTab.dashboard &&
                        p.activeTab == MainTab.analytics);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Material(
                    color: isActive ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(9),
                      onTap: () {
                        p.setActiveTab(item.tab);
                        if (isDrawer) Navigator.pop(context);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              item.icon,
                              size: 18,
                              color: isActive ? CrmColors.navy : Colors.white70,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                item.label,
                                style: TextStyle(
                                  color: isActive
                                      ? CrmColors.navy
                                      : Colors.white.withValues(alpha: 0.9),
                                  fontWeight: isActive
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  fontSize: 12.5,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (item.badge != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: isActive
                                      ? CrmColors.navy.withValues(alpha: 0.1)
                                      : Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  item.badge!,
                                  style: TextStyle(
                                    color: isActive
                                        ? CrmColors.navy
                                        : Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopExecutiveBar(
    BuildContext context,
    BuyerProvider p, {
    required bool showMenuButton,
  }) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isNarrow = screenWidth < 768;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isNarrow ? 12 : 20,
        vertical: 10,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: CrmColors.border)),
      ),
      child: Row(
        children: [
          if (showMenuButton) ...[
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.menu_rounded, color: CrmColors.navy),
                onPressed: () => Scaffold.of(ctx).openDrawer(),
              ),
            ),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _moduleTitle(p.activeTab),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: CrmColors.navy,
                    fontWeight: FontWeight.w800,
                    fontSize: isNarrow ? 14.5 : 16,
                  ),
                ),
                if (!isNarrow)
                  const Text(
                    'Dehydrated Onion, Garlic, Fried Onion & Spices — International & Domestic Sales',
                    style: TextStyle(
                      color: CrmColors.textMuted,
                      fontSize: 11.5,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          Tooltip(
            message: p.isLoading
                ? 'Syncing with Firestore...'
                : 'Firestore Connected',
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: isNarrow ? 8 : 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: p.isLoading ? CrmColors.warningBg : CrmColors.domesticBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: p.isLoading
                      ? CrmColors.warningAmber
                      : CrmColors.domesticBorder,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    p.isLoading ? Icons.sync_rounded : Icons.cloud_done_rounded,
                    size: 14,
                    color: p.isLoading
                        ? CrmColors.warningAmber
                        : CrmColors.domesticGreen,
                  ),
                  if (!isNarrow) ...[
                    const SizedBox(width: 5),
                    Text(
                      p.isLoading ? 'Syncing...' : 'Firestore Connected',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: p.isLoading
                            ? CrmColors.warningAmber
                            : CrmColors.domesticGreen,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (isNarrow)
            IconButton(
              tooltip: 'Refresh',
              onPressed: p.isLoading
                  ? null
                  : () => p.loadAllData(forceRefresh: true),
              icon: const Icon(
                Icons.refresh_rounded,
                size: 18,
                color: CrmColors.navy,
              ),
            )
          else
            OutlinedButton.icon(
              onPressed: p.isLoading
                  ? null
                  : () => p.loadAllData(forceRefresh: true),
              style: OutlinedButton.styleFrom(
                foregroundColor: CrmColors.navy,
                side: const BorderSide(color: CrmColors.border),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Refresh'),
            ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: CrmColors.navy,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(
                horizontal: isNarrow ? 12 : 16,
                vertical: 10,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {
              final messenger = ScaffoldMessenger.of(context);
              showDialog(
                context: context,
                builder: (_) => BuyerDialog(
                  nextSrNo: p.maxSrNo + 1,
                  existingBuyers: p.buyers,
                  defaultMarket: p.marketFilter != 'All'
                      ? p.marketFilter
                      : 'International',
                  onSave: (newBuyer) async {
                    final ok = await p.saveBuyer(newBuyer);
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? 'Saved "${newBuyer.company}" to ${newBuyer.marketType} (${p.internationalCount} Intl / ${p.domesticCount} Dom).'
                              : 'Added "${newBuyer.company}" locally (Firestore sync failed — check connection).',
                        ),
                        backgroundColor: ok
                            ? CrmColors.domesticGreen
                            : CrmColors.warningAmber,
                      ),
                    );
                  },
                ),
              );
            },
            icon: const Icon(Icons.add_business_rounded, size: 16),
            label: Text(
              isNarrow ? 'Add' : 'Add Company',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  String _moduleTitle(MainTab tab) {
    switch (tab) {
      case MainTab.dashboard:
      case MainTab.analytics:
        return 'Amar Foods CRM Dashboard';
      case MainTab.allImporters:
        return 'Company Database';
      case MainTab.contacts:
        return 'Contacts Directory';
      case MainTab.activityLog:
        return 'Activity Log';
      case MainTab.rfqs:
        return 'Requirements & RFQs';
      case MainTab.samples:
        return 'Samples Tracker (Source → Dispatch → Follow-Up)';
      case MainTab.quotations:
        return 'Quotations & Confirmed Orders';
      case MainTab.priceList:
        return 'Product Master & Price List';
      case MainTab.dailyWorkArea:
        return 'Tasks & IST Daily Schedule Planner';
      case MainTab.exposVisited:
        return 'Expos Visited';
      case MainTab.emailTemplates:
        return 'Email & LinkedIn Templates';
      case MainTab.reports:
        return 'Sales & Pipeline Reports';
      case MainTab.settings:
        return 'CRM Settings';
    }
  }

  Widget _buildMarketSegmentBar(BuyerProvider p) {
    if (p.activeTab != MainTab.allImporters &&
        p.activeTab != MainTab.dailyWorkArea &&
        p.activeTab != MainTab.contacts &&
        p.activeTab != MainTab.activityLog &&
        p.activeTab != MainTab.rfqs &&
        p.activeTab != MainTab.samples &&
        p.activeTab != MainTab.quotations) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: CrmColors.canvas,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            const Icon(Icons.public_rounded, size: 15, color: CrmColors.navy),
            const SizedBox(width: 6),
            const Text(
              'MARKET PIPELINE:',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: CrmColors.navy,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(width: 12),
            _buildMarketPill(
              label: 'All (${p.buyers.length})',
              activeColor: CrmColors.navy,
              isSelected: p.marketFilter == 'All',
              onTap: () => p.setMarketFilter('All'),
            ),
            const SizedBox(width: 8),
            _buildMarketPill(
              label: 'International (${p.internationalCount})',
              activeColor: CrmColors.internationalBlue,
              isSelected: p.marketFilter == 'International',
              onTap: () => p.setMarketFilter('International'),
            ),
            const SizedBox(width: 8),
            _buildMarketPill(
              label: 'Domestic (${p.domesticCount})',
              activeColor: CrmColors.domesticGreen,
              isSelected: p.marketFilter == 'Domestic',
              onTap: () => p.setMarketFilter('Domestic'),
            ),
            if (p.extraBuyerFilter != 'All' &&
                p.activeTab == MainTab.allImporters) ...[
              const SizedBox(width: 12),
              InputChip(
                label: Text(
                  'Filter: ${p.extraBuyerFilter}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: CrmColors.navy,
                  ),
                ),
                onDeleted: () => p.setExtraBuyerFilter('All'),
                backgroundColor: Colors.white,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMarketPill({
    required String label,
    required Color activeColor,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? activeColor : const Color(0xFFCBD5E1),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : const Color(0xFF334155),
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
          ),
        ),
      ),
    );
  }

  /// All Importers View — Fast Search + Metric Cards + Full Table
  Widget _buildAllImportersView(BuyerProvider p) {
    return Scrollbar(
      controller: _scrollController,
      thumbVisibility: true,
      trackVisibility: true,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(
          parent: ClampingScrollPhysics(),
        ),
        slivers: [
          const SliverToBoxAdapter(child: SizedBox(height: 20)),

          // ── SECTION 1: Search Box (removed duplicate 6-card strip) ──
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            sliver: SliverToBoxAdapter(child: _buildSearchBox(p)),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 24)),

          // ── SECTION 2: Full Buyer Table (All Importers) ──
          _buildAllImportersTable(p),

          const SliverToBoxAdapter(child: SizedBox(height: 80)),
        ],
      ),
    );
  }

  /// Full buyer table — all client records from Cloud database
  Widget _buildAllImportersTable(BuyerProvider p) {
    final buyers = p.paginatedFilteredBuyers;
    final isMobile = MediaQuery.of(context).size.width < 768;

    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 24),
      sliver: SliverMainAxisGroup(
        slivers: [
          if (!isMobile)
            // Table header
            SliverToBoxAdapter(
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
                  border: Border(
                    top: BorderSide(color: Color(0xFFE2E8F0)),
                    left: BorderSide(color: Color(0xFFE2E8F0)),
                    right: BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
                child: Column(
                  children: [
                    // Header row with filter dropdowns
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.table_rows_rounded,
                                  color: Color(0xFF8B2C69),
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'All Importers',
                                  style: TextStyle(
                                    color: Color(0xFF0F172A),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE0F2FE),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${p.filteredBuyers.length} records',
                                    style: const TextStyle(
                                      color: Color(0xFF0369A1),
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                // Sort Order Selector
                                Container(
                                  height: 34,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: p.sortOrder,
                                      isDense: true,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF0F172A),
                                        fontWeight: FontWeight.w600,
                                      ),
                                      onChanged: (v) {
                                        if (v != null) p.setSortOrder(v);
                                      },
                                      items: const [
                                        DropdownMenuItem(
                                          value: 'latest_last',
                                          child: Text('Sort: Newest Last'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'latest_first',
                                          child: Text('Sort: Newest First'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'sr_no',
                                          child: Text('Sort: Sr. No. ↑'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                // Reply filter
                                _buildDropdown(
                                  value: p.replyFilter,
                                  hint: 'Reply',
                                  items: [
                                    'All Replies',
                                    'Pending',
                                    'Yes',
                                    'Hold',
                                    'No Interest',
                                  ],
                                  onChanged: p.setReplyFilter,
                                  color: const Color(0xFF475569),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 1, color: Color(0xFFE2E8F0)),
                    // Column labels
                    Container(
                      color: const Color(0xFFF8FAFC),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: const Row(
                        children: [
                          SizedBox(
                            width: 40,
                            child: Text(
                              'SR.\nNO.',
                              style: TextStyle(
                                color: Color(0xFF475569),
                                fontWeight: FontWeight.w800,
                                fontSize: 10,
                              ),
                            ),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            flex: 3,
                            child: Text(
                              'IMPORTER COMPANY',
                              style: TextStyle(
                                color: Color(0xFF475569),
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            flex: 3,
                            child: Text(
                              'CONTACT EMAILS',
                              style: TextStyle(
                                color: Color(0xFF475569),
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            flex: 3,
                            child: Text(
                              'PHONE / WHATSAPP',
                              style: TextStyle(
                                color: Color(0xFF475569),
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            flex: 3,
                            child: Text(
                              'FOLLOW-UP TRACK',
                              style: TextStyle(
                                color: Color(0xFF475569),
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: Text(
                              'NOTES',
                              style: TextStyle(
                                color: Color(0xFF475569),
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          SizedBox(width: 10),
                          SizedBox(
                            width: 70,
                            child: Text(
                              'ACTIONS',
                              style: TextStyle(
                                color: Color(0xFF475569),
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: Color(0xFFE2E8F0)),
                  ],
                ),
              ),
            ),

          // Table rows
          if (buyers.isEmpty)
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.all(40),
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(14),
                  ),
                  border: Border(
                    left: BorderSide(color: Color(0xFFE2E8F0)),
                    right: BorderSide(color: Color(0xFFE2E8F0)),
                    bottom: BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
                child: const Text(
                  'No buyers found matching your filters.',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, idx) => isMobile
                    ? _buildMobileTableRow(buyers[idx], idx, buyers.length, p)
                    : _buildTableRow(buyers[idx], idx, buyers.length, p),
                childCount: buyers.length,
              ),
            ),

          // Pagination Footer Bar
          SliverToBoxAdapter(child: _buildTablePaginationFooter(p)),
        ],
      ),
    );
  }

  /// Pagination Footer Bar matching Screenshot
  Widget _buildTablePaginationFooter(BuyerProvider p) {
    final totalItems = p.filteredBuyers.length;
    final start = p.startItemIndex;
    final end = p.endItemIndex;
    final currentPage = p.currentPage;
    final totalPages = p.totalPages;
    final rowsPerPage = p.rowsPerPage;

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(14)),
        border: Border(
          left: BorderSide(color: Color(0xFFE2E8F0)),
          right: BorderSide(color: Color(0xFFE2E8F0)),
          bottom: BorderSide(color: Color(0xFFE2E8F0)),
          top: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // Left: Showing X to Y of Z importers
          Text(
            totalItems == 0
                ? 'Showing 0 buyers'
                : 'Showing $start to $end of $totalItems buyers',
            style: const TextStyle(
              color: Color(0xFF475569),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),

          // Right Controls: Rows per page + Page Navigation Buttons
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Rows per page:',
                style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
              ),
              Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: [10, 20, 25, 50, 100, 200, -1].contains(rowsPerPage)
                        ? rowsPerPage
                        : 25,
                    isDense: true,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF0F172A),
                      fontWeight: FontWeight.bold,
                    ),
                    onChanged: (v) {
                      if (v != null) p.setRowsPerPage(v);
                    },
                    items: const [
                      DropdownMenuItem(value: 10, child: Text('10')),
                      DropdownMenuItem(value: 20, child: Text('20')),
                      DropdownMenuItem(value: 25, child: Text('25')),
                      DropdownMenuItem(value: 50, child: Text('50')),
                      DropdownMenuItem(value: 100, child: Text('100')),
                      DropdownMenuItem(value: 200, child: Text('200')),
                      DropdownMenuItem(value: -1, child: Text('All')),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Prev Button <
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: const Icon(Icons.chevron_left_rounded, size: 20),
                color: currentPage > 1
                    ? const Color(0xFF0F172A)
                    : const Color(0xFFCBD5E1),
                onPressed: currentPage > 1 ? () => p.previousPage() : null,
              ),
              const SizedBox(width: 6),

              // Page X of Y
              Text(
                'Page $currentPage of $totalPages',
                style: const TextStyle(
                  color: Color(0xFF0F172A),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 6),

              // Next Button >
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: const Icon(Icons.chevron_right_rounded, size: 20),
                color: currentPage < totalPages
                    ? const Color(0xFF0F172A)
                    : const Color(0xFFCBD5E1),
                onPressed: currentPage < totalPages ? () => p.nextPage() : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown({
    required String value,
    required String hint,
    required List<String> items,
    required void Function(String) onChanged,
    required Color color,
  }) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: items.contains(value) ? value : items.first,
          isDense: true,
          style: const TextStyle(fontSize: 12, color: Color(0xFF0F172A)),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
          items: items
              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
              .toList(),
        ),
      ),
    );
  }

  Widget _buildTableRow(Buyer b, int idx, int total, BuyerProvider p) {
    final isLast = idx == total - 1;
    final emails = b.email
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final phoneNumbers = b.phone
        .split(RegExp(r'[,;\n]\s*'))
        .map((p) => p.startsWith("'") ? p.substring(1).trim() : p.trim())
        .where((p) {
          final lower = p.toLowerCase();
          return p.isNotEmpty &&
              !lower.contains('#error') &&
              lower != 'n/a' &&
              p != '-' &&
              lower != 'null';
        })
        .toList();

    return Container(
      decoration: BoxDecoration(
        color: idx.isEven ? Colors.white : const Color(0xFFFAFAFC),
        border: Border(
          left: const BorderSide(color: Color(0xFFE2E8F0)),
          right: const BorderSide(color: Color(0xFFE2E8F0)),
          bottom: BorderSide(
            color: isLast ? const Color(0xFFE2E8F0) : const Color(0xFFF1F5F9),
          ),
        ),
        borderRadius: isLast
            ? const BorderRadius.vertical(bottom: Radius.circular(14))
            : null,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          // SR. NO. (clean sequential 1-based row index across active filter & pagination)
          SizedBox(
            width: 40,
            child: Text(
              '${p.startItemIndex > 0 ? p.startItemIndex + idx : idx + 1}',
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 10),

          // IMPORTER COMPANY
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        b.company,
                        style: const TextStyle(
                          color: Color(0xFF8B2C69),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: b.marketType.toLowerCase() == 'domestic'
                            ? CrmColors.domesticBg
                            : CrmColors.internationalBg,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        b.marketType.toLowerCase() == 'domestic'
                            ? 'Dom'
                            : 'Intl',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: b.marketType.toLowerCase() == 'domestic'
                              ? CrmColors.domesticGreen
                              : CrmColors.internationalBlue,
                        ),
                      ),
                    ),
                    if (b.connectionMethod.toLowerCase().contains('expo')) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF8B2C69).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: const Color(
                              0xFF8B2C69,
                            ).withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          '🎪 ${b.connectionMethod.replaceAll('Expo - ', '').trim()}',
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF8B2C69),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
                if (b.website.isNotEmpty && b.website != 'N/A')
                  InkWell(
                    onTap: () => UrlUtils.launchURL(b.website),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.link_rounded,
                          size: 11,
                          color: Color(0xFF009647),
                        ),
                        const SizedBox(width: 2),
                        Flexible(
                          child: Text(
                            b.website
                                .replaceAll('https://', '')
                                .replaceAll('http://', ''),
                            style: const TextStyle(
                              color: Color(0xFF009647),
                              fontSize: 10,
                              decoration: TextDecoration.underline,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // CONTACT EMAILS
          Expanded(
            flex: 3,
            child: emails.isEmpty
                ? const Text(
                    'No email',
                    style: TextStyle(
                      color: Colors.grey,
                      fontStyle: FontStyle.italic,
                      fontSize: 12,
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: emails
                        .toList()
                        .asMap()
                        .entries
                        .map(
                          (e) => Row(
                            children: [
                              const Icon(
                                Icons.check_box_rounded,
                                color: Color(0xFF2563EB),
                                size: 13,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: InkWell(
                                  onTap: () => UrlUtils.launchEmailComposer(
                                    email: e.value,
                                    companyName: b.company,
                                    isFirstEmail: b.firstEmailDate.isEmpty,
                                    followupCount: b.followupCount,
                                    context: context,
                                  ),
                                  child: Text(
                                    e.value,
                                    style: const TextStyle(
                                      color: Color(0xFF2563EB),
                                      fontSize: 11,
                                      decoration: TextDecoration.underline,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 3),
                              Tooltip(
                                message: 'Copy email',
                                child: InkWell(
                                  onTap: () {
                                    Clipboard.setData(
                                      ClipboardData(text: e.value),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Row(
                                          children: [
                                            const Icon(
                                              Icons.copy_rounded,
                                              color: Colors.white,
                                              size: 14,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                'Copied ${e.value} to clipboard!',
                                              ),
                                            ),
                                          ],
                                        ),
                                        backgroundColor: const Color(
                                          0xFF009647,
                                        ),
                                        duration: const Duration(seconds: 2),
                                        behavior: SnackBarBehavior.floating,
                                        width: 320,
                                      ),
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(4),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 2,
                                      vertical: 1,
                                    ),
                                    child: Icon(
                                      Icons.content_copy_rounded,
                                      size: 13,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: e.key == 0
                                      ? const Color(0xFFDCFCE7)
                                      : const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  e.key == 0 ? 'Primary' : 'Email ${e.key + 1}',
                                  style: TextStyle(
                                    color: e.key == 0
                                        ? const Color(0xFF15803D)
                                        : const Color(0xFF64748B),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 9,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                        .toList(),
                  ),
          ),
          const SizedBox(width: 10),

          // PHONE / WHATSAPP
          Expanded(
            flex: 3,
            child: phoneNumbers.isEmpty
                ? Text(
                    'No phone',
                    style: TextStyle(
                      color: Colors.grey.shade400,
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: phoneNumbers.asMap().entries.map((entry) {
                      final ph = entry.value;
                      final digits = ph.replaceAll(RegExp(r'\D'), '');
                      final hasWa = digits.length >= 7;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.phone_outlined,
                              size: 12,
                              color: Color(0xFF009647),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                ph,
                                style: const TextStyle(
                                  color: Color(0xFF0F172A),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Tooltip(
                              message: 'Copy phone',
                              child: InkWell(
                                onTap: () {
                                  Clipboard.setData(ClipboardData(text: ph));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Row(
                                        children: [
                                          const Icon(
                                            Icons.copy_rounded,
                                            color: Colors.white,
                                            size: 14,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'Copied $ph to clipboard!',
                                            ),
                                          ),
                                        ],
                                      ),
                                      backgroundColor: const Color(0xFF009647),
                                      duration: const Duration(seconds: 2),
                                      behavior: SnackBarBehavior.floating,
                                      width: 300,
                                    ),
                                  );
                                },
                                borderRadius: BorderRadius.circular(4),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 2,
                                    vertical: 1,
                                  ),
                                  child: Icon(
                                    Icons.content_copy_rounded,
                                    size: 12,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            ),
                            if (hasWa) ...[
                              const SizedBox(width: 4),
                              Tooltip(
                                message: 'Chat on WhatsApp',
                                child: InkWell(
                                  onTap: () => UrlUtils.launchURL(
                                    'https://wa.me/$digits',
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDCFCE7),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                        color: const Color(0xFF86EFAC),
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.chat_bubble_outline_rounded,
                                          size: 9,
                                          color: Color(0xFF15803D),
                                        ),
                                        SizedBox(width: 2),
                                        Text(
                                          'WA',
                                          style: TextStyle(
                                            color: Color(0xFF15803D),
                                            fontSize: 8,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          ),
          const SizedBox(width: 10),

          // FOLLOW-UP TRACK
          // FOLLOW-UP TRACK (3 Dates: Connected, First Email, Next Due +7 Days)
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Conn Date: ${b.connectionDate.isNotEmpty ? b.connectionDate : "—"}',
                  style: const TextStyle(
                    color: Color(0xFF475569),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '1st Email: ${b.firstEmailDate.isNotEmpty ? b.firstEmailDate : "Not Sent"}',
                  style: TextStyle(
                    color: b.firstEmailDate.isNotEmpty
                        ? const Color(0xFF15803D)
                        : const Color(0xFF64748B),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Next Due: ${b.nextDueDate.isNotEmpty ? b.nextDueDate : "—"}',
                  style: TextStyle(
                    color: b.nextDueDate.isNotEmpty
                        ? const Color(0xFFD97706)
                        : const Color(0xFF64748B),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // NOTES
          Expanded(
            flex: 2,
            child: Builder(
              builder: (_) {
                final cleanNote = b.notesWithoutContacts;
                return Text(
                  cleanNote.isEmpty ? 'No notes' : cleanNote,
                  style: TextStyle(
                    color: cleanNote.isEmpty
                        ? Colors.grey.shade400
                        : const Color(0xFF475569),
                    fontStyle: cleanNote.isEmpty
                        ? FontStyle.italic
                        : FontStyle.normal,
                    fontSize: 11,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                );
              },
            ),
          ),
          const SizedBox(width: 10),

          // ACTIONS
          SizedBox(
            width: 70,
            child: Row(
              children: [
                InkWell(
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (_) => BuyerDialog(
                        buyer: b,
                        onSave: (updated) => p.saveBuyer(updated),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(
                      Icons.edit_rounded,
                      size: 14,
                      color: Color(0xFF2563EB),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  onTap: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('Delete Buyer'),
                        content: Text(
                          'Delete "${b.company}"? This cannot be undone.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text(
                              'Delete',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                    );
                    if (ok == true) await p.deleteBuyer(b.id);
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(
                      Icons.delete_rounded,
                      size: 14,
                      color: Color(0xFFE11D48),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileTableRow(Buyer b, int index, int total, BuyerProvider p) {
    final emails = b.email
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final phoneNumbers = b.phone
        .split(RegExp(r'[,;\n]\s*'))
        .map((p) => p.startsWith("'") ? p.substring(1).trim() : p.trim())
        .where((p) {
          final lower = p.toLowerCase();
          return p.isNotEmpty &&
              !lower.contains('#error') &&
              lower != 'n/a' &&
              p != '-' &&
              lower != 'null';
        })
        .toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Sr. No. + Company Name + Edit/Delete Buttons
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF8B2C69).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '#${p.startItemIndex > 0 ? p.startItemIndex + index : index + 1}',
                  style: const TextStyle(
                    color: Color(0xFF8B2C69),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        b.company,
                        style: const TextStyle(
                          color: Color(0xFF8B2C69),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (b.connectionMethod.toLowerCase().contains('expo')) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF8B2C69).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: const Color(
                              0xFF8B2C69,
                            ).withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          '🎪 ${b.connectionMethod.replaceAll('Expo - ', '').trim()}',
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF8B2C69),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              InkWell(
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (_) => BuyerDialog(
                      buyer: b,
                      existingBuyers: p.buyers,
                      onSave: (updated) => p.saveBuyer(updated),
                    ),
                  );
                },
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: Color(0xFF2563EB),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                onTap: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Delete Buyer?'),
                      content: Text(
                        'Are you sure you want to delete "${b.company}"?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text(
                            'Delete',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    await p.deleteBuyer(b.id);
                  }
                },
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: Color(0xFFE11D48),
                  ),
                ),
              ),
            ],
          ),
          if (b.website.isNotEmpty && b.website != 'N/A') ...[
            const SizedBox(height: 4),
            InkWell(
              onTap: () => UrlUtils.launchURL(b.website),
              child: Text(
                b.website,
                style: const TextStyle(
                  color: Color(0xFF009647),
                  fontSize: 11,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
          const Divider(height: 16, color: Color(0xFFF1F5F9)),

          // Emails Column
          ...emails.map(
            (em) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  const Icon(
                    Icons.email_outlined,
                    size: 13,
                    color: Color(0xFF2563EB),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      em,
                      style: const TextStyle(
                        color: Color(0xFF2563EB),
                        fontSize: 12,
                        decoration: TextDecoration.underline,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: em));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('📋 Copied $em'),
                          duration: const Duration(seconds: 2),
                          width: 220,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    child: const Icon(
                      Icons.content_copy_rounded,
                      size: 13,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Phone Numbers Column (Mobile)
          if (phoneNumbers.isNotEmpty) ...[
            const SizedBox(height: 2),
            ...phoneNumbers.map((ph) {
              final digits = ph.replaceAll(RegExp(r'\D'), '');
              final hasWa = digits.length >= 7;
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    const Icon(
                      Icons.phone_outlined,
                      size: 13,
                      color: Color(0xFF009647),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        ph,
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: ph));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('📋 Copied $ph'),
                            duration: const Duration(seconds: 2),
                            width: 220,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      child: const Icon(
                        Icons.content_copy_rounded,
                        size: 13,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    if (hasWa) ...[
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: () =>
                            UrlUtils.launchURL('https://wa.me/$digits'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: const Color(0xFF86EFAC)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 10,
                                color: Color(0xFF15803D),
                              ),
                              SizedBox(width: 2),
                              Text(
                                'WA',
                                style: TextStyle(
                                  color: Color(0xFF15803D),
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ],

          const SizedBox(height: 8),

          // Date Track badges
          Wrap(
            spacing: 10,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(
                'Conn: ${b.connectionDate}',
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 10),
              ),
              Text(
                '1st: ${b.firstEmailDate.isNotEmpty ? b.firstEmailDate : "Not Sent"}',
                style: TextStyle(
                  color: b.firstEmailDate.isNotEmpty
                      ? const Color(0xFF15803D)
                      : const Color(0xFF64748B),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Due: ${b.nextDueDate.isNotEmpty ? b.nextDueDate : "—"}',
                style: TextStyle(
                  color: b.nextDueDate.isNotEmpty
                      ? const Color(0xFFD97706)
                      : const Color(0xFF64748B),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Action Buttons (Mobile)
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8B2C69),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 1,
                  ),
                  onPressed: () async {
                    await UrlUtils.handleSendEmailWithConfirmation(
                      context: context,
                      buyer: b,
                      provider: p,
                    );
                  },
                  icon: const Icon(Icons.send_rounded, size: 13),
                  label: Text(
                    b.actionButtonLabel,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
              if (phoneNumbers.isNotEmpty &&
                  phoneNumbers.first.replaceAll(RegExp(r'\D'), '').length >=
                      7) ...[
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF009647),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 1,
                  ),
                  onPressed: () => UrlUtils.launchURL(
                    'https://wa.me/${phoneNumbers.first.replaceAll(RegExp(r'\D'), '')}',
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 13),
                  label: const Text(
                    'WhatsApp',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  /// Modern Search Box with responsive clear & filter styling
  Widget _buildSearchBox(BuyerProvider p) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: const Color(0xFF8B2C69).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  Icons.search_rounded,
                  color: Color(0xFF8B2C69),
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'QUICK SEARCH BUYERS',
                style: TextStyle(
                  color: Color(0xFF0F172A),
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              if (p.searchQuery.isNotEmpty)
                Text(
                  '${p.filteredBuyers.length} matching',
                  style: const TextStyle(
                    color: Color(0xFF8B2C69),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 42,
            child: TextField(
              controller: _searchController,
              onChanged: p.setSearchQuery,
              style: const TextStyle(
                fontSize: 13.5,
                color: Color(0xFF0F172A),
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText:
                    'Search by Company, Website URL, Email, Phone, Country, or Notes...',
                hintStyle: TextStyle(
                  color: Colors.grey.shade400,
                  fontSize: 12.5,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 0,
                ),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: Color(0xFF94A3B8),
                ),
                suffixIcon: p.searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: Color(0xFF64748B),
                        ),
                        onPressed: () {
                          _searchController.clear();
                          p.setSearchQuery('');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: Color(0xFF8B2C69),
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
