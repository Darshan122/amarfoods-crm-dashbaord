import 'package:flutter/material.dart';
import '../../models/buyer.dart';
import '../../models/product_catalog.dart';
import '../../models/quotation_order.dart';
import '../../models/sample_dispatch.dart';
import '../../providers/buyer_provider.dart';
import '../../services/url_utils.dart';
import '../../utils/crm_theme.dart';
import '../../utils/ist_schedule.dart';

/// Sample Tracker Module:
/// Tracks samples end-to-end: Broker / Process House / Factory source -> Buyer dispatch ->
/// automatic courier transit & follow-up alerts (1d Gujarat, 4d Rest of India, 8d International).
class SamplesView extends StatefulWidget {
  final BuyerProvider provider;
  const SamplesView({super.key, required this.provider});

  @override
  State<SamplesView> createState() => _SamplesViewState();
}

class _SamplesViewState extends State<SamplesView> {
  String _search = '';
  String _viewMode = 'list'; // 'list' | 'by_source' | 'due_only'

  @override
  Widget build(BuildContext context) {
    final p = widget.provider;
    final allForMarket = p.samples.where((s) {
      if (p.marketFilter != 'All' &&
          s.marketType.toLowerCase() != p.marketFilter.toLowerCase()) {
        return false;
      }
      return true;
    }).toList();

    final overdueCount = allForMarket.where((s) => s.isOverdue()).length;
    final dueTodayCount = allForMarket.where((s) => s.isDueToday()).length;
    final inTransitCount = allForMarket
        .where((s) => s.stage == 'Dispatched' || s.stage == 'Re-Sample')
        .length;
    final deliveredCount = allForMarket
        .where((s) => s.stage == 'Delivered')
        .length;
    final approvedCount = allForMarket
        .where((s) => s.stage == 'Approved')
        .length;

    final filtered = allForMarket.where((s) {
      if (_viewMode == 'due_only' && !s.needsFollowupNow) return false;
      if (p.sampleStageFilter == 'Due' && !s.needsFollowupNow) return false;
      if (p.sampleStageFilter != 'All' &&
          p.sampleStageFilter != 'Due' &&
          s.stage != p.sampleStageFilter) {
        return false;
      }
      if (_search.trim().isNotEmpty) {
        final q = _search.trim().toLowerCase();
        final match =
            s.sampleCode.toLowerCase().contains(q) ||
            s.companyName.toLowerCase().contains(q) ||
            s.sourcePartyName.toLowerCase().contains(q) ||
            s.sourceType.toLowerCase().contains(q) ||
            s.productName.toLowerCase().contains(q) ||
            s.sourceLotOrSpec.toLowerCase().contains(q) ||
            s.trackingNumber.toLowerCase().contains(q) ||
            s.destinationLocation.toLowerCase().contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      int prio(SampleDispatch x) {
        if (x.isOverdue()) return 0;
        if (x.isDueToday()) return 1;
        if (!x.isTerminal) return 2;
        return 3;
      }

      final pa = prio(a);
      final pb = prio(b);
      if (pa != pb) return pa.compareTo(pb);
      return a.nextFollowupDate.compareTo(b.nextFollowupDate);
    });

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: CrmColors.border),
            ),
            child: LayoutBuilder(
              builder: (ctx, c) {
                final narrow = c.maxWidth < 680;
                final titleBlock = Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: CrmColors.navy.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.science_rounded,
                        color: CrmColors.navy,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Samples Tracker (Source → Buyer → Follow-Up)',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: CrmColors.navy,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Transit SLA: Gujarat = 1 Day (Next Day) • Rest of India = 4 Days • International = 8 Days',
                            style: TextStyle(
                              color: CrmColors.textMuted,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );

                final addBtn = ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CrmColors.navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                  ),
                  onPressed: () => showSampleDispatchDialog(context, p),
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text(
                    'Add / Send Sample',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                );

                if (narrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [titleBlock, const SizedBox(height: 10), addBtn],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: titleBlock),
                    const SizedBox(width: 12),
                    addBtn,
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          // KPI Strip
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _SampleKpiPill(
                label: 'Overdue Follow-Up',
                count: overdueCount,
                color: CrmColors.dangerRed,
                onTap: () => p.setSampleStageFilter('Due'),
              ),
              _SampleKpiPill(
                label: 'Due Today',
                count: dueTodayCount,
                color: CrmColors.warningAmber,
                onTap: () => p.setSampleStageFilter('Due'),
              ),
              _SampleKpiPill(
                label: 'In Transit',
                count: inTransitCount,
                color: CrmColors.internationalBlue,
                onTap: () => p.setSampleStageFilter('Dispatched'),
              ),
              _SampleKpiPill(
                label: 'Delivered / Trial',
                count: deliveredCount,
                color: const Color(0xFF0F766E),
                onTap: () => p.setSampleStageFilter('Delivered'),
              ),
              _SampleKpiPill(
                label: 'Approved',
                count: approvedCount,
                color: CrmColors.domesticGreen,
                onTap: () => p.setSampleStageFilter('Approved'),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Search + View Mode Switcher
          LayoutBuilder(
            builder: (ctx, c) {
              final narrow = c.maxWidth < 760;
              final searchBox = TextField(
                onChanged: (v) => setState(() => _search = v),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white,
                  prefixIcon: const Icon(Icons.search_rounded, size: 18),
                  hintText:
                      'Search sample code (SMP-0001), buyer, broker/process house, product, lot or AWB...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: CrmColors.border),
                  ),
                ),
              );
              final modeButtons = SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'list',
                    icon: Icon(Icons.list_alt_rounded, size: 15),
                    label: Text('All Samples'),
                  ),
                  ButtonSegment(
                    value: 'by_source',
                    icon: Icon(Icons.factory_rounded, size: 15),
                    label: Text('By Broker / House'),
                  ),
                  ButtonSegment(
                    value: 'due_only',
                    icon: Icon(Icons.notifications_active_rounded, size: 15),
                    label: Text('Needs Follow-Up'),
                  ),
                ],
                selected: {_viewMode},
                onSelectionChanged: (val) =>
                    setState(() => _viewMode = val.first),
              );
              if (narrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    searchBox,
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: modeButtons,
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: searchBox),
                  const SizedBox(width: 12),
                  modeButtons,
                ],
              );
            },
          ),
          const SizedBox(height: 10),

          // Stage Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final st in const [
                  'All',
                  'Due',
                  'Taken (Not Sent)',
                  'Dispatched',
                  'Delivered',
                  'Approved',
                  'Re-Sample',
                  'Rejected',
                  'Closed',
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(st == 'Due' ? 'Follow-Up Due' : st),
                      selected: p.sampleStageFilter == st,
                      onSelected: (_) => p.setSampleStageFilter(st),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Main Content
          Expanded(
            child: filtered.isEmpty
                ? Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: CrmColors.border),
                    ),
                    padding: const EdgeInsets.all(24),
                    child: const Text(
                      'No sample records match this view. Click "Add / Send Sample" to log who gave the sample, who received it, and auto-schedule follow-up.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: CrmColors.textMuted),
                    ),
                  )
                : _viewMode == 'by_source'
                ? _buildBySourceList(context, p, filtered)
                : ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) =>
                        _buildSampleCard(context, p, filtered[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildBySourceList(
    BuildContext context,
    BuyerProvider p,
    List<SampleDispatch> list,
  ) {
    final grouped = <String, List<SampleDispatch>>{};
    for (final s in list) {
      final key = s.sourcePartyName.trim().isNotEmpty
          ? '${s.sourceType}: ${s.sourcePartyName.trim()}'
          : '${s.sourceType} (Unspecified Name)';
      grouped.putIfAbsent(key, () => []).add(s);
    }

    final entries = grouped.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));

    return ListView.builder(
      itemCount: entries.length,
      itemBuilder: (ctx, idx) {
        final entry = entries[idx];
        final samples = entry.value;
        final phone = samples
            .map((e) => e.sourcePartyPhone)
            .firstWhere((e) => e.trim().isNotEmpty, orElse: () => '');
        final approved = samples.where((e) => e.stage == 'Approved').length;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: CrmColors.border),
          ),
          child: ExpansionTile(
            initiallyExpanded: true,
            tilePadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 6,
            ),
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: CrmColors.navy.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.factory_rounded,
                color: CrmColors.navy,
                size: 18,
              ),
            ),
            title: Text(
              entry.key,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: CrmColors.navy,
              ),
            ),
            subtitle: Wrap(
              spacing: 12,
              children: [
                Text(
                  '${samples.length} sample(s) • $approved approved',
                  style: const TextStyle(
                    fontSize: 12,
                    color: CrmColors.textSecondary,
                  ),
                ),
                if (phone.isNotEmpty)
                  Text(
                    'Phone: $phone',
                    style: const TextStyle(
                      fontSize: 12,
                      color: CrmColors.internationalBlue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            trailing: phone.isNotEmpty
                ? IconButton(
                    tooltip: 'Call Broker / Process House',
                    icon: const Icon(
                      Icons.call_rounded,
                      color: CrmColors.domesticGreen,
                    ),
                    onPressed: () => UrlUtils.launchPhone(phone),
                  )
                : null,
            children: samples
                .map(
                  (s) => Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    child: _buildSampleCard(context, p, s),
                  ),
                )
                .toList(),
          ),
        );
      },
    );
  }

  Widget _buildSampleCard(
    BuildContext context,
    BuyerProvider p,
    SampleDispatch s,
  ) {
    final isDom = s.isDomestic;
    final marketColor = isDom
        ? CrmColors.domesticGreen
        : CrmColors.internationalBlue;
    final overdue = s.isOverdue();
    final dueToday = s.isDueToday();

    Color stageColor = CrmColors.navy;
    if (s.stage == 'Approved') {
      stageColor = CrmColors.domesticGreen;
    } else if (s.stage == 'Rejected' || s.stage == 'Closed') {
      stageColor = CrmColors.textMuted;
    } else if (overdue) {
      stageColor = CrmColors.dangerRed;
    } else if (dueToday) {
      stageColor = CrmColors.warningAmber;
    } else if (s.stage == 'Dispatched' || s.stage == 'Re-Sample') {
      stageColor = CrmColors.internationalBlue;
    } else if (s.stage == 'Delivered') {
      stageColor = const Color(0xFF0F766E);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: overdue
              ? CrmColors.dangerRed.withValues(alpha: 0.6)
              : dueToday
              ? CrmColors.warningAmber.withValues(alpha: 0.7)
              : CrmColors.border,
          width: overdue || dueToday ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Sample Code, Product, Market, Stage
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: CrmColors.navy,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        s.sampleCode,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      '${s.productName} (${s.sampleWeight})',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: CrmColors.textPrimary,
                      ),
                    ),
                    _TagChip(text: s.marketType, color: marketColor),
                    _TagChip(text: s.stage, color: stageColor),
                    if (overdue)
                      const _TagChip(
                        text: 'FOLLOW-UP OVERDUE',
                        color: CrmColors.dangerRed,
                      )
                    else if (dueToday)
                      const _TagChip(
                        text: 'FOLLOW-UP DUE TODAY',
                        color: CrmColors.warningAmber,
                      ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (val) async {
                  if (val == 'edit') {
                    await showSampleDispatchDialog(context, p, existing: s);
                  } else if (val == 'delete') {
                    await p.deleteSample(s.id);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit Sample')),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      'Delete Sample',
                      style: TextStyle(color: CrmColors.dangerRed),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Source -> Buyer Chain Box
          LayoutBuilder(
            builder: (ctx, c) {
              final stack = c.maxWidth < 680;
              final sourceCard = Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: CrmColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.factory_rounded,
                          size: 14,
                          color: CrmColors.navy,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'TAKEN FROM (${s.sourceType.toUpperCase()})',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: CrmColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.sourcePartyName.isNotEmpty
                          ? s.sourcePartyName
                          : 'Own Factory / Unspecified',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: CrmColors.textPrimary,
                      ),
                    ),
                    if (s.sourceLotOrSpec.isNotEmpty ||
                        s.sourceRate.isNotEmpty ||
                        s.sourcePartyPhone.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          [
                            if (s.sourceLotOrSpec.isNotEmpty)
                              'Lot/Spec: ${s.sourceLotOrSpec}',
                            if (s.sourceRate.isNotEmpty)
                              'Rate: ${s.sourceRate}',
                            if (s.sourcePartyPhone.isNotEmpty)
                              'Ph: ${s.sourcePartyPhone}',
                          ].join(' • '),
                          style: const TextStyle(
                            fontSize: 11,
                            color: CrmColors.textSecondary,
                          ),
                        ),
                      ),
                  ],
                ),
              );

              final sentToCard = Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDom
                      ? CrmColors.domesticBg.withValues(alpha: 0.45)
                      : CrmColors.internationalBg.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isDom
                        ? CrmColors.domesticBorder
                        : CrmColors.internationalBorder,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.local_shipping_rounded,
                          size: 14,
                          color: marketColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'SENT TO BUYER (${s.estimatedTransitDays}D TRANSIT)',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: marketColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.companyName +
                          (s.destinationLocation.isNotEmpty
                              ? ' • ${s.destinationLocation}'
                              : ''),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: CrmColors.textPrimary,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        [
                          if (s.contactPerson.isNotEmpty)
                            'Attn: ${s.contactPerson}',
                          if (s.dispatchDate.isNotEmpty)
                            'Sent: ${s.dispatchDate}',
                          if (s.expectedDeliveryDate.isNotEmpty)
                            'Exp Del: ${s.expectedDeliveryDate}',
                          if (s.trackingNumber.isNotEmpty)
                            'AWB: ${s.trackingNumber}',
                        ].join(' • '),
                        style: const TextStyle(
                          fontSize: 11,
                          color: CrmColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              if (stack) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [sourceCard, const SizedBox(height: 8), sentToCard],
                );
              }
              return Row(
                children: [
                  Expanded(child: sourceCard),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: CrmColors.textMuted,
                    ),
                  ),
                  Expanded(child: sentToCard),
                ],
              );
            },
          ),
          const SizedBox(height: 10),

          // Dates, Notes & Quick Actions
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Taken: ${s.takenDate.isNotEmpty ? s.takenDate : "—"}',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: CrmColors.textSecondary,
                ),
              ),
              Text(
                'Next Follow-Up: ${s.nextFollowupDate.isNotEmpty ? s.nextFollowupDate : "Completed"}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: overdue
                      ? CrmColors.dangerRed
                      : dueToday
                      ? CrmColors.warningAmber
                      : CrmColors.navy,
                ),
              ),
              if (s.feedbackNotes.isNotEmpty)
                Text(
                  'Notes: ${s.feedbackNotes}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: CrmColors.textMuted,
                    fontStyle: FontStyle.italic,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (s.stage == 'Taken (Not Sent)')
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CrmColors.internationalBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                  ),
                  onPressed: () async {
                    final today = IstSchedule.todayKey();
                    final expDel = SampleDispatch.calculateExpectedDeliveryDate(
                      dispatchDate: today,
                      marketType: s.marketType,
                      location: s.destinationLocation,
                    );
                    await p.saveSample(
                      s.copyWith(
                        stage: 'Dispatched',
                        dispatchDate: today,
                        expectedDeliveryDate: expDel,
                        nextFollowupDate: expDel,
                      ),
                    );
                  },
                  icon: const Icon(Icons.local_shipping_rounded, size: 14),
                  label: Text(
                    'Mark Dispatched (+${s.estimatedTransitDays}d)',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                ),
              if (s.stage == 'Dispatched' || s.stage == 'Re-Sample')
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                  ),
                  onPressed: () async {
                    final today = IstSchedule.todayKey();
                    final trialNext = SampleDispatch.addDaysKey(
                      today,
                      s.trialFollowupDays > 0
                          ? s.trialFollowupDays
                          : SampleDispatch.defaultTrialDays(
                              marketType: s.marketType,
                            ),
                    );
                    await p.saveSample(
                      s.copyWith(
                        stage: 'Delivered',
                        deliveryDate: today,
                        nextFollowupDate: trialNext,
                      ),
                    );
                  },
                  icon: const Icon(Icons.mark_email_read_rounded, size: 14),
                  label: const Text(
                    'Mark Delivered',
                    style: TextStyle(fontSize: 11.5),
                  ),
                ),
              if (!s.isTerminal)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: CrmColors.navy,
                    side: const BorderSide(color: CrmColors.border),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                  ),
                  onPressed: () async {
                    final today = IstSchedule.todayKey();
                    final next = SampleDispatch.addDaysKey(
                      today,
                      s.isDomestic ? 3 : 5,
                    );
                    await p.saveSample(
                      s.copyWith(
                        lastFollowupDate: today,
                        nextFollowupDate: next,
                      ),
                    );
                  },
                  icon: const Icon(Icons.update_rounded, size: 14),
                  label: Text(
                    'Follow-Up Done (+${s.isDomestic ? 3 : 5}d)',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                ),
              if (s.stage != 'Approved')
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: CrmColors.domesticGreen,
                    side: const BorderSide(color: CrmColors.domesticGreen),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                  ),
                  onPressed: () async {
                    await p.saveSample(
                      s.copyWith(stage: 'Approved', nextFollowupDate: ''),
                    );
                    if (context.mounted) {
                      await _showQuickQuoteFromSampleDialog(context, p, s);
                    }
                  },
                  icon: const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 14,
                  ),
                  label: const Text(
                    'Approved → Quote',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (s.buyerPhone.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () {
                    final digits = Buyer.cleanPhoneDigits(s.buyerPhone);
                    if (digits.isNotEmpty) {
                      UrlUtils.launchURL('https://wa.me/$digits');
                    }
                  },
                  icon: const Icon(Icons.chat_rounded, size: 14),
                  label: const Text(
                    'WhatsApp Buyer',
                    style: TextStyle(fontSize: 11.5),
                  ),
                ),
              if (s.sourcePartyPhone.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => UrlUtils.launchPhone(s.sourcePartyPhone),
                  icon: const Icon(Icons.call_rounded, size: 14),
                  label: const Text(
                    'Call Broker/House',
                    style: TextStyle(fontSize: 11.5),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showQuickQuoteFromSampleDialog(
    BuildContext context,
    BuyerProvider p,
    SampleDispatch s,
  ) async {
    final amountCtrl = TextEditingController();
    final notesCtrl = TextEditingController(
      text:
          'Approved ${s.sampleCode} • Source: ${s.sourceType} (${s.sourcePartyName})'
          '${s.sourceRate.isNotEmpty ? ' • Source Rate: ${s.sourceRate}' : ''}',
    );
    String currency = s.isDomestic ? 'INR' : 'USD';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: Text('Create Quotation for ${s.sampleCode}'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: CrmColors.border),
                  ),
                  child: Text(
                    'Buyer: ${s.companyName}\n'
                    'Product: ${s.productName}\n'
                    'Sample Source: ${s.sourceType} — ${s.sourcePartyName}'
                    '${s.sourceRate.isNotEmpty ? ' (Rate: ${s.sourceRate})' : ''}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: currency,
                        decoration: const InputDecoration(
                          labelText: 'Currency',
                          border: OutlineInputBorder(),
                        ),
                        items: const ['USD', 'INR']
                            .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setDState(() => currency = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: amountCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Quoted Value',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Quote Notes (linked to sample source)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Later'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: CrmColors.domesticGreen,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final val = double.tryParse(amountCtrl.text.trim()) ?? 0;
                await p.saveQuotation(
                  QuotationOrder(
                    id: '',
                    buyerId: s.buyerId,
                    companyName: s.companyName,
                    marketType: s.marketType,
                    location: s.destinationLocation,
                    productName: s.productName,
                    amount: val,
                    currency: currency,
                    status: 'Open',
                    quoteDate: IstSchedule.todayKey(),
                    notes: notesCtrl.text.trim(),
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save Quotation'),
            ),
          ],
        ),
      ),
    );
    amountCtrl.dispose();
    notesCtrl.dispose();
  }
}

/// Shared dialog for logging or editing a sample dispatch from SamplesView OR BuyerDetailDialog.
Future<void> showSampleDispatchDialog(
  BuildContext context,
  BuyerProvider p, {
  SampleDispatch? existing,
  Buyer? preselectedBuyer,
}) async {
  final today = IstSchedule.todayKey();
  Buyer? selectedBuyer = preselectedBuyer;
  if (selectedBuyer == null &&
      existing != null &&
      existing.buyerId.isNotEmpty) {
    selectedBuyer = p.buyers.where((b) => b.id == existing.buyerId).firstOrNull;
  }

  String marketType =
      existing?.marketType ?? selectedBuyer?.marketType ?? 'Domestic';
  String sourceType = existing?.sourceType ?? 'Broker';
  String stage = existing?.stage ?? 'Taken (Not Sent)';

  final initialProduct =
      existing?.productName ??
      (selectedBuyer?.primaryProduct.isNotEmpty == true
          ? selectedBuyer!.primaryProduct
          : AmarFoodsCatalog.products.first.name);
  String productName = initialProduct;
  final productNames = AmarFoodsCatalog.products.map((e) => e.name).toList();
  if (!productNames.contains(productName)) {
    productNames.insert(0, productName);
  }

  final companyCtrl = TextEditingController(
    text: existing?.companyName ?? selectedBuyer?.company ?? '',
  );
  final contactCtrl = TextEditingController(
    text: existing?.contactPerson ?? selectedBuyer?.primaryContactName ?? '',
  );
  final buyerPhoneCtrl = TextEditingController(
    text: existing?.buyerPhone ?? selectedBuyer?.phone ?? '',
  );
  final locationCtrl = TextEditingController(
    text:
        existing?.destinationLocation ??
        (selectedBuyer != null
            ? (selectedBuyer.isDomestic
                  ? [
                      selectedBuyer.city,
                      selectedBuyer.state,
                    ].where((e) => e.isNotEmpty).join(', ')
                  : selectedBuyer.country)
            : 'Gujarat'),
  );
  final weightCtrl = TextEditingController(
    text: existing?.sampleWeight ?? '250g',
  );
  final sourceNameCtrl = TextEditingController(
    text: existing?.sourcePartyName ?? '',
  );
  final sourcePhoneCtrl = TextEditingController(
    text: existing?.sourcePartyPhone ?? '',
  );
  final sourceLotCtrl = TextEditingController(
    text: existing?.sourceLotOrSpec ?? '',
  );
  final sourceRateCtrl = TextEditingController(
    text: existing?.sourceRate ?? '',
  );
  final takenDateCtrl = TextEditingController(
    text: existing?.takenDate.isNotEmpty == true ? existing!.takenDate : today,
  );
  final dispatchDateCtrl = TextEditingController(
    text: existing?.dispatchDate ?? '',
  );
  final expectedDeliveryCtrl = TextEditingController(
    text: existing?.expectedDeliveryDate ?? '',
  );
  final deliveryDateCtrl = TextEditingController(
    text: existing?.deliveryDate ?? '',
  );
  final courierCtrl = TextEditingController(text: existing?.courierName ?? '');
  final trackingCtrl = TextEditingController(
    text: existing?.trackingNumber ?? '',
  );
  final trialDaysCtrl = TextEditingController(
    text:
        '${existing?.trialFollowupDays ?? SampleDispatch.defaultTrialDays(marketType: marketType)}',
  );
  final nextFollowupCtrl = TextEditingController(
    text:
        existing?.nextFollowupDate ??
        SampleDispatch.calculateNextFollowupDate(
          stage: stage,
          takenDate: takenDateCtrl.text,
          dispatchDate: dispatchDateCtrl.text,
          deliveryDate: deliveryDateCtrl.text,
          marketType: marketType,
          location: locationCtrl.text,
        ),
  );
  final notesCtrl = TextEditingController(text: existing?.feedbackNotes ?? '');

  void recomputeSchedule() {
    if ((stage == 'Dispatched' ||
            stage == 'Delivered' ||
            stage == 'Re-Sample') &&
        dispatchDateCtrl.text.trim().isEmpty) {
      dispatchDateCtrl.text = today;
    }
    if (stage == 'Delivered' && deliveryDateCtrl.text.trim().isEmpty) {
      deliveryDateCtrl.text = today;
    }
    final exp = SampleDispatch.calculateExpectedDeliveryDate(
      dispatchDate: dispatchDateCtrl.text,
      marketType: marketType,
      location: locationCtrl.text,
    );
    expectedDeliveryCtrl.text = exp;

    final tDays =
        int.tryParse(trialDaysCtrl.text.trim()) ??
        SampleDispatch.defaultTrialDays(marketType: marketType);
    nextFollowupCtrl.text = SampleDispatch.calculateNextFollowupDate(
      stage: stage,
      takenDate: takenDateCtrl.text,
      dispatchDate: dispatchDateCtrl.text,
      deliveryDate: deliveryDateCtrl.text,
      marketType: marketType,
      location: locationCtrl.text,
      trialDays: tDays,
    );
  }

  final knownSources = p.distinctSampleSources;

  await showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDState) {
        final transitDays = SampleDispatch.calculateTransitDays(
          marketType: marketType,
          location: locationCtrl.text,
        );
        final transitLabel = SampleDispatch.describeTransitRule(
          marketType: marketType,
          location: locationCtrl.text,
        );

        return AlertDialog(
          title: Text(
            existing == null
                ? 'Log / Send Product Sample'
                : 'Edit Sample ${existing.sampleCode}',
          ),
          content: SizedBox(
            width: 580,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 1. SAMPLE SOURCE (BROKER / PROCESS HOUSE / OWN FACTORY)
                  const Text(
                    '1. Sample Taken From (Broker / Process House / Own Factory)',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                      color: CrmColors.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (knownSources.isNotEmpty) ...[
                    const Text(
                      'Quick Select Saved Broker / Process House:',
                      style: TextStyle(
                        fontSize: 11,
                        color: CrmColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: knownSources.take(8).map((src) {
                        return ActionChip(
                          label: Text(
                            '${src.name} (${src.type})',
                            style: const TextStyle(fontSize: 11),
                          ),
                          onPressed: () {
                            setDState(() {
                              sourceType = src.type;
                              sourceNameCtrl.text = src.name;
                              if (src.phone.isNotEmpty) {
                                sourcePhoneCtrl.text = src.phone;
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: sourceType,
                          decoration: const InputDecoration(
                            labelText: 'Source Type',
                            border: OutlineInputBorder(),
                          ),
                          items:
                              const [
                                    'Own Factory',
                                    'Process House',
                                    'Broker',
                                    'Supplier / Mandi',
                                  ]
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e,
                                      child: Text(e),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (v) {
                            if (v != null) setDState(() => sourceType = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: sourceNameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Broker / Process House Name *',
                            hintText:
                                'e.g. Ramesh Broker / Mahuva Process House',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: sourcePhoneCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Broker / House Phone',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: sourceLotCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Lot / Grade / Spec',
                            hintText: 'e.g. Grade A, Mesh 40',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: sourceRateCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Source Rate',
                            hintText: 'e.g. ₹185/kg',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 2. PRODUCT DETAILS
                  const Text(
                    '2. Product & Weight',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                      color: CrmColors.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: productName,
                          decoration: const InputDecoration(
                            labelText: 'Product',
                            border: OutlineInputBorder(),
                          ),
                          items: productNames
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(
                                    e,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setDState(() => productName = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: weightCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Sample Qty',
                            hintText: '250g / 500g / 1 kg',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 3. BUYER RECEIVER & TRANSIT RULE
                  const Text(
                    '3. Sample Sent To (Buyer) & Delivery SLA',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                      color: CrmColors.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Builder(
                    builder: (context) {
                      final dropdownBuyers = p.buyers.take(300).toList();
                      if (selectedBuyer != null &&
                          !dropdownBuyers.any(
                            (b) => b.id == selectedBuyer!.id,
                          )) {
                        dropdownBuyers.insert(0, selectedBuyer!);
                      }
                      return DropdownButtonFormField<Buyer>(
                        isExpanded: true,
                        initialValue: selectedBuyer,
                        decoration: const InputDecoration(
                          labelText: 'Select Buyer from CRM (Optional)',
                          border: OutlineInputBorder(),
                        ),
                        items: dropdownBuyers
                            .map(
                              (b) => DropdownMenuItem<Buyer>(
                                value: b,
                                child: Text(
                                  '${b.company} (${b.marketType} • ${b.isDomestic ? b.state : b.country})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (b) {
                          if (b == null) return;
                          setDState(() {
                            selectedBuyer = b;
                            companyCtrl.text = b.company;
                            contactCtrl.text = b.primaryContactName;
                            buyerPhoneCtrl.text = b.phone;
                            marketType = b.marketType;
                            locationCtrl.text = b.isDomestic
                                ? [
                                    b.city,
                                    b.state,
                                  ].where((e) => e.isNotEmpty).join(', ')
                                : b.country;
                            trialDaysCtrl.text =
                                '${SampleDispatch.defaultTrialDays(marketType: marketType)}';
                            recomputeSchedule();
                          });
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: companyCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Buyer / Company Name *',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: marketType,
                          decoration: const InputDecoration(
                            labelText: 'Market',
                            border: OutlineInputBorder(),
                          ),
                          items: const ['Domestic', 'International']
                              .map(
                                (e) =>
                                    DropdownMenuItem(value: e, child: Text(e)),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setDState(() {
                                marketType = v;
                                trialDaysCtrl.text =
                                    '${SampleDispatch.defaultTrialDays(marketType: marketType)}';
                                recomputeSchedule();
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: locationCtrl,
                          onChanged: (_) => setDState(recomputeSchedule),
                          decoration: InputDecoration(
                            labelText: marketType == 'Domestic'
                                ? 'City / State (write Gujarat for 1-day delivery)'
                                : 'Destination Country',
                            hintText: marketType == 'Domestic'
                                ? 'e.g. Ahmedabad, Gujarat OR Mumbai, Maharashtra'
                                : 'e.g. Germany, UAE, USA',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: buyerPhoneCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Buyer Phone / WA',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: marketType == 'Domestic'
                          ? CrmColors.domesticBg
                          : CrmColors.internationalBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: marketType == 'Domestic'
                            ? CrmColors.domesticBorder
                            : CrmColors.internationalBorder,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.schedule_send_rounded,
                          size: 16,
                          color: marketType == 'Domestic'
                              ? CrmColors.domesticGreen
                              : CrmColors.internationalBlue,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '$transitLabel (+$transitDays day${transitDays == 1 ? '' : 's'})',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: marketType == 'Domestic'
                                  ? CrmColors.domesticGreen
                                  : CrmColors.internationalBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 4. DISPATCH & AUTO FOLLOW-UP DATES
                  const Text(
                    '4. Dispatch, Courier & Automatic Follow-Up',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                      color: CrmColors.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: stage,
                          decoration: const InputDecoration(
                            labelText: 'Sample Stage',
                            border: OutlineInputBorder(),
                          ),
                          items:
                              const [
                                    'Taken (Not Sent)',
                                    'Dispatched',
                                    'Delivered',
                                    'Approved',
                                    'Re-Sample',
                                    'Rejected',
                                    'Closed',
                                  ]
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e,
                                      child: Text(e),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setDState(() {
                                stage = v;
                                recomputeSchedule();
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: dispatchDateCtrl,
                          onChanged: (_) => setDState(recomputeSchedule),
                          decoration: const InputDecoration(
                            labelText: 'Dispatch Date (yyyy-MM-dd)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: courierCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Courier (DHL / BlueDart / Angadia)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: trackingCtrl,
                          decoration: const InputDecoration(
                            labelText: 'AWB / Tracking No.',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: expectedDeliveryCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Expected Delivery',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: trialDaysCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setDState(recomputeSchedule),
                          decoration: const InputDecoration(
                            labelText: 'Trial Days After Delivery',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: nextFollowupCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Next Follow-Up Date',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Feedback / Spec Adjustment Notes',
                      border: OutlineInputBorder(),
                    ),
                  ),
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
                final comp = companyCtrl.text.trim();
                if (comp.isEmpty) return;

                final prodSrc =
                    AmarFoodsCatalog.classifyProductName(productName) ==
                        ProductSourceType.sourcedTrader
                    ? 'Sourced / Trader'
                    : 'Own-Manufactured';
                final tDays =
                    int.tryParse(trialDaysCtrl.text.trim()) ??
                    SampleDispatch.defaultTrialDays(marketType: marketType);

                await p.saveSample(
                  SampleDispatch(
                    id: existing?.id ?? '',
                    sampleCode: existing?.sampleCode ?? '',
                    buyerId: selectedBuyer?.id ?? existing?.buyerId ?? '',
                    companyName: comp,
                    contactPerson: contactCtrl.text.trim(),
                    buyerPhone: buyerPhoneCtrl.text.trim(),
                    buyerEmail:
                        selectedBuyer?.email ?? existing?.buyerEmail ?? '',
                    marketType: marketType,
                    destinationLocation: locationCtrl.text.trim(),
                    productName: productName,
                    productSource: prodSrc,
                    sampleWeight: weightCtrl.text.trim().isNotEmpty
                        ? weightCtrl.text.trim()
                        : '250g',
                    sourceType: sourceType,
                    sourcePartyName: sourceNameCtrl.text.trim(),
                    sourcePartyPhone: sourcePhoneCtrl.text.trim(),
                    sourceLotOrSpec: sourceLotCtrl.text.trim(),
                    sourceRate: sourceRateCtrl.text.trim(),
                    takenDate: takenDateCtrl.text.trim(),
                    dispatchDate: dispatchDateCtrl.text.trim(),
                    expectedDeliveryDate: expectedDeliveryCtrl.text.trim(),
                    deliveryDate: deliveryDateCtrl.text.trim(),
                    courierName: courierCtrl.text.trim(),
                    trackingNumber: trackingCtrl.text.trim(),
                    stage: stage,
                    trialFollowupDays: tDays,
                    nextFollowupDate: nextFollowupCtrl.text.trim(),
                    lastFollowupDate: existing?.lastFollowupDate ?? '',
                    feedbackNotes: notesCtrl.text.trim(),
                    createdAt: existing?.createdAt ?? today,
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save Sample'),
            ),
          ],
        );
      },
    ),
  );

  for (final c in [
    companyCtrl,
    contactCtrl,
    buyerPhoneCtrl,
    locationCtrl,
    weightCtrl,
    sourceNameCtrl,
    sourcePhoneCtrl,
    sourceLotCtrl,
    sourceRateCtrl,
    takenDateCtrl,
    dispatchDateCtrl,
    expectedDeliveryCtrl,
    deliveryDateCtrl,
    courierCtrl,
    trackingCtrl,
    trialDaysCtrl,
    nextFollowupCtrl,
    notesCtrl,
  ]) {
    c.dispose();
  }
}

class _SampleKpiPill extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final VoidCallback onTap;

  const _SampleKpiPill({
    required this.label,
    required this.count,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: CrmColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: CrmColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String text;
  final Color color;
  const _TagChip({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
