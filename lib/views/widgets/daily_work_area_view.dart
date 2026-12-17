import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/buyer.dart';
import '../../models/planner_task.dart';
import '../../providers/buyer_provider.dart';
import '../../utils/crm_theme.dart';
import '../../utils/ist_schedule.dart';
import '../buyer_dialog.dart';
import 'email_work_section.dart';

/// Tasks & Planner module:
/// 1) IST Daily Schedule Planner (10 AM–1 PM International, 1–2 PM Lunch Blocked, 2–7 PM Domestic)
/// 2) Follow-Up Execution Queue (Overdue, Due Today, Upcoming, Completed + Outreach Email/LinkedIn Queue)
class DailyWorkAreaView extends StatefulWidget {
  final BuyerProvider provider;

  const DailyWorkAreaView({super.key, required this.provider});

  @override
  State<DailyWorkAreaView> createState() => _DailyWorkAreaViewState();
}

class _DailyWorkAreaViewState extends State<DailyWorkAreaView> {
  int _sectionIndex =
      0; // 0: Schedule Planner, 1: Outreach Queue (EmailWorkSection)
  String _selectedDate = IstSchedule.todayKey();

  @override
  Widget build(BuildContext context) {
    final p = widget.provider;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: CrmColors.border)),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ModePill(
                    label: 'IST Schedule Planner',
                    icon: Icons.schedule_rounded,
                    isActive: _sectionIndex == 0,
                    onTap: () => setState(() => _sectionIndex = 0),
                  ),
                  _ModePill(
                    label:
                        'Outreach & Follow-Up Queue (${p.overdueBuyers.length + p.followupTodayBuyers.length})',
                    icon: Icons.mark_email_read_outlined,
                    isActive: _sectionIndex == 1,
                    onTap: () => setState(() => _sectionIndex = 1),
                  ),
                ],
              ),
              if (_sectionIndex == 0)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CrmColors.navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () => _showScheduleTaskDialog(context, p),
                  icon: const Icon(Icons.add_task_rounded, size: 16),
                  label: const Text(
                    'Schedule Task',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: _sectionIndex == 1
              ? EmailWorkSection(provider: p)
              : _buildPlannerBody(context, p),
        ),
      ],
    );
  }

  Widget _buildPlannerBody(BuildContext context, BuyerProvider p) {
    final istNow = IstSchedule.nowIst();
    final activeBlock = IstSchedule.blockForTime(istNow);
    final tasksForDate =
        p.plannerTasks.where((t) => t.scheduledDate == _selectedDate).toList()
          ..sort(
            (a, b) => (a.startHour * 60 + a.startMinute).compareTo(
              b.startHour * 60 + b.startMinute,
            ),
          );

    final intlTasks = tasksForDate
        .where((t) => t.marketType == 'International')
        .toList();
    final morningIntlTasks = intlTasks
        .where((t) => t.startHour < IstSchedule.lunchStartHour)
        .toList();
    final afternoonIntlTasks = intlTasks
        .where((t) => t.startHour >= IstSchedule.afternoonIntlStartHour)
        .toList();
    final domTasks = tasksForDate
        .where((t) => t.marketType == 'Domestic')
        .toList();

    final completedCount = tasksForDate.where((t) => t.isCompleted).length;
    final pendingCount = tasksForDate.where((t) => !t.isCompleted).length;
    final productiveMinutes = IstSchedule.calculateProductiveMinutes(
      tasksForDate.map(
        (t) => (hour: t.startHour, durationMinutes: t.durationMinutes),
      ),
    );

    final m = p.metrics;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: CrmColors.border),
            ),
            child: Wrap(
              spacing: 16,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.access_time_filled_rounded,
                          color: CrmColors.navy,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Active Block: ${IstSchedule.blockLabelForTime(istNow)}',
                            style: const TextStyle(
                              color: CrmColors.navy,
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Timezone: Asia/Kolkata (IST) • Now ${DateFormat('dd MMM yyyy, hh:mm a').format(istNow)}',
                      style: const TextStyle(
                        color: CrmColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _PlannerStatPill(
                      label: 'Completed',
                      value: '$completedCount',
                      color: CrmColors.domesticGreen,
                    ),
                    _PlannerStatPill(
                      label: 'Pending',
                      value: '$pendingCount',
                      color: CrmColors.warningAmber,
                    ),
                    _PlannerStatPill(
                      label: 'Productive Planned',
                      value: '${(productiveMinutes / 60).toStringAsFixed(1)}h',
                      color: CrmColors.navy,
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final initial =
                            DateTime.tryParse(_selectedDate) ?? istNow;
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: initial,
                          firstDate: DateTime(2024),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setState(
                            () => _selectedDate = DateFormat(
                              'yyyy-MM-dd',
                            ).format(picked),
                          );
                        }
                      },
                      icon: const Icon(Icons.calendar_today_rounded, size: 14),
                      label: Text(_selectedDate),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          if (p.sampleFollowupAlertCount > 0) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: CrmColors.warningBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: CrmColors.warningAmber.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.science_rounded,
                    color: CrmColors.warningAmber,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${p.sampleFollowupAlertCount} Sample Follow-Up(s) Due / Overdue',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: CrmColors.navy,
                          ),
                        ),
                        Text(
                          p.samples
                              .where((s) => s.needsFollowupNow)
                              .take(3)
                              .map(
                                (s) =>
                                    '${s.sampleCode} (${s.companyName} • ${s.isInternational ? "10–11:30 AM & 2–7 PM Intl" : "11:30 AM–1 PM Dom"})',
                              )
                              .join('  |  '),
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: CrmColors.textSecondary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: CrmColors.navy,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => p.openSamples(stageFilter: 'Due'),
                    child: const Text('Open Samples'),
                  ),
                ],
              ),
            ),
          ],

          _ScheduleBlockCard(
            title:
                '10:00 AM – 11:30 AM IST  •  International Sales (SE Asia & GCC)',
            subtitle:
                'Indonesia, Malaysia, Vietnam, UAE & Saudi outreach + follow-ups (Blue Block)',
            accentColor: CrmColors.internationalBlue,
            bgColor: CrmColors.internationalBg,
            isActiveNow:
                activeBlock == WorkingBlock.internationalSales &&
                istNow.hour < IstSchedule.lunchStartHour,
            tasks: morningIntlTasks,
            onAddTask: () => _showScheduleTaskDialog(
              context,
              p,
              defaultMarket: 'International',
              defaultHour: 10,
            ),
            onToggleTask: p.togglePlannerTaskStatus,
            onDeleteTask: p.deletePlannerTask,
          ),
          const SizedBox(height: 14),

          _ScheduleBlockCard(
            title: '11:30 AM – 1:00 PM IST  •  Domestic Sales (India)',
            subtitle:
                'Indian masala, namkeen, spice & processor accounts (Green Block)',
            accentColor: CrmColors.domesticGreen,
            bgColor: CrmColors.domesticBg,
            isActiveNow: activeBlock == WorkingBlock.domesticSales,
            tasks: domTasks,
            onAddTask: () => _showScheduleTaskDialog(
              context,
              p,
              defaultMarket: 'Domestic',
              defaultHour: 11,
            ),
            onToggleTask: p.togglePlannerTaskStatus,
            onDeleteTask: p.deletePlannerTask,
          ),
          const SizedBox(height: 14),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: activeBlock == WorkingBlock.lunchBreak
                    ? CrmColors.warningAmber
                    : const Color(0xFFCBD5E1),
                width: activeBlock == WorkingBlock.lunchBreak ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.restaurant_rounded,
                  color: CrmColors.lunchSlate,
                  size: 20,
                ),
                const SizedBox(width: 12),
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
                            '1:00 PM – 2:00 PM IST  •  Lunch Break',
                            style: TextStyle(
                              color: CrmColors.textPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: CrmColors.lunchSlate.withValues(
                                alpha: 0.14,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'BLOCKED • 0 PRODUCTIVE HRS',
                              style: TextStyle(
                                color: CrmColors.lunchSlate,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Normal sales tasks cannot be scheduled during lunch break and lunch is excluded from productive time.',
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
          ),
          const SizedBox(height: 14),

          _ScheduleBlockCard(
            title:
                '2:00 PM – 7:00 PM IST  •  International Sales (Research, EU, UK & USA)',
            subtitle:
                '2:00–3:00 BigTradeData & LinkedIn (8–10 buyers)  •  3:00–5:30 Europe & UK (5–8 emails)  •  5:30–7:00 USA & Samples (5–6 emails)',
            accentColor: CrmColors.internationalBlue,
            bgColor: CrmColors.internationalBg,
            isActiveNow:
                activeBlock == WorkingBlock.internationalSales &&
                istNow.hour >= IstSchedule.afternoonIntlStartHour,
            tasks: afternoonIntlTasks,
            onAddTask: () => _showScheduleTaskDialog(
              context,
              p,
              defaultMarket: 'International',
              defaultHour: 14,
            ),
            onToggleTask: p.togglePlannerTaskStatus,
            onDeleteTask: p.deletePlannerTask,
          ),
          const SizedBox(height: 18),

          _buildDailyExportPlaybookCard(),
          const SizedBox(height: 22),

          _buildQuickFollowupSummary(
            context,
            p,
            m.overdueFollowupList,
            m.dueTodayFollowupList,
            m.upcomingFollowupList,
          ),
        ],
      ),
    );
  }

  Widget _buildDailyExportPlaybookCard() {
    const slots = [
      (
        time: '10:00 – 11:30 AM IST',
        market:
            'Indonesia (8:30–10 AM) • Malaysia (12:30–2 PM) • Vietnam (11:30 AM–1 PM) • United Arab Emirates (8:30–10 AM) • Saudi Arabia (7:30–9 AM, Sun–Thu)',
        products:
            'ID/MY/VN: AF-10 Garlic Powder (07129020), AF-06 Garlic Flakes (07129030), AF-09 Garlic Granules (07129040), AF-05 White Onion Powder (07122000), AF-01 White Onion Flakes (07122000)  |  UAE/SA: AF-44 Crispy Fried Onion (Birista), AF-05, AF-10 + Mixed FCL AF-38 Cumin (09093129) & AF-46 White Sesame (12074090)',
        count:
            '100% overnight inquiries + Asia/GCC sample checks + 100% Due Today + 5–7 new emails + 5 LinkedIn + 2–3 WhatsApp (Day 15)',
        action:
            '10:00–10:25 Inquiries & Samples | 10:25–10:55 Due Follow-Ups | 10:55–11:30 New Outreach (+4d Next Due).',
        isIntl: true,
      ),
      (
        time: '11:30 AM – 1:00 PM IST',
        market: 'India — Domestic Sales (Gujarat, Maharashtra, Delhi, South India)',
        products:
            'AF-12..AF-16 Red Onion, AF-17..AF-21 Pink Onion, AF-01..AF-05 White Onion, AF-06..AF-10 Garlic, AF-44 Crispy Fried Onion (Birista)',
        count:
            '100% domestic WhatsApp/email inquiries + 8–10 calls + domestic sample follow-ups',
        action:
            '11:30–12:00 Inquiries & Domestic Samples (5 Checks) | 12:00–1:00 Calls, Quotes & Activity Log.',
        isIntl: false,
      ),
      (
        time: '1:00 – 2:00 PM IST',
        market: 'Lunch Break (Blocked • 0 Productive Hrs)',
        products: '—',
        count: 'No outreach or scheduling',
        action:
            'Step away from desk and recharge for afternoon Europe/UK & Americas blocks.',
        isIntl: false,
      ),
      (
        time: '2:00 – 3:00 PM IST',
        market: 'Research Only — Current Week Target Countries (No Sending)',
        products: 'Only 2–3 Focus HSN Codes matching this week’s sprint',
        count:
            '8–10 active buyers from BigTradeData + 10–15 decision-makers (+ Add Person) + 10 plain LinkedIn invites',
        action:
            '2:00–2:30 BigTradeData India-import verification | 2:30–3:00 LinkedIn Procurement/Purchasing/R&D mapping.',
        isIntl: true,
      ),
      (
        time: '3:00 – 5:30 PM IST',
        market:
            'Germany (10:30 AM–1 PM CET) • Netherlands (10:30 AM–1 PM CET) • United Kingdom (9:30 AM–12 PM GMT)',
        products:
            'AF-01 White Onion Flakes (07122000), AF-03 White Onion Minced (07122000), AF-05 White Onion Powder (07122000), AF-45 Toasted Dehydrated Onion, AF-44 Crispy Fried Onion (+ AF-12 Red Onion Flakes for UK)',
        count:
            '100% EU/UK inquiries & sample follow-ups + 100% Due Today + 5–8 new emails + 5–8 LinkedIn msgs',
        action:
            '3:00–3:30 Inquiries, COAs & EU/UK Samples | 3:30–4:15 Due Follow-Ups | 4:15–5:30 New Outreach (+4d Next Due).',
        isIntl: true,
      ),
      (
        time: '5:30 – 7:00 PM IST',
        market:
            'United States (7:00–8:30 AM EST) • Brazil (9:00–10:30 AM BRT) + Sample Dispatch & Closing',
        products:
            'United States: AF-04 White Onion Granules, AF-05 White Onion Powder, AF-09 Garlic Granules (07129040), AF-10 Garlic Powder (07129020), AF-45 Toasted Onion, AF-47 Hulled Sesame (12074090)  |  Brazil: AF-01, AF-04, AF-05, AF-10',
        count:
            '100% Americas inquiries & due follow-ups + 5–6 new emails + 5 LinkedIn + 100% sample AWBs & 0 blank Next Due',
        action:
            '5:30–6:15 USA/Brazil Outreach & Follow-Ups | 6:15–6:45 Final Inquiry Sweep & Qualified Samples (5 Checks) | 6:45–7:00 CRM Hygiene.',
        isIntl: true,
      ),
    ];

    const weeks = [
      (
        week: 'Week 1 (21–25 Dec)',
        countries: 'Indonesia, Malaysia & Vietnam',
        hero:
            'AF-10 Garlic Powder (07129020), AF-06 Garlic Flakes (07129030), AF-09 Garlic Granules (07129040), AF-05/AF-01 White Onion (07122000) — Halal',
      ),
      (
        week: 'Week 2 (28 Dec–01 Jan)',
        countries: 'United Arab Emirates & Saudi Arabia',
        hero:
            'AF-44 Crispy Fried Onion (Birista), AF-05, AF-10 + Mixed FCL AF-38 Cumin (09093129) & AF-46 Sesame (12074090) — Halal',
      ),
      (
        week: 'Week 3 (04–08 Jan)',
        countries: 'Germany, Netherlands & United Kingdom',
        hero:
            'AF-01/AF-03/AF-05 White Onion (07122000), AF-45 Toasted Onion, AF-44 Fried Onion (+ AF-12 Red Onion for UK) — ISO 22000 + COA',
      ),
      (
        week: 'Week 4 (11–15 Jan)',
        countries: 'United States & Brazil',
        hero:
            'AF-04/AF-05 White Onion, AF-09/AF-10 Garlic, AF-45 Toasted Onion, AF-47 Hulled Sesame (12074090) — Kosher + ISO 22000',
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CrmColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.public_rounded, color: CrmColors.navy, size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Daily Export Playbook (Countries • Hero Products • Daily Counts)',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: CrmColors.navy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Daily target: 15–20 fresh researched buyers + 100% due follow-ups (~75–100 qualified export buyers/week).',
            style: TextStyle(fontSize: 11.5, color: CrmColors.textMuted),
          ),
          const SizedBox(height: 12),
          ...slots.map((s) {
            final borderColor = s.time.startsWith('1:00')
                ? const Color(0xFFCBD5E1)
                : (s.isIntl
                      ? CrmColors.internationalBorder
                      : CrmColors.domesticBorder);
            final bgColor = s.time.startsWith('1:00')
                ? const Color(0xFFF8FAFC)
                : (s.isIntl ? CrmColors.internationalBg : CrmColors.domesticBg);
            final badgeColor = s.time.startsWith('1:00')
                ? CrmColors.lunchSlate
                : (s.isIntl
                      ? CrmColors.internationalBlue
                      : CrmColors.domesticGreen);
            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          s.time,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        s.market,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: CrmColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Products: ${s.products}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: CrmColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Daily Count: ${s.count}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: badgeColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Action: ${s.action}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: CrmColors.textMuted,
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 6),
          const Text(
            '4-Week Country Rotation (Focus 1 Market/Week — Cross-Sell Remaining SKUs After Reply)',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
              color: CrmColors.navy,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: weeks
                .map(
                  (w) => Container(
                    width: 240,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: CrmColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${w.week} • ${w.countries}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: CrmColors.navy,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          w.hero,
                          style: const TextStyle(
                            fontSize: 11,
                            color: CrmColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickFollowupSummary(
    BuildContext context,
    BuyerProvider p,
    List<Buyer> overdue,
    List<Buyer> dueToday,
    List<Buyer> upcoming,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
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
                Icons.playlist_add_check_rounded,
                color: CrmColors.navy,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Scheduled Follow-Ups Overview',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: CrmColors.textPrimary,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _sectionIndex = 1),
                child: const Text('Outreach Queue →'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _PlannerStatPill(
                label: 'Overdue',
                value: '${overdue.length}',
                color: CrmColors.dangerRed,
              ),
              _PlannerStatPill(
                label: 'Due Today',
                value: '${dueToday.length}',
                color: CrmColors.warningAmber,
              ),
              _PlannerStatPill(
                label: 'Upcoming',
                value: '${upcoming.length}',
                color: CrmColors.internationalBlue,
              ),
            ],
          ),
          if (upcoming.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'Next Upcoming Follow-Ups:',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: CrmColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            ...upcoming
                .take(5)
                .map(
                  (b) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      b.isDomestic
                          ? Icons.storefront_rounded
                          : Icons.public_rounded,
                      size: 16,
                      color: b.isDomestic
                          ? CrmColors.domesticGreen
                          : CrmColors.internationalBlue,
                    ),
                    title: Text(
                      '${b.company} (${b.primaryProduct})',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '${b.primaryContactName} • Due: ${b.nextDueDate} • Priority: ${b.priority}',
                      style: const TextStyle(fontSize: 11),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      onPressed: () => showDialog(
                        context: context,
                        builder: (_) => BuyerDialog(
                          buyer: b,
                          existingBuyers: p.buyers,
                          onSave: (u) => p.saveBuyer(u),
                        ),
                      ),
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }

  Future<void> _showScheduleTaskDialog(
    BuildContext context,
    BuyerProvider p, {
    String defaultMarket = 'International',
    int? defaultHour,
  }) async {
    final titleCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String market = defaultMarket;
    int selectedHour = defaultHour ?? IstSchedule.defaultHourForMarket(market);
    int selectedMinute = IstSchedule.defaultMinuteForMarket(market);
    int durationMins = 30;
    String priority = 'Medium';
    Buyer? selectedBuyer;
    String? errorMsg;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) {
          final allowedHours = IstSchedule.allowedHoursForMarket(market);
          if (!allowedHours.contains(selectedHour)) {
            selectedHour = IstSchedule.defaultHourForMarket(market);
          }
          final allowedMinutes = IstSchedule.allowedMinutesForSlot(
            market,
            selectedHour,
          );
          if (!allowedMinutes.contains(selectedMinute)) {
            selectedMinute = allowedMinutes.first;
          }
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            title: const Text(
              'Schedule Task (Asia/Kolkata IST)',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            content: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Task Title *',
                        hintText: 'e.g., Follow up with EU Onion Importer',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: market,
                            decoration: const InputDecoration(
                              labelText: 'Sales Block',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'International',
                                child: Text(
                                  'Intl (10–11:30 AM & 2–7 PM)',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              DropdownMenuItem(
                                value: 'Domestic',
                                child: Text(
                                  'Domestic (11:30 AM–1 PM)',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                            onChanged: (v) {
                              if (v != null) {
                                setDState(() {
                                  market = v;
                                  selectedHour =
                                      IstSchedule.defaultHourForMarket(v);
                                  selectedMinute =
                                      IstSchedule.defaultMinuteForMarket(v);
                                  errorMsg = null;
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: priority,
                            decoration: const InputDecoration(
                              labelText: 'Priority',
                              border: OutlineInputBorder(),
                            ),
                            items: Buyer.priorityOptions
                                .map(
                                  (pr) => DropdownMenuItem(
                                    value: pr,
                                    child: Text(pr),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setDState(() => priority = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: selectedHour,
                            decoration: const InputDecoration(
                              labelText: 'Start Hour (IST)',
                              border: OutlineInputBorder(),
                            ),
                            items: allowedHours
                                .map(
                                  (h) => DropdownMenuItem(
                                    value: h,
                                    child: Text(
                                      IstSchedule.formatSlotTime(h, 0),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setDState(() => selectedHour = v);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: selectedMinute,
                            decoration: const InputDecoration(
                              labelText: 'Minute',
                              border: OutlineInputBorder(),
                            ),
                            items: allowedMinutes
                                .map(
                                  (m) => DropdownMenuItem(
                                    value: m,
                                    child: Text(
                                      ':${m.toString().padLeft(2, '0')}',
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setDState(() => selectedMinute = v);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: durationMins,
                            decoration: const InputDecoration(
                              labelText: 'Duration',
                              border: OutlineInputBorder(),
                            ),
                            items: const [15, 30, 45, 60]
                                .map(
                                  (d) => DropdownMenuItem(
                                    value: d,
                                    child: Text('$d min'),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setDState(() => durationMins = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<Buyer?>(
                      initialValue: selectedBuyer,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Link Company (Optional)',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem<Buyer?>(
                          value: null,
                          child: Text('None'),
                        ),
                        ...p.buyers
                            .where((b) => b.marketType == market)
                            .take(60)
                            .map(
                              (b) => DropdownMenuItem<Buyer?>(
                                value: b,
                                child: Text(
                                  b.company,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                      ],
                      onChanged: (v) => setDState(() => selectedBuyer = v),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Notes',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (errorMsg != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorMsg!,
                        style: const TextStyle(
                          color: CrmColors.dangerRed,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: CrmColors.navy,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty) {
                    setDState(() => errorMsg = 'Please enter a task title.');
                    return;
                  }
                  final err = await p.savePlannerTask(
                    PlannerTask(
                      id: '',
                      title: titleCtrl.text.trim(),
                      buyerId: selectedBuyer?.id ?? '',
                      companyName: selectedBuyer?.company ?? '',
                      marketType: market,
                      scheduledDate: _selectedDate,
                      startHour: selectedHour,
                      startMinute: selectedMinute,
                      durationMinutes: durationMins,
                      priority: priority,
                      notes: notesCtrl.text.trim(),
                    ),
                  );
                  if (err != null) {
                    setDState(() => errorMsg = err);
                    return;
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save Task'),
              ),
            ],
          );
        },
      ),
    );

    titleCtrl.dispose();
    notesCtrl.dispose();
  }
}

class _ScheduleBlockCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color accentColor;
  final Color bgColor;
  final bool isActiveNow;
  final List<PlannerTask> tasks;
  final VoidCallback onAddTask;
  final Future<void> Function(String id) onToggleTask;
  final Future<void> Function(String id) onDeleteTask;

  const _ScheduleBlockCard({
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.bgColor,
    required this.isActiveNow,
    required this.tasks,
    required this.onAddTask,
    required this.onToggleTask,
    required this.onDeleteTask,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isActiveNow ? accentColor : CrmColors.border,
          width: isActiveNow ? 1.8 : 1,
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(13),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.schedule_rounded, color: accentColor, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: TextStyle(
                                color: accentColor,
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                          if (isActiveNow) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: accentColor,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'ACTIVE NOW',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: CrmColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: onAddTask,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: accentColor,
                    side: BorderSide(color: accentColor),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 15),
                  label: const Text(
                    'Add Task',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          if (tasks.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'No tasks scheduled in this block.',
                style: TextStyle(color: CrmColors.textMuted, fontSize: 12.5),
              ),
            )
          else
            ...tasks.map(
              (t) => ListTile(
                leading: Checkbox(
                  value: t.isCompleted,
                  activeColor: accentColor,
                  onChanged: (_) => onToggleTask(t.id),
                ),
                title: Text(
                  t.title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    decoration: t.isCompleted
                        ? TextDecoration.lineThrough
                        : null,
                    color: t.isCompleted
                        ? CrmColors.textMuted
                        : CrmColors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  '${t.formattedTime} (${t.durationMinutes} min)${t.companyName.isNotEmpty ? ' • ${t.companyName}' : ''} • Priority: ${t.priority}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: CrmColors.textMuted,
                  ),
                ),
                trailing: IconButton(
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: CrmColors.dangerRed,
                  ),
                  onPressed: () => onDeleteTask(t.id),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  const _ModePill({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? CrmColors.navy : CrmColors.canvas,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isActive ? CrmColors.navy : CrmColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: isActive ? Colors.white : CrmColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isActive ? Colors.white : CrmColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlannerStatPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _PlannerStatPill({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
