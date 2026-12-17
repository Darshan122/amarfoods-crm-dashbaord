import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/buyer.dart';
import '../../providers/buyer_provider.dart';
import '../../utils/crm_theme.dart';
import '../../utils/dashboard_metrics.dart';
import '../../utils/ist_schedule.dart';
import '../buyer_detail_dialog.dart';
import '../buyer_dialog.dart';
import '../../services/url_utils.dart';
import 'crm_charts.dart';

/// Main executive CRM dashboard backed by real Firestore metrics,
/// clickable KPI cards, IST working-block status, follow-up hub, and charts.
class CrmDashboardHomeView extends StatefulWidget {
  final BuyerProvider provider;

  const CrmDashboardHomeView({super.key, required this.provider});

  @override
  State<CrmDashboardHomeView> createState() => _CrmDashboardHomeViewState();
}

class _CrmDashboardHomeViewState extends State<CrmDashboardHomeView> {
  String _followupTab =
      'overdue'; // 'overdue' | 'due_today' | 'upcoming' | 'completed'

  @override
  Widget build(BuildContext context) {
    final p = widget.provider;
    final m = p.metrics;
    final istNow = IstSchedule.nowIst();
    final activeBlock = IstSchedule.blockForTime(istNow);
    final todayKey = IstSchedule.todayKey();
    final todayTasks = p.plannerTasks
        .where((t) => t.scheduledDate == todayKey)
        .toList();
    final completedTasks = todayTasks.where((t) => t.isCompleted).length;
    final pendingTasks = todayTasks.where((t) => !t.isCompleted).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. LIVE IST WORKING BLOCK & SCHEDULE BANNER
          _buildScheduleStatusBanner(
            istNow,
            activeBlock,
            completedTasks,
            pendingTasks,
            p,
          ),
          const SizedBox(height: 14),

          // 1B. LIVE SAMPLE REMINDER STRIP (Due / Overdue + Active Tracking)
          if (p.samples.isNotEmpty) ...[
            _buildDashboardSampleReminderCard(p),
            const SizedBox(height: 14),
          ],

          // 1C. TODAY'S LIVE TIMETABLE STRIP (6 IST Blocks at a Glance)
          _buildDashboardTimetableStrip(istNow, p),
          const SizedBox(height: 20),

          // 2. MAIN SUMMARY CARDS (10 Clickable KPIs)
          const _SectionHeader(
            title: 'Executive Summary',
            subtitle:
                'Live Firebase totals — click any card to open filtered records',
            icon: Icons.dashboard_rounded,
            accentColor: CrmColors.navy,
          ),
          const SizedBox(height: 12),
          _buildResponsiveCardGrid(
            context,
            cards: [
              _KpiTileData(
                label: 'TOTAL COMPANIES',
                value: '${m.totalCompanies}',
                subtitle: 'All CRM accounts',
                icon: Icons.apartment_rounded,
                color: CrmColors.navy,
                onTap: () => p.openCompanyDatabase(market: 'All'),
              ),
              _KpiTileData(
                label: 'QUALIFIED LEADS',
                value: '${m.qualifiedLeads}',
                subtitle: 'Ready / interested buyers',
                icon: Icons.verified_rounded,
                color: CrmColors.internationalBlue,
                onTap: () => p.openCompanyDatabase(
                  market: 'All',
                  extraFilter: 'Qualified',
                ),
              ),
              _KpiTileData(
                label: 'NEW LEADS THIS MONTH',
                value: '${m.newLeadsThisMonth}',
                subtitle: DateFormat('MMMM yyyy').format(istNow),
                icon: Icons.fiber_new_rounded,
                color: const Color(0xFF0284C7),
                onTap: () => p.openCompanyDatabase(
                  market: 'All',
                  extraFilter: 'NewThisMonth',
                ),
              ),
              _KpiTileData(
                label: 'FOLLOW-UPS DUE TODAY',
                value: '${m.followupsDueToday}',
                subtitle: 'Scheduled today (IST)',
                icon: Icons.today_rounded,
                color: CrmColors.warningAmber,
                onTap: () => p.openFollowups(filterTab: 'followups'),
                actionLabel: m.followupsDueToday > 0 ? 'Set to 0' : null,
                actionOnTap: m.followupsDueToday > 0
                    ? () => _confirmClearAllFollowups(context, p)
                    : null,
              ),
              _KpiTileData(
                label: 'OVERDUE FOLLOW-UPS',
                value: '${m.overdueFollowups}',
                subtitle: m.overdueFollowups == 0
                    ? 'All caught up'
                    : 'Immediate action needed',
                icon: Icons.warning_amber_rounded,
                color: CrmColors.dangerRed,
                onTap: () => p.openFollowups(filterTab: 'overdue'),
                actionLabel: m.overdueFollowups > 0 ? 'Set to 0' : null,
                actionOnTap: m.overdueFollowups > 0
                    ? () => _confirmClearAllFollowups(context, p)
                    : null,
              ),
              _KpiTileData(
                label: 'ACTIVE RFQS',
                value: '${m.activeRfqs}',
                subtitle: 'Open product inquiries',
                icon: Icons.assignment_rounded,
                color: const Color(0xFF0F766E),
                onTap: () => p.openRfqs(statusFilter: 'Active', market: 'All'),
              ),
              _KpiTileData(
                label: 'OPEN QUOTATIONS',
                value: '${m.openQuotations}',
                subtitle: 'Awaiting confirmation',
                icon: Icons.request_quote_rounded,
                color: CrmColors.navyLight,
                onTap: () =>
                    p.openQuotations(statusFilter: 'Open', market: 'All'),
              ),
              _KpiTileData(
                label: 'WON ORDERS',
                value: '${m.wonOrders}',
                subtitle: 'Confirmed export + domestic',
                icon: Icons.task_alt_rounded,
                color: CrmColors.domesticGreen,
                onTap: () =>
                    p.openQuotations(statusFilter: 'Won', market: 'All'),
              ),
              _KpiTileData(
                label: 'LOST LEADS',
                value: '${m.lostLeads}',
                subtitle: 'Closed / no interest',
                icon: Icons.cancel_outlined,
                color: const Color(0xFF64748B),
                onTap: () =>
                    p.openCompanyDatabase(market: 'All', extraFilter: 'Lost'),
              ),
              _KpiTileData(
                label: 'CONFIRMED SALES VALUE',
                value:
                    '₹${NumberFormat('#,##0').format(m.confirmedSalesValueInr.round())}',
                subtitle: 'INR equivalent won value',
                icon: Icons.currency_rupee_rounded,
                color: CrmColors.domesticGreen,
                onTap: () =>
                    p.openQuotations(statusFilter: 'Won', market: 'All'),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // 3. SEPARATE INTERNATIONAL & DOMESTIC SALES PIPELINES
          LayoutBuilder(
            builder: (context, constraints) {
              final sideBySide = constraints.maxWidth >= 1050;
              final intlSection = _buildInternationalSection(p, m);
              final domSection = _buildDomesticSection(p, m);
              if (sideBySide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: intlSection),
                    const SizedBox(width: 16),
                    Expanded(child: domSection),
                  ],
                );
              }
              return Column(
                children: [intlSection, const SizedBox(height: 16), domSection],
              );
            },
          ),
          const SizedBox(height: 24),

          // 4. FOLLOW-UP SECTION (Overdue / Due Today / Upcoming / Completed)
          _buildFollowupHub(p, m),
          const SizedBox(height: 24),

          // 5. CHARTS & PIPELINE ANALYTICS (Real Firebase Data)
          const _SectionHeader(
            title: 'Sales & Pipeline Analytics',
            subtitle:
                'Monthly momentum, market comparison, geographies, and product demand',
            icon: Icons.insights_rounded,
            accentColor: CrmColors.navy,
          ),
          const SizedBox(height: 12),
          _buildChartsGrid(context, p, m),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildScheduleStatusBanner(
    DateTime istNow,
    WorkingBlock activeBlock,
    int completedTasks,
    int pendingTasks,
    BuyerProvider p,
  ) {
    final isLunch = activeBlock == WorkingBlock.lunchBreak;
    final isIntl = activeBlock == WorkingBlock.internationalSales;
    final isDom = activeBlock == WorkingBlock.domesticSales;

    final badgeColor = isIntl
        ? CrmColors.internationalBlue
        : isDom
        ? CrmColors.domesticGreen
        : isLunch
        ? CrmColors.warningAmber
        : CrmColors.navyLight;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: CrmColors.navy,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CrmColors.navyDark),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 820;
          final leftInfo = Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: badgeColor.withValues(alpha: 0.5)),
                ),
                child: Icon(
                  isLunch ? Icons.restaurant_rounded : Icons.schedule_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'CURRENT WORKING BLOCK',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${DateFormat('hh:mm a').format(istNow)} IST',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      IstSchedule.blockLabelForTime(istNow),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      IstSchedule.currentSubTaskHint(istNow),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          final rightActions = Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _BannerCountChip(
                label: 'Completed Tasks',
                value: '$completedTasks',
                color: CrmColors.domesticGreen,
              ),
              _BannerCountChip(
                label: 'Pending Tasks',
                value: '$pendingTasks',
                color: CrmColors.warningAmber,
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: CrmColors.navy,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () => p.setActiveTab(MainTab.dailyWorkArea),
                icon: const Icon(Icons.event_note_rounded, size: 16),
                label: const Text(
                  'Open Planner',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
              ),
            ],
          );

          if (isNarrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [leftInfo, const SizedBox(height: 14), rightActions],
            );
          }
          return Row(
            children: [
              Expanded(child: leftInfo),
              const SizedBox(width: 16),
              rightActions,
            ],
          );
        },
      ),
    );
  }

  Widget _buildDashboardSampleReminderCard(BuyerProvider p) {
    final dueSamples = p.samples.where((s) => s.needsFollowupNow).toList();
    final activeSamples = p.samples
        .where((s) => !s.isTerminal)
        .toList()
      ..sort((a, b) => a.nextFollowupDate.compareTo(b.nextFollowupDate));

    if (dueSamples.isEmpty && activeSamples.isEmpty) {
      return const SizedBox.shrink();
    }

    final isDue = dueSamples.isNotEmpty;
    final displayList = isDue ? dueSamples : activeSamples;
    final borderColor = isDue
        ? CrmColors.warningAmber.withValues(alpha: 0.65)
        : CrmColors.internationalBorder;
    final bgColor = isDue ? CrmColors.warningBg : const Color(0xFFF8FAFC);
    final accent = isDue ? CrmColors.warningAmber : CrmColors.internationalBlue;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < 680;
          final info = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.science_rounded, color: accent, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isDue
                          ? '${dueSamples.length} Sample Follow-Up(s) Due / Overdue Today'
                          : '${activeSamples.length} Active Sample(s) Tracked • Next Follow-Up Reminders',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: CrmColors.navy,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      displayList
                          .take(3)
                          .map((s) {
                            final dueLabel = s.nextFollowupDate.isNotEmpty
                                ? 'Follow-up ${s.nextFollowupDate}'
                                : s.stage;
                            return '${s.sampleCode} • ${s.companyName} (${s.stage} • $dueLabel)';
                          })
                          .join('   |   '),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: CrmColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          );

          final btn = ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: CrmColors.navy,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            onPressed: () =>
                p.openSamples(stageFilter: isDue ? 'Due' : 'All'),
            icon: const Icon(Icons.open_in_new_rounded, size: 15),
            label: Text(
              isDue ? 'Follow Up Samples' : 'Open Samples',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          );

          if (narrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [info, const SizedBox(height: 10), btn],
            );
          }
          return Row(
            children: [
              Expanded(child: info),
              const SizedBox(width: 12),
              btn,
            ],
          );
        },
      ),
    );
  }

  Widget _buildDashboardTimetableStrip(DateTime istNow, BuyerProvider p) {
    final mins = istNow.hour * 60 + istNow.minute;
    final blocks = [
      (
        time: '10:00–11:30 AM',
        title: 'SE Asia & GCC',
        sub: 'Inquiries, Samples & ID/MY/VN/UAE/SA',
        start: 10 * 60,
        end: 11 * 60 + 30,
        color: CrmColors.internationalBlue,
        bg: CrmColors.internationalBg,
      ),
      (
        time: '11:30 AM–1:00 PM',
        title: 'India Domestic',
        sub: 'WhatsApp, Calls & India Samples',
        start: 11 * 60 + 30,
        end: 13 * 60,
        color: CrmColors.domesticGreen,
        bg: CrmColors.domesticBg,
      ),
      (
        time: '1:00–2:00 PM',
        title: 'Lunch Break',
        sub: 'Blocked (0 Productive Hrs)',
        start: 13 * 60,
        end: 14 * 60,
        color: CrmColors.lunchSlate,
        bg: const Color(0xFFF1F5F9),
      ),
      (
        time: '2:00–3:00 PM',
        title: 'Research Only',
        sub: '8–10 BigTradeData + LinkedIn',
        start: 14 * 60,
        end: 15 * 60,
        color: CrmColors.internationalBlue,
        bg: CrmColors.internationalBg,
      ),
      (
        time: '3:00–5:30 PM',
        title: 'Germany, NL & UK',
        sub: 'Inquiries, COAs, Samples & EU/UK',
        start: 15 * 60,
        end: 17 * 60 + 30,
        color: CrmColors.internationalBlue,
        bg: CrmColors.internationalBg,
      ),
      (
        time: '5:30–7:00 PM',
        title: 'USA, Brazil & Close',
        sub: 'US/BR, Final Sweep & Sample AWBs',
        start: 17 * 60 + 30,
        end: 19 * 60,
        color: CrmColors.internationalBlue,
        bg: CrmColors.internationalBg,
      ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CrmColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.view_timeline_rounded,
                size: 17,
                color: CrmColors.navy,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Today’s Export Time Table (IST)',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: CrmColors.navy,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => p.setActiveTab(MainTab.dailyWorkArea),
                child: const Text('Full Playbook →'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 1150
                  ? 6
                  : constraints.maxWidth >= 720
                  ? 3
                  : 2;
              const spacing = 8.0;
              final tileWidth =
                  (constraints.maxWidth - (cols - 1) * spacing) / cols;

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: blocks.map((b) {
                  final isNow = mins >= b.start && mins < b.end;
                  return Container(
                    width: tileWidth,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isNow ? b.bg : const Color(0xFFFAFAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isNow ? b.color : CrmColors.border,
                        width: isNow ? 1.6 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                b.time,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: b.color,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isNow)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: b.color,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'NOW',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          b.title,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: CrmColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          b.sub,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: CrmColors.textMuted,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildInternationalSection(BuyerProvider p, DashboardMetrics m) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CrmColors.internationalBorder, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: CrmColors.internationalBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.public_rounded,
                  color: CrmColors.internationalBlue,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'International Sales (Export)',
                      style: TextStyle(
                        color: CrmColors.internationalBlue,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      '10:00–11:30 AM SE Asia/GCC • 2:00–7:00 PM EU/UK/USA',
                      style: TextStyle(
                        color: CrmColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => p.openCompanyDatabase(market: 'International'),
                child: const Text('View Pipeline →'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildCompactKpiGrid([
            _KpiTileData(
              label: 'INTL COMPANIES',
              value: '${m.intlTotalCompanies}',
              subtitle: 'Export accounts',
              icon: Icons.business_rounded,
              color: CrmColors.internationalBlue,
              onTap: () => p.openCompanyDatabase(market: 'International'),
            ),
            _KpiTileData(
              label: 'QUALIFIED INTL',
              value: '${m.intlQualifiedLeads}',
              subtitle: 'Qualified export leads',
              icon: Icons.verified_outlined,
              color: CrmColors.internationalBlue,
              onTap: () => p.openCompanyDatabase(
                market: 'International',
                extraFilter: 'Qualified',
              ),
            ),
            _KpiTileData(
              label: 'DECISION-MAKERS',
              value: '${m.intlDecisionMakers}',
              subtitle: 'Identified contacts',
              icon: Icons.badge_outlined,
              color: CrmColors.internationalBlue,
              onTap: () => p.openContacts(market: 'International'),
            ),
            _KpiTileData(
              label: 'CONTACTED',
              value: '${m.intlCompaniesContacted}',
              subtitle: 'Outreach initiated',
              icon: Icons.mark_email_read_outlined,
              color: CrmColors.internationalBlue,
              onTap: () => p.openCompanyDatabase(
                market: 'International',
                extraFilter: 'Contacted',
              ),
            ),
            _KpiTileData(
              label: 'REPLIES RECEIVED',
              value: '${m.intlRepliesReceived}',
              subtitle: 'Buyer responses',
              icon: Icons.forum_outlined,
              color: CrmColors.internationalBlue,
              onTap: () => p.openCompanyDatabase(
                market: 'International',
                extraFilter: 'Replied',
              ),
            ),
            _KpiTileData(
              label: 'ACTIVE RFQS',
              value: '${m.intlActiveRfqs}',
              subtitle: 'Export inquiries',
              icon: Icons.assignment_outlined,
              color: CrmColors.internationalBlue,
              onTap: () =>
                  p.openRfqs(statusFilter: 'Active', market: 'International'),
            ),
            _KpiTileData(
              label: 'OPEN QUOTATIONS',
              value: '${m.intlOpenQuotations}',
              subtitle: 'FOB / CIF / CFR open',
              icon: Icons.request_quote_outlined,
              color: CrmColors.internationalBlue,
              onTap: () => p.openQuotations(
                statusFilter: 'Open',
                market: 'International',
              ),
            ),
            _KpiTileData(
              label: 'CONFIRMED ORDERS',
              value: '${m.intlConfirmedExportOrders}',
              subtitle: 'Won export orders',
              icon: Icons.local_shipping_outlined,
              color: CrmColors.internationalBlue,
              onTap: () => p.openQuotations(
                statusFilter: 'Won',
                market: 'International',
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildDomesticSection(BuyerProvider p, DashboardMetrics m) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CrmColors.domesticBorder, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: CrmColors.domesticBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  color: CrmColors.domesticGreen,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Domestic Sales (India)',
                      style: TextStyle(
                        color: CrmColors.domesticGreen,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      '11:30 AM – 1:00 PM IST • Masala, Namkeen, Spice & Food Processors',
                      style: TextStyle(
                        color: CrmColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => p.openCompanyDatabase(market: 'Domestic'),
                child: const Text('View Pipeline →'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildCompactKpiGrid([
            _KpiTileData(
              label: 'DOMESTIC COMPANIES',
              value: '${m.domTotalCompanies}',
              subtitle: 'India accounts',
              icon: Icons.business_rounded,
              color: CrmColors.domesticGreen,
              onTap: () => p.openCompanyDatabase(market: 'Domestic'),
            ),
            _KpiTileData(
              label: 'QUALIFIED DOMESTIC',
              value: '${m.domQualifiedLeads}',
              subtitle: 'Qualified India leads',
              icon: Icons.verified_outlined,
              color: CrmColors.domesticGreen,
              onTap: () => p.openCompanyDatabase(
                market: 'Domestic',
                extraFilter: 'Qualified',
              ),
            ),
            _KpiTileData(
              label: 'DECISION-MAKERS',
              value: '${m.domDecisionMakers}',
              subtitle: 'Identified contacts',
              icon: Icons.badge_outlined,
              color: CrmColors.domesticGreen,
              onTap: () => p.openContacts(market: 'Domestic'),
            ),
            _KpiTileData(
              label: 'CONTACTED',
              value: '${m.domCompaniesContacted}',
              subtitle: 'Outreach initiated',
              icon: Icons.mark_email_read_outlined,
              color: CrmColors.domesticGreen,
              onTap: () => p.openCompanyDatabase(
                market: 'Domestic',
                extraFilter: 'Contacted',
              ),
            ),
            _KpiTileData(
              label: 'CALLS MADE',
              value: '${m.domCallsMade}',
              subtitle: 'Logged domestic calls',
              icon: Icons.call_outlined,
              color: CrmColors.domesticGreen,
              onTap: () => p.setActiveTab(MainTab.activityLog),
            ),
            _KpiTileData(
              label: 'REPLIES RECEIVED',
              value: '${m.domRepliesReceived}',
              subtitle: 'Buyer responses',
              icon: Icons.forum_outlined,
              color: CrmColors.domesticGreen,
              onTap: () => p.openCompanyDatabase(
                market: 'Domestic',
                extraFilter: 'Replied',
              ),
            ),
            _KpiTileData(
              label: 'ACTIVE RFQS',
              value: '${m.domActiveRfqs}',
              subtitle: 'Domestic inquiries',
              icon: Icons.assignment_outlined,
              color: CrmColors.domesticGreen,
              onTap: () =>
                  p.openRfqs(statusFilter: 'Active', market: 'Domestic'),
            ),
            _KpiTileData(
              label: 'OPEN QUOTATIONS',
              value: '${m.domOpenQuotations}',
              subtitle: 'Ex-Factory / FOR open',
              icon: Icons.request_quote_outlined,
              color: CrmColors.domesticGreen,
              onTap: () =>
                  p.openQuotations(statusFilter: 'Open', market: 'Domestic'),
            ),
            _KpiTileData(
              label: 'CONFIRMED ORDERS',
              value: '${m.domConfirmedOrders}',
              subtitle: 'Won domestic orders',
              icon: Icons.inventory_rounded,
              color: CrmColors.domesticGreen,
              onTap: () =>
                  p.openQuotations(statusFilter: 'Won', market: 'Domestic'),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildFollowupHub(BuyerProvider p, DashboardMetrics m) {
    final List<Buyer> currentList;
    switch (_followupTab) {
      case 'due_today':
        currentList = m.dueTodayFollowupList;
        break;
      case 'upcoming':
        currentList = m.upcomingFollowupList;
        break;
      case 'completed':
        currentList = m.completedFollowupList;
        break;
      case 'overdue':
      default:
        currentList = m.overdueFollowupList;
    }

    final displayRows = currentList.take(12).toList();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CrmColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.track_changes_rounded,
                    color: CrmColors.navy,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Follow-Up Tracker',
                          style: TextStyle(
                            color: CrmColors.textPrimary,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Company, contact person, market, product, last contact, next follow-up & priority',
                          style: TextStyle(
                            color: CrmColors.textMuted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _FollowupTabChip(
                    label: 'Overdue (${m.overdueFollowupList.length})',
                    isSelected: _followupTab == 'overdue',
                    color: CrmColors.dangerRed,
                    onTap: () => setState(() => _followupTab = 'overdue'),
                  ),
                  _FollowupTabChip(
                    label: 'Due Today (${m.dueTodayFollowupList.length})',
                    isSelected: _followupTab == 'due_today',
                    color: CrmColors.warningAmber,
                    onTap: () => setState(() => _followupTab = 'due_today'),
                  ),
                  _FollowupTabChip(
                    label: 'Upcoming (${m.upcomingFollowupList.length})',
                    isSelected: _followupTab == 'upcoming',
                    color: CrmColors.internationalBlue,
                    onTap: () => setState(() => _followupTab = 'upcoming'),
                  ),
                  _FollowupTabChip(
                    label: 'Completed (${m.completedFollowupList.length})',
                    isSelected: _followupTab == 'completed',
                    color: CrmColors.domesticGreen,
                    onTap: () => setState(() => _followupTab = 'completed'),
                  ),
                  if (m.overdueFollowupList.isNotEmpty ||
                      m.dueTodayFollowupList.isNotEmpty ||
                      m.upcomingFollowupList.isNotEmpty)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: CrmColors.dangerRed,
                        side: const BorderSide(color: CrmColors.dangerRed),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                      ),
                      onPressed: () => _confirmClearAllFollowups(context, p),
                      icon: const Icon(Icons.clear_all_rounded, size: 15),
                      label: const Text(
                        'Clear All Follow-Ups to 0',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (displayRows.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 28),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: CrmColors.canvas,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'No follow-up records in this category.',
                style: TextStyle(color: CrmColors.textMuted, fontSize: 13),
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 920),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: CrmColors.canvas,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(8),
                        ),
                        border: Border.all(color: CrmColors.border),
                      ),
                      child: const Row(
                        children: [
                          SizedBox(
                            width: 190,
                            child: Text('COMPANY', style: _thStyle),
                          ),
                          SizedBox(
                            width: 140,
                            child: Text('CONTACT PERSON', style: _thStyle),
                          ),
                          SizedBox(
                            width: 110,
                            child: Text('MARKET', style: _thStyle),
                          ),
                          SizedBox(
                            width: 150,
                            child: Text('PRODUCT', style: _thStyle),
                          ),
                          SizedBox(
                            width: 105,
                            child: Text('LAST CONTACT', style: _thStyle),
                          ),
                          SizedBox(
                            width: 105,
                            child: Text('NEXT FOLLOW-UP', style: _thStyle),
                          ),
                          SizedBox(
                            width: 85,
                            child: Text('PRIORITY', style: _thStyle),
                          ),
                          SizedBox(
                            width: 100,
                            child: Text('ACTION', style: _thStyle),
                          ),
                        ],
                      ),
                    ),
                    ...displayRows.map((b) => _buildFollowupRow(context, p, b)),
                  ],
                ),
              ),
            ),
          if (currentList.length > 12) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => p.openFollowups(filterTab: _followupTab),
                icon: const Icon(Icons.open_in_new_rounded, size: 15),
                label: Text(
                  'View all ${currentList.length} records in Follow-up Queue',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmClearAllFollowups(
    BuildContext context,
    BuyerProvider p,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear All Buyer Follow-Ups to 0'),
        content: const Text(
          'Clear all pending follow-up dates across existing buyers so Overdue, Due Today, and Upcoming become 0? '
          'No companies or sales records will be deleted, and new follow-ups you schedule later will still track.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: CrmColors.navy,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear All to 0'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final cleared = await p.clearAllFollowups();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Cleared follow-up dates on $cleared buyer(s). All follow-ups are now 0.',
          ),
          backgroundColor: CrmColors.domesticGreen,
        ),
      );
    }
  }

  Widget _buildFollowupRow(BuildContext context, BuyerProvider p, Buyer b) {
    final isDom = b.isDomestic;
    final marketColor = isDom
        ? CrmColors.domesticGreen
        : CrmColors.internationalBlue;
    final prioColor = b.priority == 'High'
        ? CrmColors.dangerRed
        : b.priority == 'Low'
        ? CrmColors.textMuted
        : CrmColors.warningAmber;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          left: BorderSide(color: CrmColors.border),
          right: BorderSide(color: CrmColors.border),
          bottom: BorderSide(color: CrmColors.border),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 190,
            child: InkWell(
              onTap: () => showDialog(
                context: context,
                builder: (_) => BuyerDetailDialog(
                  buyer: b,
                  provider: p,
                  onEdit: () {
                    Navigator.pop(context);
                    showDialog(
                      context: context,
                      builder: (_) => BuyerDialog(
                        buyer: b,
                        existingBuyers: p.buyers,
                        onSave: (u) => p.saveBuyer(u),
                      ),
                    );
                  },
                  onSendFollowup: () {
                    Navigator.pop(context);
                    UrlUtils.handleSendEmailWithConfirmation(
                      context: context,
                      buyer: b,
                      provider: p,
                    );
                  },
                ),
              ),
              child: Text(
                b.company,
                style: const TextStyle(
                  color: CrmColors.navy,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          SizedBox(
            width: 140,
            child: Text(
              b.primaryContactName,
              style: const TextStyle(
                color: CrmColors.textSecondary,
                fontSize: 12,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(
            width: 110,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: marketColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  b.marketType,
                  style: TextStyle(
                    color: marketColor,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 150,
            child: Text(
              b.primaryProduct,
              style: const TextStyle(
                color: CrmColors.textSecondary,
                fontSize: 12,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(
            width: 105,
            child: Text(
              b.effectiveLastContactDate.isEmpty
                  ? '—'
                  : b.effectiveLastContactDate,
              style: const TextStyle(
                color: CrmColors.textMuted,
                fontSize: 11.5,
              ),
            ),
          ),
          SizedBox(
            width: 105,
            child: Text(
              b.nextDueDate.isEmpty ? '—' : b.nextDueDate,
              style: const TextStyle(
                color: CrmColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 11.5,
              ),
            ),
          ),
          SizedBox(
            width: 85,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: prioColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  b.priority,
                  style: TextStyle(
                    color: prioColor,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 100,
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 16,
                    color: CrmColors.navy,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 30,
                    minHeight: 30,
                  ),
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => BuyerDialog(
                      buyer: b,
                      existingBuyers: p.buyers,
                      onSave: (u) => p.saveBuyer(u),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Mark Follow-Up Sent',
                  icon: const Icon(
                    Icons.check_circle_outline,
                    size: 17,
                    color: CrmColors.domesticGreen,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 30,
                    minHeight: 30,
                  ),
                  onPressed: () => p.markEmailSent(b.id, targetBuyer: b),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartsGrid(
    BuildContext context,
    BuyerProvider p,
    DashboardMetrics m,
  ) {
    final chartWidgets = [
      MarketSplitChartCard(
        internationalCount: m.intlTotalCompanies,
        domesticCount: m.domTotalCompanies,
        onTapInternational: () =>
            p.openCompanyDatabase(market: 'International'),
        onTapDomestic: () => p.openCompanyDatabase(market: 'Domestic'),
      ),
      MonthlyTrendChartCard(
        title: 'Monthly Lead Generation',
        subtitle:
            'New International vs Domestic companies added (last 6 months)',
        points: m.monthlyLeadGeneration,
      ),
      MonthlyTrendChartCard(
        title: 'Monthly RFQs',
        subtitle: 'Buyer product requirements logged per month',
        points: m.monthlyRfqs,
      ),
      MonthlyTrendChartCard(
        title: 'Monthly Quotations',
        subtitle: 'Commercial quotes issued per month',
        points: m.monthlyQuotations,
      ),
      MonthlyTrendChartCard(
        title: 'Monthly Orders',
        subtitle: 'Confirmed won orders per month',
        points: m.monthlyOrders,
      ),
      MonthlyTrendChartCard(
        title: 'Monthly Sales Value',
        subtitle: 'Confirmed order value in INR equivalent',
        points: m.monthlySalesValueInr,
        isCurrencyInr: true,
      ),
      RankedBarListCard(
        title: 'Country-wise Leads',
        subtitle: 'International buyer distribution by country',
        icon: Icons.flag_outlined,
        barColor: CrmColors.internationalBlue,
        items: m.countryWiseLeads,
        emptyMessage:
            'Add countries to International companies to see distribution.',
      ),
      RankedBarListCard(
        title: 'State-wise Leads',
        subtitle: 'Domestic buyer distribution by Indian state',
        icon: Icons.location_on_outlined,
        barColor: CrmColors.domesticGreen,
        items: m.stateWiseLeads,
        emptyMessage: 'Add states to Domestic companies to see distribution.',
      ),
      RankedBarListCard(
        title: 'Product-wise Requirements',
        subtitle: 'Top requested products across RFQs & buyers',
        icon: Icons.inventory_2_outlined,
        barColor: CrmColors.navy,
        items: m.productWiseRequirements,
        showProductSourceLegend: true,
        emptyMessage: 'Tag buyer products or add RFQs to view product demand.',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 1150 ? 2 : 1;
        if (cols == 1) {
          return Column(
            children: [
              for (int i = 0; i < chartWidgets.length; i++) ...[
                if (i > 0) const SizedBox(height: 16),
                chartWidgets[i],
              ],
            ],
          );
        }
        final rows = <Widget>[];
        for (int i = 0; i < chartWidgets.length; i += 2) {
          rows.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: chartWidgets[i]),
                const SizedBox(width: 16),
                Expanded(
                  child: i + 1 < chartWidgets.length
                      ? chartWidgets[i + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          );
          if (i + 2 < chartWidgets.length) {
            rows.add(const SizedBox(height: 16));
          }
        }
        return Column(children: rows);
      },
    );
  }

  Widget _buildResponsiveCardGrid(
    BuildContext context, {
    required List<_KpiTileData> cards,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final cols = width >= 1200 ? 5 : (width >= 760 ? 3 : 2);
        return _buildGridRows(cards, cols);
      },
    );
  }

  Widget _buildCompactKpiGrid(List<_KpiTileData> cards) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 520 ? 3 : 2;
        return _buildGridRows(cards, cols);
      },
    );
  }

  Widget _buildGridRows(List<_KpiTileData> cards, int cols) {
    final rows = <Widget>[];
    for (int i = 0; i < cards.length; i += cols) {
      rows.add(
        Row(
          children: [
            for (int c = 0; c < cols; c++) ...[
              if (c > 0) const SizedBox(width: 10),
              Expanded(
                child: i + c < cards.length
                    ? _KpiTile(data: cards[i + c])
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      );
      if (i + cols < cards.length) {
        rows.add(const SizedBox(height: 10));
      }
    }
    return Column(children: rows);
  }

  static const TextStyle _thStyle = TextStyle(
    color: CrmColors.textSecondary,
    fontSize: 10.5,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.4,
  );
}

class _KpiTileData {
  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String? actionLabel;
  final VoidCallback? actionOnTap;

  const _KpiTileData({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    this.actionLabel,
    this.actionOnTap,
  });
}

class _KpiTile extends StatelessWidget {
  final _KpiTileData data;
  const _KpiTile({required this.data});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: data.onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: CrmColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: data.color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Icon(data.icon, size: 15, color: data.color),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    data.label,
                    style: TextStyle(
                      color: data.color,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    data.value,
                    style: const TextStyle(
                      color: CrmColors.textPrimary,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (data.actionLabel != null && data.actionOnTap != null)
                  InkWell(
                    onTap: data.actionOnTap,
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: data.color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: data.color.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        data.actionLabel!,
                        style: TextStyle(
                          color: data.color,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              data.subtitle,
              style: const TextStyle(
                color: CrmColors.textMuted,
                fontSize: 10.5,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: accentColor, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: CrmColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  color: CrmColors.textMuted,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BannerCountChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _BannerCountChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color == CrmColors.domesticGreen
                  ? const Color(0xFF4ADE80)
                  : const Color(0xFFFBBF24),
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _FollowupTabChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _FollowupTabChip({
    required this.label,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.12) : CrmColors.canvas,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? color : CrmColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? color : CrmColors.textSecondary,
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
