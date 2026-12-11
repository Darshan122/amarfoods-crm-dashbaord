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
/// Tracks single or multi-product samples end-to-end:
/// Manual Supplier / Broker / Process House source + per-product Rate ->
/// Buyer dispatch -> courier transit SLA (1d Gujarat, 4d Rest of India, 8d International) -> Follow-up.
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
        final topMatch =
            s.sampleCode.toLowerCase().contains(q) ||
            s.companyName.toLowerCase().contains(q) ||
            s.trackingNumber.toLowerCase().contains(q) ||
            s.destinationLocation.toLowerCase().contains(q);
        final lineMatch = s.effectiveItems.any(
          (it) =>
              it.productName.toLowerCase().contains(q) ||
              it.supplierName.toLowerCase().contains(q) ||
              it.sourceType.toLowerCase().contains(q) ||
              it.rate.toLowerCase().contains(q) ||
              it.lotOrSpec.toLowerCase().contains(q),
        );
        if (!topMatch && !lineMatch) return false;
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

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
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
                            'Supports multi-product parcels, manual Supplier/Broker names & per-product rates • Transit SLA: Gujarat 1d • India 4d • Intl 8d',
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
                      'Search sample code (SMP-0001), buyer, manual supplier/broker, product, rate, lot or AWB...',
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
                    label: Text('By Supplier / Broker'),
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
          if (filtered.isEmpty)
            Container(
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: CrmColors.border),
              ),
              padding: const EdgeInsets.all(24),
              child: const Text(
                'No sample records match this view. Click "Add / Send Sample" to log products, per-product rates, manual supplier names, and buyer follow-up.',
                textAlign: TextAlign.center,
                style: TextStyle(color: CrmColors.textMuted),
              ),
            )
          else if (_viewMode == 'by_source')
            _buildBySourceList(context, p, filtered)
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              itemBuilder: (ctx, i) =>
                  _buildSampleCard(context, p, filtered[i]),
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
    // Group by each unique supplier/broker across all multi-product lines
    final grouped = <String, List<SampleDispatch>>{};
    final supplierPhones = <String, String>{};

    for (final s in list) {
      final seenKeysForSample = <String>{};
      final items = s.effectiveItems;
      if (items.isEmpty) {
        const key = 'Own Factory / Unspecified Supplier';
        grouped.putIfAbsent(key, () => []).add(s);
        continue;
      }
      for (final item in items) {
        final key = item.supplierName.trim().isNotEmpty
            ? '${item.sourceType}: ${item.supplierName.trim()}'
            : '${item.sourceType} (Unspecified Supplier)';
        if (seenKeysForSample.add(key)) {
          grouped.putIfAbsent(key, () => []).add(s);
        }
        if (item.supplierPhone.trim().isNotEmpty &&
            !supplierPhones.containsKey(key)) {
          supplierPhones[key] = item.supplierPhone.trim();
        }
      }
    }

    final entries = grouped.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: entries.length,
      itemBuilder: (ctx, idx) {
        final entry = entries[idx];
        final samples = entry.value;
        final phone = supplierPhones[entry.key] ?? '';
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
                  '${samples.length} sample parcel(s) • $approved approved',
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
                    tooltip: 'Call Supplier / Broker',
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
    final items = s.effectiveItems;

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
          // Top row: Sample Code, Buyer, Products headline, Stage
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
                      s.productsHeadline,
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

          // Multi-product Lines (Supplier + Per-Product Rate) -> Sent To Buyer Box
          LayoutBuilder(
            builder: (ctx, c) {
              final stack = c.maxWidth < 720;
              final productsListCard = Container(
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
                          Icons.inventory_2_rounded,
                          size: 14,
                          color: CrmColors.navy,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'PRODUCTS, SUPPLIERS & RATES (${items.length})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: CrmColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (int idx = 0; idx < items.length; idx++) ...[
                      if (idx > 0)
                        const Divider(height: 10, color: CrmColors.border),
                      _buildLineItemRow(items[idx], idx + 1),
                    ],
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
                        Expanded(
                          child: Text(
                            'SENT TO BUYER (${s.estimatedTransitDays}D TRANSIT)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: marketColor,
                            ),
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
                  children: [
                    productsListCard,
                    const SizedBox(height: 8),
                    sentToCard,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: productsListCard),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 16),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: CrmColors.textMuted,
                    ),
                  ),
                  Expanded(flex: 2, child: sentToCard),
                ],
              );
            },
          ),
          const SizedBox(height: 10),

          // Dates, Reminder Hint, Notes & Quick Actions
          if (s.followupActionHint.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                s.followupActionHint,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: overdue
                      ? CrmColors.dangerRed
                      : dueToday
                      ? CrmColors.warningAmber
                      : CrmColors.navyLight,
                ),
              ),
            ),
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
              if (s.expectedDeliveryDate.isNotEmpty)
                Text(
                  'Exp Del: ${s.expectedDeliveryDate}',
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
              if (s.qualificationScore > 0 || s.stage == 'Taken (Not Sent)')
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: s.isSampleQualified
                        ? CrmColors.domesticBg
                        : CrmColors.warningBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Qual: ${s.qualificationScore}/5',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: s.isSampleQualified
                          ? CrmColors.domesticGreen
                          : CrmColors.warningAmber,
                    ),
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
                    'Mark Dispatched (+${s.estimatedTransitDays}d Check)',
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
                    final postDeliveryDays = s.trialFollowupDays > 0
                        ? s.trialFollowupDays
                        : 2;
                    final trialNext = SampleDispatch.addDaysKey(
                      today,
                      postDeliveryDays,
                    );
                    await p.saveSample(
                      s.copyWith(
                        stage: 'Delivered',
                        deliveryDate: today,
                        trialFollowupDays: postDeliveryDays,
                        nextFollowupDate: trialNext,
                      ),
                    );
                  },
                  icon: const Icon(Icons.mark_email_read_rounded, size: 14),
                  label: const Text(
                    'Delivered? Yes (+2d Follow-Up)',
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
                  onPressed: () => _showNextFollowupDaysDialog(context, p, s),
                  icon: const Icon(Icons.edit_calendar_rounded, size: 14),
                  label: const Text(
                    'Follow-Up Done (Enter Days)',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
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
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLineItemRow(SampleProductItem item, int rowNo) {
    final supplierLabel = item.supplierName.trim().isNotEmpty
        ? '${item.supplierName.trim()} (${item.sourceType})'
        : '${item.sourceType} (Manual / Unspecified)';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '$rowNo. ${item.productName}',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
                color: CrmColors.textPrimary,
              ),
            ),
            _TagChip(text: item.sampleWeight, color: CrmColors.navy),
            if (item.rate.trim().isNotEmpty)
              _TagChip(
                text: 'Rate: ${item.rate.trim()}',
                color: CrmColors.domesticGreen,
              ),
          ],
        ),
        const SizedBox(height: 2),
        Wrap(
          spacing: 10,
          runSpacing: 2,
          children: [
            Text(
              'Supplier: $supplierLabel',
              style: const TextStyle(
                fontSize: 11,
                color: CrmColors.textSecondary,
              ),
            ),
            if (item.supplierPhone.trim().isNotEmpty)
              InkWell(
                onTap: () => UrlUtils.launchPhone(item.supplierPhone.trim()),
                child: Text(
                  '📞 ${item.supplierPhone.trim()}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: CrmColors.internationalBlue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            if (item.lotOrSpec.trim().isNotEmpty)
              Text(
                'Lot/Spec: ${item.lotOrSpec.trim()}',
                style: const TextStyle(
                  fontSize: 11,
                  color: CrmColors.textMuted,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _showNextFollowupDaysDialog(
    BuildContext context,
    BuyerProvider p,
    SampleDispatch s,
  ) async {
    final today = IstSchedule.todayKey();
    final daysCtrl = TextEditingController(
      text: '${s.trialFollowupDays > 0 ? s.trialFollowupDays : 2}',
    );
    final noteCtrl = TextEditingController(text: s.feedbackNotes);

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) {
          final days = int.tryParse(daysCtrl.text.trim()) ?? 0;
          final nextDate = days > 0
              ? SampleDispatch.addDaysKey(today, days)
              : today;
          return AlertDialog(
            title: Text('Follow-Up & Next Reminder (${s.sampleCode})'),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Buyer: ${s.companyName}\n'
                    'Enter how many days after today ($today) you want the next follow-up reminder (e.g., 2 days after delivery, or 7+ days if trader sent sample to export buyer):',
                    style: const TextStyle(
                      fontSize: 12,
                      color: CrmColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: daysCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setDState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Next Follow-Up After (Days) *',
                      hintText: 'e.g. 2, 5, 7, 10, 14',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    children: [2, 3, 5, 7, 10, 14].map((d) {
                      return ActionChip(
                        label: Text('+$d d'),
                        onPressed: () => setDState(() => daysCtrl.text = '$d'),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: CrmColors.internationalBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Next Reminder Date: $nextDate (+$days day${days == 1 ? '' : 's'})',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: CrmColors.navy,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: noteCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Call / Client Update Notes',
                      hintText:
                          'e.g. Trader forwarded to Dubai buyer, follow up after 7 days',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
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
                  final nextStage = s.stage == 'Dispatched'
                      ? 'Delivered'
                      : s.stage;
                  await p.saveSample(
                    s.copyWith(
                      stage: nextStage,
                      deliveryDate: s.deliveryDate.isNotEmpty
                          ? s.deliveryDate
                          : (nextStage == 'Delivered' ? today : ''),
                      trialFollowupDays: days > 0 ? days : s.trialFollowupDays,
                      lastFollowupDate: today,
                      nextFollowupDate: nextDate,
                      feedbackNotes: noteCtrl.text.trim(),
                    ),
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save & Set Reminder'),
              ),
            ],
          );
        },
      ),
    );
    daysCtrl.dispose();
    noteCtrl.dispose();
  }

  Future<void> _showQuickQuoteFromSampleDialog(
    BuildContext context,
    BuyerProvider p,
    SampleDispatch s,
  ) async {
    final amountCtrl = TextEditingController();
    final itemLines = s.effectiveItems
        .map(
          (it) =>
              '• ${it.productName} (${it.sampleWeight})'
              '${it.rate.isNotEmpty ? ' | Sample Rate: ${it.rate}' : ''}'
              '${it.supplierName.isNotEmpty ? ' | Supplier: ${it.supplierName}' : ''}',
        )
        .join('\n');
    final notesCtrl = TextEditingController(
      text: 'Approved ${s.sampleCode}\n$itemLines',
    );
    String currency = s.isDomestic ? 'INR' : 'USD';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: Text('Create Quotation for ${s.sampleCode}'),
          content: SizedBox(
            width: 460,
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
                    'Buyer: ${s.companyName}\n$itemLines',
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
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText:
                        'Quote Notes (linked to products, rates & suppliers)',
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
                    productName: s.productsHeadline,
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

class _EditableSampleLine {
  final TextEditingController productCtrl;
  final TextEditingController weightCtrl;
  final TextEditingController rateCtrl;
  String sourceType;
  final TextEditingController supplierNameCtrl;
  final TextEditingController supplierPhoneCtrl;
  final TextEditingController lotCtrl;

  _EditableSampleLine({
    required String productName,
    String weight = '250g',
    String rate = '',
    this.sourceType = 'Supplier',
    String supplierName = '',
    String supplierPhone = '',
    String lotOrSpec = '',
  }) : productCtrl = TextEditingController(text: productName),
       weightCtrl = TextEditingController(text: weight),
       rateCtrl = TextEditingController(text: rate),
       supplierNameCtrl = TextEditingController(text: supplierName),
       supplierPhoneCtrl = TextEditingController(text: supplierPhone),
       lotCtrl = TextEditingController(text: lotOrSpec);

  factory _EditableSampleLine.fromItem(SampleProductItem item) =>
      _EditableSampleLine(
        productName: item.productName,
        weight: item.sampleWeight,
        rate: item.rate,
        sourceType: item.sourceType,
        supplierName: item.supplierName,
        supplierPhone: item.supplierPhone,
        lotOrSpec: item.lotOrSpec,
      );

  SampleProductItem toItem() {
    final pName = productCtrl.text.trim();
    final prodSrc =
        AmarFoodsCatalog.classifyProductName(pName) ==
            ProductSourceType.sourcedTrader
        ? 'Sourced / Trader'
        : 'Own-Manufactured';
    return SampleProductItem(
      productName: pName.isNotEmpty ? pName : 'Custom Product',
      productSource: prodSrc,
      sampleWeight: weightCtrl.text.trim().isNotEmpty
          ? weightCtrl.text.trim()
          : '250g',
      rate: rateCtrl.text.trim(),
      sourceType: sourceType,
      supplierName: supplierNameCtrl.text.trim(),
      supplierPhone: supplierPhoneCtrl.text.trim(),
      lotOrSpec: lotCtrl.text.trim(),
    );
  }

  void dispose() {
    productCtrl.dispose();
    weightCtrl.dispose();
    rateCtrl.dispose();
    supplierNameCtrl.dispose();
    supplierPhoneCtrl.dispose();
    lotCtrl.dispose();
  }
}

/// Shared dialog for logging or editing a single/multi-product sample dispatch
/// with manual supplier entry and per-product rates.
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
  String stage = existing?.stage ?? 'Taken (Not Sent)';
  bool customPostDaysEdited =
      existing != null &&
      existing.nextFollowupDate.isNotEmpty &&
      existing.nextFollowupDate != existing.expectedDeliveryDate;

  final defaultProd = (selectedBuyer?.primaryProduct.isNotEmpty == true
      ? selectedBuyer!.primaryProduct
      : '');

  final List<_EditableSampleLine> lines =
      existing != null && existing.effectiveItems.isNotEmpty
      ? existing.effectiveItems.map(_EditableSampleLine.fromItem).toList()
      : [_EditableSampleLine(productName: defaultProd)];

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
  bool qualSpec = existing?.qualSpecConfirmed ?? false;
  bool qualPrice = existing?.qualPriceAccepted ?? false;
  bool qualVolume = existing?.qualVolumeShared ?? false;
  bool qualCourier = existing?.qualCourierCovered ?? false;
  bool qualFeedbackDate = existing?.qualFeedbackDateSet ?? false;

  void recomputeSchedule({bool fromManualExpected = false}) {
    if ((stage == 'Dispatched' ||
            stage == 'Delivered' ||
            stage == 'Re-Sample') &&
        dispatchDateCtrl.text.trim().isEmpty) {
      dispatchDateCtrl.text = today;
    }
    if (stage == 'Delivered' && deliveryDateCtrl.text.trim().isEmpty) {
      deliveryDateCtrl.text = today;
    }

    if (!fromManualExpected) {
      expectedDeliveryCtrl.text = SampleDispatch.calculateExpectedDeliveryDate(
        dispatchDate: dispatchDateCtrl.text,
        marketType: marketType,
        location: locationCtrl.text,
      );
    }

    final tDays =
        int.tryParse(trialDaysCtrl.text.trim()) ??
        SampleDispatch.defaultTrialDays(marketType: marketType);

    if (stage == 'Delivered' || customPostDaysEdited) {
      final base =
          stage == 'Delivered' && deliveryDateCtrl.text.trim().isNotEmpty
          ? deliveryDateCtrl.text.trim()
          : (expectedDeliveryCtrl.text.trim().isNotEmpty
                ? expectedDeliveryCtrl.text.trim()
                : (dispatchDateCtrl.text.trim().isNotEmpty
                      ? dispatchDateCtrl.text.trim()
                      : today));
      nextFollowupCtrl.text = SampleDispatch.addDaysKey(base, tDays);
    } else if (expectedDeliveryCtrl.text.trim().isNotEmpty) {
      nextFollowupCtrl.text = expectedDeliveryCtrl.text.trim();
    } else {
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
  }

  final knownSources = p.distinctSampleSources;
  final catalogNames = AmarFoodsCatalog.products.map((e) => e.name).toList();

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
            width: 640,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 1. MULTI-PRODUCT LIST + PER-PRODUCT RATE + MANUAL SUPPLIER
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '1. Products, Rates & Manual Suppliers',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: CrmColors.navy,
                          ),
                        ),
                      ),
                      if (lines.length > 1)
                        TextButton.icon(
                          onPressed: () {
                            final first = lines.first;
                            setDState(() {
                              for (int i = 1; i < lines.length; i++) {
                                lines[i].sourceType = first.sourceType;
                                lines[i].supplierNameCtrl.text =
                                    first.supplierNameCtrl.text;
                                lines[i].supplierPhoneCtrl.text =
                                    first.supplierPhoneCtrl.text;
                              }
                            });
                          },
                          icon: const Icon(Icons.copy_all_rounded, size: 15),
                          label: const Text(
                            'Same Supplier for All',
                            style: TextStyle(fontSize: 11.5),
                          ),
                        ),
                      TextButton.icon(
                        onPressed: () {
                          setDState(() {
                            lines.add(
                              _EditableSampleLine(
                                productName: '',
                                sourceType: lines.last.sourceType,
                                supplierName: lines.last.supplierNameCtrl.text,
                                supplierPhone:
                                    lines.last.supplierPhoneCtrl.text,
                              ),
                            );
                          });
                        },
                        icon: const Icon(
                          Icons.add_circle_outline_rounded,
                          size: 16,
                        ),
                        label: const Text(
                          '+ Add Product',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Text(
                    'Each product has its own rate and manual Supplier / Broker / Process House name (not required in CRM).',
                    style: TextStyle(fontSize: 11, color: CrmColors.textMuted),
                  ),
                  const SizedBox(height: 8),

                  for (int i = 0; i < lines.length; i++) ...[
                    Builder(
                      key: ObjectKey(lines[i]),
                      builder: (_) {
                        final line = lines[i];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: CrmColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Product #${i + 1}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 11.5,
                                      color: CrmColors.navy,
                                    ),
                                  ),
                                  const Spacer(),
                                  if (lines.length > 1)
                                    IconButton(
                                      tooltip: 'Remove Product',
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                        color: CrmColors.dangerRed,
                                      ),
                                      onPressed: () {
                                        setDState(() {
                                          final removed = lines.removeAt(i);
                                          removed.dispose();
                                        });
                                      },
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: TextField(
                                      controller: line.productCtrl,
                                      decoration: InputDecoration(
                                        isDense: true,
                                        labelText:
                                            'Product Name (Type or Pick) *',
                                        hintText: 'Enter product name manually',
                                        border: const OutlineInputBorder(),
                                        fillColor: Colors.white,
                                        filled: true,
                                        suffixIcon: PopupMenuButton<String>(
                                          tooltip: 'Pick from Product Catalog',
                                          icon: const Icon(
                                            Icons.arrow_drop_down_rounded,
                                          ),
                                          onSelected: (v) {
                                            setDState(() {
                                              line.productCtrl.text = v;
                                            });
                                          },
                                          itemBuilder: (_) => catalogNames
                                              .map(
                                                (e) => PopupMenuItem(
                                                  value: e,
                                                  child: Text(e),
                                                ),
                                              )
                                              .toList(),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: line.weightCtrl,
                                      decoration: const InputDecoration(
                                        isDense: true,
                                        labelText: 'Sample Qty',
                                        hintText: '250g / 1 kg',
                                        border: OutlineInputBorder(),
                                        fillColor: Colors.white,
                                        filled: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: line.rateCtrl,
                                      decoration: const InputDecoration(
                                        isDense: true,
                                        labelText: 'Rate (This Product) *',
                                        hintText: 'e.g. ₹185/kg',
                                        border: OutlineInputBorder(),
                                        fillColor: Colors.white,
                                        filled: true,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if (knownSources.isNotEmpty) ...[
                                Wrap(
                                  spacing: 5,
                                  runSpacing: 4,
                                  children: knownSources.take(6).map((src) {
                                    return ActionChip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(
                                        '${src.name} (${src.type})',
                                        style: const TextStyle(fontSize: 10.5),
                                      ),
                                      onPressed: () {
                                        setDState(() {
                                          line.sourceType = src.type;
                                          line.supplierNameCtrl.text = src.name;
                                          if (src.phone.isNotEmpty) {
                                            line.supplierPhoneCtrl.text =
                                                src.phone;
                                          }
                                        });
                                      },
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 6),
                              ],
                              Row(
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      isExpanded: true,
                                      isDense: true,
                                      initialValue:
                                          const [
                                            'Own Factory',
                                            'Process House',
                                            'Broker',
                                            'Supplier',
                                          ].contains(line.sourceType)
                                          ? line.sourceType
                                          : 'Supplier',
                                      decoration: const InputDecoration(
                                        isDense: true,
                                        labelText: 'Source Type',
                                        border: OutlineInputBorder(),
                                        fillColor: Colors.white,
                                        filled: true,
                                      ),
                                      items:
                                          const [
                                                'Supplier',
                                                'Broker',
                                                'Process House',
                                                'Own Factory',
                                              ]
                                              .map(
                                                (e) => DropdownMenuItem(
                                                  value: e,
                                                  child: Text(
                                                    e,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              )
                                              .toList(),
                                      onChanged: (v) {
                                        if (v != null) {
                                          setDState(() => line.sourceType = v);
                                        }
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    flex: 2,
                                    child: TextField(
                                      controller: line.supplierNameCtrl,
                                      decoration: const InputDecoration(
                                        isDense: true,
                                        labelText:
                                            'Supplier / Broker / Process House Name (Manual)',
                                        hintText:
                                            'Enter name manually (e.g. Mahuva Unit / Ramesh Broker)',
                                        border: OutlineInputBorder(),
                                        fillColor: Colors.white,
                                        filled: true,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: line.supplierPhoneCtrl,
                                      decoration: const InputDecoration(
                                        isDense: true,
                                        labelText: 'Supplier Phone (Optional)',
                                        border: OutlineInputBorder(),
                                        fillColor: Colors.white,
                                        filled: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: line.lotCtrl,
                                      decoration: const InputDecoration(
                                        isDense: true,
                                        labelText: 'Lot / Grade / Mesh Spec',
                                        border: OutlineInputBorder(),
                                        fillColor: Colors.white,
                                        filled: true,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],

                  const SizedBox(height: 6),

                  // 2. BUYER RECEIVER & TRANSIT RULE (ALWAYS MANUAL ENTRY)
                  const Text(
                    '2. Sample Sent To (Enter Buyer Details Manually) & Delivery SLA',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: CrmColors.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: companyCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Buyer / Company Name *',
                            hintText: 'Type buyer / company name manually',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: marketType,
                          decoration: const InputDecoration(
                            labelText: 'Market',
                            border: OutlineInputBorder(),
                          ),
                          items: const ['Domestic', 'International']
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
                        child: TextField(
                          controller: contactCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Contact Person (Optional)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: buyerPhoneCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Buyer Phone / WA (Optional)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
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

                  // 3. DISPATCH & AUTO FOLLOW-UP DATES
                  const Text(
                    '3. Dispatch, Courier & Automatic Follow-Up',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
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
                          onChanged: (_) => setDState(
                            () => recomputeSchedule(fromManualExpected: true),
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Expected Delivery (Check Receipt)',
                            hintText: 'yyyy-MM-dd or dd-MM-yyyy',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: trialDaysCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setDState(() {
                            customPostDaysEdited = true;
                            recomputeSchedule(
                              fromManualExpected: expectedDeliveryCtrl.text
                                  .trim()
                                  .isNotEmpty,
                            );
                          }),
                          decoration: const InputDecoration(
                            labelText: 'Follow-Up Days (After Delivery)',
                            hintText: '2 (or enter custom days)',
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
                            hintText: 'yyyy-MM-dd or dd-MM-yyyy',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Builder(
                    builder: (_) {
                      final exp = expectedDeliveryCtrl.text.trim();
                      final tDays =
                          int.tryParse(trialDaysCtrl.text.trim()) ?? 2;
                      final afterDelDate = exp.isNotEmpty
                          ? SampleDispatch.addDaysKey(exp, tDays)
                          : '';
                      if (exp.isEmpty && afterDelDate.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return Text(
                        'Step 1 (Ask if delivered): $exp  •  Step 2 (Follow-up +${tDays}d after delivery): $afterDelDate',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: CrmColors.navyLight,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Builder(
                    builder: (_) {
                      final score = [
                        qualSpec,
                        qualPrice,
                        qualVolume,
                        qualCourier,
                        qualFeedbackDate,
                      ].where((e) => e).length;
                      final showWarn =
                          marketType == 'International' &&
                          (stage == 'Dispatched' || stage == 'Re-Sample') &&
                          score < 3;
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: showWarn
                                ? CrmColors.warningAmber
                                : CrmColors.border,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Pre-Dispatch Sample Qualification (5 Checks)',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: CrmColors.navy,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '$score/5 Ready',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: score >= 4
                                        ? CrmColors.domesticGreen
                                        : CrmColors.warningAmber,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                FilterChip(
                                  label: const Text('1. Spec/Mesh Confirmed'),
                                  selected: qualSpec,
                                  onSelected: (v) =>
                                      setDState(() => qualSpec = v),
                                ),
                                FilterChip(
                                  label: const Text('2. Indicative Price OK'),
                                  selected: qualPrice,
                                  onSelected: (v) =>
                                      setDState(() => qualPrice = v),
                                ),
                                FilterChip(
                                  label: const Text('3. Est. Volume Shared'),
                                  selected: qualVolume,
                                  onSelected: (v) =>
                                      setDState(() => qualVolume = v),
                                ),
                                FilterChip(
                                  label: const Text('4. Courier A/C / Paid'),
                                  selected: qualCourier,
                                  onSelected: (v) =>
                                      setDState(() => qualCourier = v),
                                ),
                                FilterChip(
                                  label: const Text('5. QA Feedback Date Set'),
                                  selected: qualFeedbackDate,
                                  onSelected: (v) =>
                                      setDState(() => qualFeedbackDate = v),
                                ),
                              ],
                            ),
                            if (showWarn) ...[
                              const SizedBox(height: 6),
                              const Text(
                                'Tip: Confirm Spec, Target Price, Volume & Courier A/C before dispatching international samples.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: CrmColors.warningAmber,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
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

                final items = lines
                    .map((l) => l.toItem())
                    .where((it) => it.productName.trim().isNotEmpty)
                    .toList();
                if (items.isEmpty) return;

                final tDays =
                    int.tryParse(trialDaysCtrl.text.trim()) ??
                    SampleDispatch.defaultTrialDays(marketType: marketType);

                final first = items.first;
                final matchedBuyer =
                    selectedBuyer ??
                    p.buyers
                        .where(
                          (b) =>
                              b.company.trim().toLowerCase() ==
                              comp.toLowerCase(),
                        )
                        .firstOrNull;
                await p.saveSample(
                  SampleDispatch(
                    id: existing?.id ?? '',
                    sampleCode: existing?.sampleCode ?? '',
                    buyerId: matchedBuyer?.id ?? existing?.buyerId ?? '',
                    companyName: comp,
                    contactPerson: contactCtrl.text.trim(),
                    buyerPhone: buyerPhoneCtrl.text.trim(),
                    buyerEmail:
                        matchedBuyer?.email ?? existing?.buyerEmail ?? '',
                    marketType: marketType,
                    destinationLocation: locationCtrl.text.trim(),
                    productName: first.productName,
                    productSource: first.productSource,
                    sampleWeight: first.sampleWeight,
                    items: items,
                    sourceType: first.sourceType,
                    sourcePartyName: first.supplierName,
                    sourcePartyPhone: first.supplierPhone,
                    sourceLotOrSpec: first.lotOrSpec,
                    sourceRate: first.rate,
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
                    qualSpecConfirmed: qualSpec,
                    qualPriceAccepted: qualPrice,
                    qualVolumeShared: qualVolume,
                    qualCourierCovered: qualCourier,
                    qualFeedbackDateSet: qualFeedbackDate,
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

  for (final l in lines) {
    l.dispose();
  }
  for (final c in [
    companyCtrl,
    contactCtrl,
    buyerPhoneCtrl,
    locationCtrl,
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
