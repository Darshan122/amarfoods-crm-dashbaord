import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../utils/crm_theme.dart';
import '../../utils/dashboard_metrics.dart';

/// Clean International vs Domestic Leads comparison card.
class MarketSplitChartCard extends StatelessWidget {
  final int internationalCount;
  final int domesticCount;
  final VoidCallback? onTapInternational;
  final VoidCallback? onTapDomestic;

  const MarketSplitChartCard({
    super.key,
    required this.internationalCount,
    required this.domesticCount,
    this.onTapInternational,
    this.onTapDomestic,
  });

  @override
  Widget build(BuildContext context) {
    final total = internationalCount + domesticCount;
    final intlPct = total > 0 ? (internationalCount / total) : 0.0;
    final domPct = total > 0 ? (domesticCount / total) : 0.0;

    return _ChartShell(
      title: 'International vs Domestic Leads',
      subtitle: 'Total companies across both sales pipelines ($total)',
      icon: Icons.public_rounded,
      accentColor: CrmColors.navy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 18,
              child: total == 0
                  ? Container(color: const Color(0xFFE2E8F0))
                  : Row(
                      children: [
                        if (internationalCount > 0)
                          Expanded(
                            flex: internationalCount,
                            child: Container(
                              color: CrmColors.internationalBlue,
                            ),
                          ),
                        if (domesticCount > 0)
                          Expanded(
                            flex: domesticCount,
                            child: Container(color: CrmColors.domesticGreen),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: onTapInternational,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: CrmColors.internationalBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: CrmColors.internationalBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'International Sales',
                          style: TextStyle(
                            color: CrmColors.internationalBlue,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$internationalCount (${(intlPct * 100).round()}%)',
                          style: const TextStyle(
                            color: CrmColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: onTapDomestic,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: CrmColors.domesticBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: CrmColors.domesticBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Domestic Sales',
                          style: TextStyle(
                            color: CrmColors.domesticGreen,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$domesticCount (${(domPct * 100).round()}%)',
                          style: const TextStyle(
                            color: CrmColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 6-month grouped International (Blue) vs Domestic (Green) bar chart.
class MonthlyTrendChartCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<MonthlyPoint> points;
  final bool isCurrencyInr;

  const MonthlyTrendChartCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.points,
    this.isCurrencyInr = false,
  });

  String _formatVal(double v) {
    if (!isCurrencyInr) return v.toInt().toString();
    if (v >= 100000) return '₹${(v / 100000).toStringAsFixed(1)}L';
    if (v >= 1000) return '₹${(v / 1000).toStringAsFixed(0)}k';
    return '₹${v.toInt()}';
  }

  @override
  Widget build(BuildContext context) {
    final maxVal = points.fold<double>(
      1.0,
      (m, p) => math.max(m, math.max(p.internationalValue, p.domesticValue)),
    );
    final totalPeriod = points.fold<double>(0.0, (s, p) => s + p.total);

    return _ChartShell(
      title: title,
      subtitle: subtitle,
      icon: Icons.bar_chart_rounded,
      accentColor: CrmColors.navy,
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          isCurrencyInr
              ? '6M: ₹${NumberFormat('#,##0').format(totalPeriod.round())}'
              : '6M Total: ${totalPeriod.toInt()}',
          style: const TextStyle(
            color: CrmColors.navy,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 164,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: points.map((pt) {
                final intlH = (pt.internationalValue / maxVal) * 96.0;
                final domH = (pt.domesticValue / maxVal) * 96.0;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          pt.total > 0 ? _formatVal(pt.total) : '0',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: CrmColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Tooltip(
                                message:
                                    '${pt.label} International: ${_formatVal(pt.internationalValue)}',
                                child: Container(
                                  width: 14,
                                  height: math.max(
                                    intlH,
                                    pt.internationalValue > 0 ? 4 : 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: pt.internationalValue > 0
                                        ? CrmColors.internationalBlue
                                        : const Color(0xFFE2E8F0),
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(4),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 3),
                              Tooltip(
                                message:
                                    '${pt.label} Domestic: ${_formatVal(pt.domesticValue)}',
                                child: Container(
                                  width: 14,
                                  height: math.max(
                                    domH,
                                    pt.domesticValue > 0 ? 4 : 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: pt.domesticValue > 0
                                        ? CrmColors.domesticGreen
                                        : const Color(0xFFE2E8F0),
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(4),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          pt.label,
                          style: const TextStyle(
                            fontSize: 9.5,
                            color: CrmColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),
          const Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _LegendDot(
                color: CrmColors.internationalBlue,
                label: 'International',
              ),
              SizedBox(width: 14),
              _LegendDot(color: CrmColors.domesticGreen, label: 'Domestic'),
            ],
          ),
        ],
      ),
    );
  }
}

/// Ranked horizontal bar breakdown (Country-wise, State-wise, or Product-wise).
class RankedBarListCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color barColor;
  final List<RankedBreakdownItem> items;
  final String emptyMessage;
  final bool showProductSourceLegend;

  const RankedBarListCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.barColor,
    required this.items,
    this.emptyMessage = 'No records yet.',
    this.showProductSourceLegend = false,
  });

  @override
  Widget build(BuildContext context) {
    final maxCount = items.isEmpty
        ? 1
        : items
              .map((e) => e.count)
              .reduce((a, b) => a > b ? a : b)
              .clamp(1, 1000000);

    return _ChartShell(
      title: title,
      subtitle: subtitle,
      icon: icon,
      accentColor: barColor,
      child: items.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  emptyMessage,
                  style: const TextStyle(
                    color: CrmColors.textMuted,
                    fontSize: 12.5,
                  ),
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showProductSourceLegend) ...[
                  const Row(
                    children: [
                      _LegendDot(
                        color: CrmColors.navy,
                        label: 'Own-Manufactured',
                      ),
                      SizedBox(width: 14),
                      _LegendDot(
                        color: Color(0xFF0F766E),
                        label: 'Sourced / Trader',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                ...items.map((item) {
                  final rowColor = item.isOwnManufactured == null
                      ? barColor
                      : (item.isOwnManufactured!
                            ? CrmColors.navy
                            : const Color(0xFF0F766E));
                  final ratio = item.count / maxCount;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                item.label,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: CrmColors.textPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${item.count}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: rowColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 7,
                            backgroundColor: const Color(0xFFF1F5F9),
                            valueColor: AlwaysStoppedAnimation<Color>(rowColor),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
    );
  }
}

class _ChartShell extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final Widget? trailing;
  final Widget child;

  const _ChartShell({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    this.trailing,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: CrmColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CrmColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 17, color: accentColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: CrmColors.textPrimary,
                        fontSize: 14.5,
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
              ?trailing,
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: CrmColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
