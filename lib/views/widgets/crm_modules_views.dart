import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../models/buyer.dart';
import '../../models/crm_activity.dart';
import '../../models/product_catalog.dart';
import '../../models/quotation_order.dart';
import '../../models/rfq_item.dart';
import '../../providers/buyer_provider.dart';
import '../../services/url_utils.dart';
import '../../utils/crm_theme.dart';
import '../../utils/ist_schedule.dart';
import '../buyer_detail_dialog.dart';
import '../buyer_dialog.dart';
import 'crm_charts.dart';
import 'fob_cif_calculator_view.dart';

// ═════════════════════════════════════════════════════════════════════════════
// 1. CONTACTS DIRECTORY MODULE
// ═════════════════════════════════════════════════════════════════════════════
class ContactsDirectoryView extends StatefulWidget {
  final BuyerProvider provider;
  const ContactsDirectoryView({super.key, required this.provider});

  @override
  State<ContactsDirectoryView> createState() => _ContactsDirectoryViewState();
}

class _ContactsDirectoryViewState extends State<ContactsDirectoryView> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final p = widget.provider;
    final rows =
        <
          ({
            Buyer buyer,
            String name,
            String role,
            String email,
            String phone,
            String linkedIn,
            String status,
          })
        >[];

    for (final b in p.buyers) {
      if (p.marketFilter != 'All' &&
          b.marketType.toLowerCase() != p.marketFilter.toLowerCase()) {
        continue;
      }
      if (b.contacts.isNotEmpty) {
        for (final c in b.contacts) {
          rows.add((
            buyer: b,
            name: c.name.isNotEmpty ? c.name : b.company,
            role: c.role,
            email: c.email.isNotEmpty ? c.email : b.email,
            phone: c.phone.isNotEmpty ? c.phone : b.phone,
            linkedIn: c.linkedInUrl,
            status: c.status,
          ));
        }
      } else if (b.email.isNotEmpty || b.phone.isNotEmpty) {
        rows.add((
          buyer: b,
          name: b.primaryContactName,
          role: 'Primary Contact',
          email: b.email,
          phone: b.phone,
          linkedIn: '',
          status: b.clientReply,
        ));
      }
    }

    final filtered = rows.where((r) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return r.name.toLowerCase().contains(q) ||
          r.buyer.company.toLowerCase().contains(q) ||
          r.role.toLowerCase().contains(q) ||
          r.email.toLowerCase().contains(q) ||
          r.phone.toLowerCase().contains(q);
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ModuleBanner(
            title: 'Contacts & Decision-Makers Directory',
            subtitle:
                'All procurement, purchasing, R&D & executive contacts (${filtered.length} shown)',
            icon: Icons.contacts_rounded,
          ),
          const SizedBox(height: 14),
          TextField(
            onChanged: (v) => setState(() => _query = v.trim()),
            decoration: InputDecoration(
              hintText:
                  'Search by person name, company, role, email, or phone...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: CrmColors.border),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: filtered.isEmpty
                ? const _EmptyCard(
                    message: 'No contacts matching your current filters.',
                  )
                : ListView.builder(
                    itemCount: filtered.take(150).length,
                    itemBuilder: (ctx, i) {
                      final r = filtered[i];
                      final mColor = r.buyer.isDomestic
                          ? CrmColors.domesticGreen
                          : CrmColors.internationalBlue;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: const BorderSide(color: CrmColors.border),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: mColor.withValues(alpha: 0.12),
                            child: Text(
                              r.name.isNotEmpty ? r.name[0].toUpperCase() : '?',
                              style: TextStyle(
                                color: mColor,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          title: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  r.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              _SmallTag(text: r.role, color: CrmColors.navy),
                              const SizedBox(width: 6),
                              _SmallTag(
                                text: r.buyer.marketType,
                                color: mColor,
                              ),
                            ],
                          ),
                          subtitle: Text(
                            '${r.buyer.company}${r.email.isNotEmpty ? ' • ${r.email}' : ''}${r.phone.isNotEmpty ? ' • ${r.phone}' : ''}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: CrmColors.textMuted,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Wrap(
                            spacing: 4,
                            children: [
                              if (r.linkedIn.isNotEmpty)
                                IconButton(
                                  tooltip: 'Open LinkedIn',
                                  icon: const Icon(
                                    Icons.link_rounded,
                                    color: Color(0xFF0A66C2),
                                    size: 18,
                                  ),
                                  onPressed: () =>
                                      UrlUtils.launchURL(r.linkedIn),
                                ),
                              IconButton(
                                tooltip: 'View Company',
                                icon: const Icon(
                                  Icons.open_in_new_rounded,
                                  color: CrmColors.navy,
                                  size: 18,
                                ),
                                onPressed: () => showDialog(
                                  context: context,
                                  builder: (_) => BuyerDetailDialog(
                                    buyer: r.buyer,
                                    provider: p,
                                    onEdit: () {
                                      Navigator.pop(context);
                                      showDialog(
                                        context: context,
                                        builder: (_) => BuyerDialog(
                                          buyer: r.buyer,
                                          existingBuyers: p.buyers,
                                          onSave: (u) => p.saveBuyer(u),
                                        ),
                                      );
                                    },
                                    onSendFollowup: () {
                                      Navigator.pop(context);
                                      UrlUtils.handleSendEmailWithConfirmation(
                                        context: context,
                                        buyer: r.buyer,
                                        provider: p,
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// 2. ACTIVITY LOG MODULE
// ═════════════════════════════════════════════════════════════════════════════
class ActivityLogView extends StatefulWidget {
  final BuyerProvider provider;
  const ActivityLogView({super.key, required this.provider});

  @override
  State<ActivityLogView> createState() => _ActivityLogViewState();
}

class _ActivityLogViewState extends State<ActivityLogView> {
  String _typeFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final p = widget.provider;
    final list = p.activities.where((a) {
      if (p.marketFilter != 'All' && a.marketType != p.marketFilter) {
        return false;
      }
      if (_typeFilter != 'All' && a.type != _typeFilter) return false;
      return true;
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ModuleBanner(
            title: 'Activity Log',
            subtitle:
                'Track calls, emails, LinkedIn touches, WhatsApp & buyer meetings',
            icon: Icons.history_rounded,
            action: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: CrmColors.navy,
                foregroundColor: Colors.white,
              ),
              onPressed: () => _showLogActivityDialog(context, p),
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('Log Activity'),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children:
                ['All', 'Email', 'Call', 'LinkedIn', 'WhatsApp', 'Meeting']
                    .map(
                      (t) => ChoiceChip(
                        label: Text(t),
                        selected: _typeFilter == t,
                        onSelected: (_) => setState(() => _typeFilter = t),
                      ),
                    )
                    .toList(),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: list.isEmpty
                ? const _EmptyCard(
                    message:
                        'No activities logged yet. Click "Log Activity" to record a call, email, or meeting.',
                  )
                : ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (ctx, i) {
                      final a = list[i];
                      final mColor = a.marketType == 'Domestic'
                          ? CrmColors.domesticGreen
                          : CrmColors.internationalBlue;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: const BorderSide(color: CrmColors.border),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: mColor.withValues(alpha: 0.12),
                            child: Icon(
                              _iconForType(a.type),
                              color: mColor,
                              size: 18,
                            ),
                          ),
                          title: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  '${a.companyName} — ${a.type}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              _SmallTag(text: a.outcome, color: CrmColors.navy),
                              const SizedBox(width: 6),
                              _SmallTag(text: a.marketType, color: mColor),
                            ],
                          ),
                          subtitle: Text(
                            '${a.date}${a.contactPerson.isNotEmpty ? ' • ${a.contactPerson}' : ''}${a.notes.isNotEmpty ? ' • ${a.notes}' : ''}',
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
                            onPressed: () => p.deleteActivity(a.id),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  IconData _iconForType(String type) {
    switch (type.toLowerCase()) {
      case 'call':
        return Icons.call_rounded;
      case 'linkedin':
        return Icons.business_center_rounded;
      case 'whatsapp':
        return Icons.chat_bubble_outline_rounded;
      case 'meeting':
        return Icons.groups_rounded;
      default:
        return Icons.email_outlined;
    }
  }

  Future<void> _showLogActivityDialog(
    BuildContext context,
    BuyerProvider p,
  ) async {
    Buyer? selectedBuyer = p.buyers.isNotEmpty ? p.buyers.first : null;
    String type = 'Call';
    String outcome = 'Connected';
    String market = p.marketFilter != 'All'
        ? p.marketFilter
        : (selectedBuyer?.marketType ?? 'Domestic');
    final companyCtrl = TextEditingController(
      text: selectedBuyer?.company ?? '',
    );
    final notesCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: const Text(
            'Log Sales Activity',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (p.buyers.isNotEmpty)
                    DropdownButtonFormField<Buyer?>(
                      initialValue: selectedBuyer,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Company',
                        border: OutlineInputBorder(),
                      ),
                      items: p.buyers
                          .take(100)
                          .map(
                            (b) => DropdownMenuItem<Buyer?>(
                              value: b,
                              child: Text(
                                '${b.company} (${b.marketType})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        setDState(() {
                          selectedBuyer = v;
                          if (v != null) {
                            companyCtrl.text = v.company;
                            market = v.marketType;
                          }
                        });
                      },
                    )
                  else
                    TextField(
                      controller: companyCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Company Name *',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: type,
                          decoration: const InputDecoration(
                            labelText: 'Channel',
                            border: OutlineInputBorder(),
                          ),
                          items:
                              [
                                    'Call',
                                    'Email',
                                    'LinkedIn',
                                    'WhatsApp',
                                    'Meeting',
                                  ]
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e,
                                      child: Text(e),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (v) {
                            if (v != null) setDState(() => type = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: outcome,
                          decoration: const InputDecoration(
                            labelText: 'Outcome',
                            border: OutlineInputBorder(),
                          ),
                          items:
                              [
                                    'Sent',
                                    'Connected',
                                    'Replied',
                                    'Interested',
                                    'No Answer',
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
                            if (v != null) setDState(() => outcome = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Notes / Next Step',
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
                final comp = selectedBuyer?.company ?? companyCtrl.text.trim();
                if (comp.isEmpty) return;
                await p.addActivity(
                  CrmActivity(
                    id: '',
                    buyerId: selectedBuyer?.id ?? '',
                    companyName: comp,
                    marketType: market,
                    type: type,
                    outcome: outcome,
                    date: IstSchedule.todayKey(),
                    contactPerson: selectedBuyer?.primaryContactName ?? '',
                    product: selectedBuyer?.primaryProduct ?? '',
                    notes: notesCtrl.text.trim(),
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save Activity'),
            ),
          ],
        ),
      ),
    );
    companyCtrl.dispose();
    notesCtrl.dispose();
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// 3. REQUIREMENTS / RFQS MODULE
// ═════════════════════════════════════════════════════════════════════════════
class RfqsView extends StatelessWidget {
  final BuyerProvider provider;
  const RfqsView({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final p = provider;
    final list = p.rfqs.where((r) {
      if (p.marketFilter != 'All' && r.marketType != p.marketFilter) {
        return false;
      }
      if (p.rfqStatusFilter != 'All' && r.status != p.rfqStatusFilter) {
        return false;
      }
      return true;
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ModuleBanner(
            title: 'Requirements & RFQs',
            subtitle:
                'Active buyer inquiries separated by International & Domestic pipelines',
            icon: Icons.assignment_rounded,
            action: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: CrmColors.navy,
                foregroundColor: Colors.white,
              ),
              onPressed: () => _showAddRfqDialog(context, p),
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('New RFQ'),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: ['All', 'Active', 'Quoted', 'Won', 'Lost', 'Closed']
                .map(
                  (s) => ChoiceChip(
                    label: Text(s),
                    selected: p.rfqStatusFilter == s,
                    onSelected: (_) => p.setRfqStatusFilter(s),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: list.isEmpty
                ? const _EmptyCard(
                    message:
                        'No RFQs match the selected filter. Click "New RFQ" to record a buyer inquiry.',
                  )
                : ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (ctx, i) {
                      final r = list[i];
                      final mColor = r.marketType == 'Domestic'
                          ? CrmColors.domesticGreen
                          : CrmColors.internationalBlue;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: const BorderSide(color: CrmColors.border),
                        ),
                        child: ListTile(
                          title: Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                '${r.companyName} — ${r.productName}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              _SmallTag(text: r.marketType, color: mColor),
                              _SmallTag(
                                text: r.productSource,
                                color: CrmColors.navy,
                              ),
                              _SmallTag(
                                text: r.status,
                                color: r.isActive
                                    ? CrmColors.warningAmber
                                    : CrmColors.domesticGreen,
                              ),
                            ],
                          ),
                          subtitle: Text(
                            'Qty: ${r.quantity} ${r.unit}${r.location.isNotEmpty ? ' • ${r.location}' : ''}${r.targetPrice.isNotEmpty ? ' • Target: ${r.targetPrice}' : ''} • Logged: ${r.createdAt}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: CrmColors.textMuted,
                            ),
                          ),
                          trailing: Wrap(
                            spacing: 4,
                            children: [
                              TextButton(
                                onPressed: () async {
                                  final currency = r.marketType == 'Domestic'
                                      ? 'INR'
                                      : 'USD';
                                  final incoterm = r.marketType == 'Domestic'
                                      ? 'Ex-Factory'
                                      : 'FOB';
                                  await p.saveQuotation(
                                    QuotationOrder(
                                      id: '',
                                      rfqId: r.id,
                                      buyerId: r.buyerId,
                                      companyName: r.companyName,
                                      marketType: r.marketType,
                                      location: r.location,
                                      productName: r.productName,
                                      quantity: r.quantity,
                                      unit: r.unit,
                                      currency: currency,
                                      incoterm: incoterm,
                                      quoteDate: IstSchedule.todayKey(),
                                      status: 'Open',
                                    ),
                                  );
                                  await p.saveRfq(r.copyWith(status: 'Quoted'));
                                  p.openQuotations(
                                    statusFilter: 'Open',
                                    market: r.marketType,
                                  );
                                },
                                child: const Text('Create Quote'),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: CrmColors.dangerRed,
                                ),
                                onPressed: () => p.deleteRfq(r.id),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddRfqDialog(BuildContext context, BuyerProvider p) async {
    Buyer? selectedBuyer = p.buyers.isNotEmpty ? p.buyers.first : null;
    String product = AmarFoodsCatalog.products.first.name;
    String market = p.marketFilter != 'All'
        ? p.marketFilter
        : (selectedBuyer?.marketType ?? 'International');
    final companyCtrl = TextEditingController(
      text: selectedBuyer?.company ?? '',
    );
    final qtyCtrl = TextEditingController(text: '24');
    final targetCtrl = TextEditingController();
    final locCtrl = TextEditingController(
      text: selectedBuyer?.effectiveLocation ?? '',
    );
    String unit = 'MT';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: const Text(
            'New Requirement / RFQ',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (p.buyers.isNotEmpty)
                    DropdownButtonFormField<Buyer?>(
                      initialValue: selectedBuyer,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Company',
                        border: OutlineInputBorder(),
                      ),
                      items: p.buyers
                          .take(100)
                          .map(
                            (b) => DropdownMenuItem<Buyer?>(
                              value: b,
                              child: Text(
                                '${b.company} (${b.marketType})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        setDState(() {
                          selectedBuyer = v;
                          if (v != null) {
                            companyCtrl.text = v.company;
                            market = v.marketType;
                            locCtrl.text = v.effectiveLocation;
                          }
                        });
                      },
                    )
                  else
                    TextField(
                      controller: companyCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Company Name *',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: product,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Product (from Product Master)',
                      border: OutlineInputBorder(),
                    ),
                    items: AmarFoodsCatalog.products
                        .map(
                          (pr) => DropdownMenuItem(
                            value: pr.name,
                            child: Text(
                              '${pr.name} [${pr.sourceLabel}]',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDState(() => product = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: qtyCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Quantity',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: unit,
                          decoration: const InputDecoration(
                            labelText: 'Unit',
                            border: OutlineInputBorder(),
                          ),
                          items: ['MT', 'KG', 'Container']
                              .map(
                                (u) =>
                                    DropdownMenuItem(value: u, child: Text(u)),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setDState(() => unit = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: locCtrl,
                          decoration: InputDecoration(
                            labelText: market == 'Domestic'
                                ? 'State / City'
                                : 'Country',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: targetCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Target Price (Optional)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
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
                final comp = selectedBuyer?.company ?? companyCtrl.text.trim();
                if (comp.isEmpty) return;
                final sourceType =
                    AmarFoodsCatalog.classifyProductName(product) ==
                        ProductSourceType.ownManufactured
                    ? 'Own-Manufactured'
                    : 'Sourced / Trader';
                await p.saveRfq(
                  RfqItem(
                    id: '',
                    buyerId: selectedBuyer?.id ?? '',
                    companyName: comp,
                    marketType: market,
                    location: locCtrl.text.trim(),
                    productName: product,
                    productSource: sourceType,
                    quantity: double.tryParse(qtyCtrl.text.trim()) ?? 0,
                    unit: unit,
                    targetPrice: targetCtrl.text.trim(),
                    status: 'Active',
                    createdAt: IstSchedule.todayKey(),
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save RFQ'),
            ),
          ],
        ),
      ),
    );
    companyCtrl.dispose();
    qtyCtrl.dispose();
    targetCtrl.dispose();
    locCtrl.dispose();
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// 4. QUOTATIONS & ORDERS MODULE (with Export FOB/CIF Calculator)
// ═════════════════════════════════════════════════════════════════════════════
class QuotationsOrdersView extends StatefulWidget {
  final BuyerProvider provider;
  const QuotationsOrdersView({super.key, required this.provider});

  @override
  State<QuotationsOrdersView> createState() => _QuotationsOrdersViewState();
}

class _QuotationsOrdersViewState extends State<QuotationsOrdersView> {
  bool _showCalculator = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.provider;
    if (_showCalculator) {
      return Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            color: Colors.white,
            child: Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () => setState(() => _showCalculator = false),
                  icon: const Icon(Icons.arrow_back_rounded, size: 16),
                  label: const Text('Back to Quotations & Orders'),
                ),
              ],
            ),
          ),
          Expanded(child: FobCifCalculatorView(provider: p)),
        ],
      );
    }

    final list = p.quotations.where((q) {
      if (p.marketFilter != 'All' && q.marketType != p.marketFilter) {
        return false;
      }
      if (p.quotationStatusFilter != 'All' &&
          q.status != p.quotationStatusFilter) {
        return false;
      }
      return true;
    }).toList();

    final m = p.metrics;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ModuleBanner(
            title: 'Quotations & Confirmed Orders',
            subtitle:
                'Open Quotes: ${m.openQuotations} • Won Orders: ${m.wonOrders} • Confirmed Value: ₹${NumberFormat('#,##0').format(m.confirmedSalesValueInr.round())}',
            icon: Icons.request_quote_rounded,
            action: Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => setState(() => _showCalculator = true),
                  icon: const Icon(Icons.calculate_outlined, size: 16),
                  label: const Text('FOB/CIF Calculator'),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CrmColors.navy,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _showAddQuotationDialog(context, p),
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text('New Quotation'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: ['All', 'Open', 'Won', 'Lost']
                .map(
                  (s) => ChoiceChip(
                    label: Text(s),
                    selected: p.quotationStatusFilter == s,
                    onSelected: (_) => p.setQuotationStatusFilter(s),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: list.isEmpty
                ? const _EmptyCard(
                    message: 'No quotations found for this filter.',
                  )
                : ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (ctx, i) {
                      final q = list[i];
                      final mColor = q.marketType == 'Domestic'
                          ? CrmColors.domesticGreen
                          : CrmColors.internationalBlue;
                      final statusColor = q.isWon
                          ? CrmColors.domesticGreen
                          : q.isLost
                          ? CrmColors.dangerRed
                          : CrmColors.warningAmber;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: const BorderSide(color: CrmColors.border),
                        ),
                        child: ListTile(
                          title: Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                '${q.companyName} — ${q.productName}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              _SmallTag(text: q.marketType, color: mColor),
                              _SmallTag(
                                text: q.incoterm,
                                color: CrmColors.navy,
                              ),
                              _SmallTag(text: q.status, color: statusColor),
                            ],
                          ),
                          subtitle: Text(
                            'Value: ${q.currency} ${NumberFormat('#,##0.##').format(q.amount)} (₹${NumberFormat('#,##0').format(q.effectiveInrValue(p.settings.usdToInrRate).round())}) • Qty: ${q.quantity} ${q.unit} • Date: ${q.quoteDate}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: CrmColors.textMuted,
                            ),
                          ),
                          trailing: Wrap(
                            spacing: 4,
                            children: [
                              if (!q.isWon)
                                TextButton(
                                  onPressed: () => p.saveQuotation(
                                    q.copyWith(
                                      status: 'Won',
                                      orderDate: IstSchedule.todayKey(),
                                    ),
                                  ),
                                  child: const Text(
                                    'Mark Won',
                                    style: TextStyle(
                                      color: CrmColors.domesticGreen,
                                    ),
                                  ),
                                ),
                              if (!q.isLost && !q.isWon)
                                TextButton(
                                  onPressed: () => p.saveQuotation(
                                    q.copyWith(status: 'Lost'),
                                  ),
                                  child: const Text(
                                    'Lost',
                                    style: TextStyle(
                                      color: CrmColors.dangerRed,
                                    ),
                                  ),
                                ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: CrmColors.dangerRed,
                                ),
                                onPressed: () => p.deleteQuotation(q.id),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddQuotationDialog(
    BuildContext context,
    BuyerProvider p,
  ) async {
    Buyer? selectedBuyer = p.buyers.isNotEmpty ? p.buyers.first : null;
    String market = p.marketFilter != 'All'
        ? p.marketFilter
        : (selectedBuyer?.marketType ?? 'International');
    String product = AmarFoodsCatalog.products.first.name;
    String currency = market == 'Domestic' ? 'INR' : 'USD';
    String incoterm = market == 'Domestic' ? 'Ex-Factory' : 'FOB';
    final companyCtrl = TextEditingController(
      text: selectedBuyer?.company ?? '',
    );
    final qtyCtrl = TextEditingController(text: '24');
    final amountCtrl = TextEditingController(text: '0');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: const Text(
            'Create Quotation / Order',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (p.buyers.isNotEmpty)
                    DropdownButtonFormField<Buyer?>(
                      initialValue: selectedBuyer,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Company',
                        border: OutlineInputBorder(),
                      ),
                      items: p.buyers
                          .take(100)
                          .map(
                            (b) => DropdownMenuItem<Buyer?>(
                              value: b,
                              child: Text(
                                '${b.company} (${b.marketType})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        setDState(() {
                          selectedBuyer = v;
                          if (v != null) {
                            companyCtrl.text = v.company;
                            market = v.marketType;
                            currency = market == 'Domestic' ? 'INR' : 'USD';
                            incoterm = market == 'Domestic'
                                ? 'Ex-Factory'
                                : 'FOB';
                          }
                        });
                      },
                    )
                  else
                    TextField(
                      controller: companyCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Company Name *',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: product,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Product',
                      border: OutlineInputBorder(),
                    ),
                    items: AmarFoodsCatalog.products
                        .map(
                          (pr) => DropdownMenuItem(
                            value: pr.name,
                            child: Text(
                              pr.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDState(() => product = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: amountCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Total Value ($currency)',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: currency,
                          decoration: const InputDecoration(
                            labelText: 'Currency',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'USD', child: Text('USD')),
                            DropdownMenuItem(value: 'INR', child: Text('INR')),
                          ],
                          onChanged: (v) {
                            if (v != null) setDState(() => currency = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: qtyCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Quantity (MT)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: incoterm,
                          decoration: const InputDecoration(
                            labelText: 'Terms',
                            border: OutlineInputBorder(),
                          ),
                          items: ['FOB', 'CIF', 'CFR', 'Ex-Factory', 'FOR']
                              .map(
                                (e) =>
                                    DropdownMenuItem(value: e, child: Text(e)),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setDState(() => incoterm = v);
                          },
                        ),
                      ),
                    ],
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
                final comp = selectedBuyer?.company ?? companyCtrl.text.trim();
                if (comp.isEmpty) return;
                await p.saveQuotation(
                  QuotationOrder(
                    id: '',
                    buyerId: selectedBuyer?.id ?? '',
                    companyName: comp,
                    marketType: market,
                    location: selectedBuyer?.effectiveLocation ?? '',
                    productName: product,
                    quantity: double.tryParse(qtyCtrl.text.trim()) ?? 0,
                    amount: double.tryParse(amountCtrl.text.trim()) ?? 0,
                    currency: currency,
                    incoterm: incoterm,
                    status: 'Open',
                    quoteDate: IstSchedule.todayKey(),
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
    companyCtrl.dispose();
    qtyCtrl.dispose();
    amountCtrl.dispose();
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// 5. REPORTS MODULE
// ═════════════════════════════════════════════════════════════════════════════
class ReportsView extends StatelessWidget {
  final BuyerProvider provider;
  const ReportsView({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final m = provider.metrics;
    final summaryText =
        '''
AMAR FOODS CRM — EXECUTIVE SALES REPORT (${IstSchedule.todayKey()} IST)
• Total Companies: ${m.totalCompanies} (Intl: ${m.intlTotalCompanies} | Domestic: ${m.domTotalCompanies})
• Qualified Leads: ${m.qualifiedLeads} (Intl: ${m.intlQualifiedLeads} | Domestic: ${m.domQualifiedLeads})
• Active RFQs: ${m.activeRfqs} (Intl: ${m.intlActiveRfqs} | Domestic: ${m.domActiveRfqs})
• Open Quotations: ${m.openQuotations} (Intl: ${m.intlOpenQuotations} | Domestic: ${m.domOpenQuotations})
• Won Orders: ${m.wonOrders} (Export: ${m.intlConfirmedExportOrders} | Domestic: ${m.domConfirmedOrders})
• Confirmed Sales Value: ₹${NumberFormat('#,##0').format(m.confirmedSalesValueInr.round())}
• Overdue Follow-ups: ${m.overdueFollowups} | Due Today: ${m.followupsDueToday}
''';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ModuleBanner(
            title: 'Combined & Market Sales Reports',
            subtitle:
                'International Export vs Domestic India performance metrics',
            icon: Icons.summarize_rounded,
            action: OutlinedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: summaryText));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Report summary copied to clipboard!'),
                  ),
                );
              },
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text('Copy Summary'),
            ),
          ),
          const SizedBox(height: 16),
          MarketSplitChartCard(
            internationalCount: m.intlTotalCompanies,
            domesticCount: m.domTotalCompanies,
          ),
          const SizedBox(height: 16),
          MonthlyTrendChartCard(
            title: '6-Month Sales Value (INR)',
            subtitle: 'Confirmed International vs Domestic order value',
            points: m.monthlySalesValueInr,
            isCurrencyInr: true,
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: RankedBarListCard(
                  title: 'Top Export Countries',
                  subtitle: 'International leads',
                  icon: Icons.flag_outlined,
                  barColor: CrmColors.internationalBlue,
                  items: m.countryWiseLeads,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: RankedBarListCard(
                  title: 'Top Indian States',
                  subtitle: 'Domestic leads',
                  icon: Icons.location_on_outlined,
                  barColor: CrmColors.domesticGreen,
                  items: m.stateWiseLeads,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// 6. SETTINGS MODULE
// ═════════════════════════════════════════════════════════════════════════════
class SettingsView extends StatefulWidget {
  final BuyerProvider provider;
  const SettingsView({super.key, required this.provider});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  late TextEditingController _usdCtrl;
  late TextEditingController _followupDaysCtrl;
  bool _legacySync = false;
  bool _checkingConn = false;

  @override
  void initState() {
    super.initState();
    _usdCtrl = TextEditingController(
      text: widget.provider.settings.usdToInrRate.toStringAsFixed(2),
    );
    _followupDaysCtrl = TextEditingController(
      text: widget.provider.settings.defaultFollowupDays.toString(),
    );
    _legacySync = widget.provider.settings.enableLegacySheetSync;
  }

  @override
  void dispose() {
    _usdCtrl.dispose();
    _followupDaysCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.provider;
    final conn = p.firestoreConnected;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _ModuleBanner(
            title: 'CRM Settings & Schedule Configuration',
            subtitle:
                'Firebase Firestore connectivity, Asia/Kolkata schedule, and currency preferences',
            icon: Icons.settings_rounded,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: CrmColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Business Working Schedule (Asia/Kolkata IST)',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: CrmColors.navy,
                  ),
                ),
                const SizedBox(height: 10),
                const ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.public_rounded,
                    color: CrmColors.internationalBlue,
                  ),
                  title: Text(
                    '10:00 AM – 11:30 AM IST: Indonesia, Malaysia, Vietnam, United Arab Emirates & Saudi Arabia',
                  ),
                  subtitle: Text(
                    '10:00–10:25 Inquiries & Samples • 10:25–10:55 Due Follow-Ups • 10:55–11:30 New Outreach (AF-10/06/09 Garlic, AF-05/01 Onion, AF-44 Birista, AF-38 Cumin, AF-46 Sesame)',
                  ),
                ),
                const ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.storefront_rounded,
                    color: CrmColors.domesticGreen,
                  ),
                  title: Text('11:30 AM – 1:00 PM IST: India (Domestic Sales)'),
                  subtitle: Text(
                    '11:30–12:00 WhatsApp/Email Inquiries & Domestic Samples • 12:00–1:00 8–10 Calls & Quotes (AF-01..AF-21 Onion, AF-06..AF-10 Garlic, AF-44 Birista)',
                  ),
                ),
                const ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.restaurant_rounded,
                    color: CrmColors.lunchSlate,
                  ),
                  title: Text('1:00 PM – 2:00 PM IST: Lunch Break (Blocked)'),
                  subtitle: Text(
                    'Task scheduling disabled; excluded from productive work metrics',
                  ),
                ),
                const ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.manage_search_rounded,
                    color: CrmColors.internationalBlue,
                  ),
                  title: Text(
                    '2:00 PM – 3:00 PM IST: BigTradeData & LinkedIn Research',
                  ),
                  subtitle: Text(
                    '2:00–2:30 Pull 8–10 active India-importing buyers for this week’s countries • 2:30–3:00 Map 10–15 decision-makers (+ Add Person) + 10 invites',
                  ),
                ),
                const ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.public_rounded,
                    color: CrmColors.internationalBlue,
                  ),
                  title: Text(
                    '3:00 PM – 5:30 PM IST: Germany, Netherlands & United Kingdom',
                  ),
                  subtitle: Text(
                    '3:00–3:30 Inquiries, COAs & EU/UK Samples • 3:30–4:15 Due Follow-Ups • 4:15–5:30 New Outreach (AF-01/03/05 White Onion, AF-45 Toasted, AF-44 Birista, AF-12 Red Onion)',
                  ),
                ),
                const ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.public_rounded,
                    color: CrmColors.internationalBlue,
                  ),
                  title: Text(
                    '5:30 PM – 7:00 PM IST: United States, Brazil & Sample Closing',
                  ),
                  subtitle: Text(
                    '5:30–6:15 USA/Brazil Outreach (AF-04/05 Onion, AF-09/10 Garlic, AF-45 Toasted, AF-47 Hulled Sesame) • 6:15–6:45 Final Inquiry Sweep & Qualified Samples • 6:45–7:00 CRM Hygiene',
                  ),
                ),
                const Divider(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _usdCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'USD → INR Exchange Rate',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: TextField(
                        controller: _followupDaysCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Default Follow-Up Interval (Days)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Enable Legacy Google Sheets Mirror Sync',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                  subtitle: const Text(
                    'Firestore is primary. Enable only if you also want background writes to the legacy Apps Script.',
                    style: TextStyle(fontSize: 11.5),
                  ),
                  value: _legacySync,
                  onChanged: (v) => setState(() => _legacySync = v),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: CrmColors.navy,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () async {
                        final rate =
                            double.tryParse(_usdCtrl.text.trim()) ?? 88.0;
                        final days =
                            int.tryParse(_followupDaysCtrl.text.trim()) ?? 4;
                        await p.saveSettings(
                          p.settings.copyWith(
                            usdToInrRate: rate > 0 ? rate : 88.0,
                            defaultFollowupDays: days > 0 ? days : 4,
                            enableLegacySheetSync: _legacySync,
                          ),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Settings saved to Firestore!'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.save_rounded, size: 16),
                      label: const Text('Save Settings'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _checkingConn
                          ? null
                          : () async {
                              setState(() => _checkingConn = true);
                              final ok = await p.checkFirestoreConnection();
                              setState(() => _checkingConn = false);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ok
                                          ? 'Firestore connection verified (project: amarfoods-crm).'
                                          : 'Firestore connection check failed — check network/rules.',
                                    ),
                                    backgroundColor: ok
                                        ? CrmColors.domesticGreen
                                        : CrmColors.dangerRed,
                                  ),
                                );
                              }
                            },
                      icon: const Icon(Icons.cloud_done_outlined, size: 16),
                      label: Text(
                        _checkingConn
                            ? 'Checking...'
                            : 'Test Firestore Connection',
                      ),
                    ),
                    if (conn != null)
                      _SmallTag(
                        text: conn ? 'Firestore Online' : 'Offline / Fallback',
                        color: conn
                            ? CrmColors.domesticGreen
                            : CrmColors.warningAmber,
                      ),
                  ],
                ),
                const Divider(height: 28),
                const Text(
                  'Pipeline Maintenance',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: CrmColors.navy,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Safely reset overdue follow-up dates to today or clear Qualified flags without deleting any company records.',
                  style: TextStyle(fontSize: 12, color: CrmColors.textMuted),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final count = await p.clearAllFollowups();
                        if (!context.mounted) return;
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              'Cleared follow-up dates on $count buyer(s). All follow-ups set to 0.',
                            ),
                            backgroundColor: CrmColors.domesticGreen,
                          ),
                        );
                      },
                      icon: const Icon(Icons.clear_all_rounded, size: 16),
                      label: Text(
                        'Clear All Follow-Ups to 0 (${p.metrics.overdueFollowups + p.metrics.followupsDueToday + p.metrics.upcomingFollowupList.length})',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: p.metrics.overdueFollowups == 0
                          ? null
                          : () async {
                              final messenger = ScaffoldMessenger.of(context);
                              final count = await p
                                  .rescheduleAllOverdueToToday();
                              if (!context.mounted) return;
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Rescheduled $count overdue follow-up(s) to today.',
                                  ),
                                  backgroundColor: CrmColors.domesticGreen,
                                ),
                              );
                            },
                      icon: const Icon(Icons.update_rounded, size: 16),
                      label: Text(
                        'Reschedule Overdue to Today (${p.metrics.overdueFollowups})',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: p.metrics.qualifiedLeads == 0
                          ? null
                          : () async {
                              final messenger = ScaffoldMessenger.of(context);
                              final count = await p.resetQualifiedLeads();
                              if (!context.mounted) return;
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Cleared Qualified flag on $count lead(s).',
                                  ),
                                  backgroundColor: CrmColors.navy,
                                ),
                              );
                            },
                      icon: const Icon(Icons.layers_clear_outlined, size: 16),
                      label: Text(
                        'Clear Qualified Flags (${p.metrics.qualifiedLeads})',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// SHARED HELPER WIDGETS
// ═════════════════════════════════════════════════════════════════════════════
class _ModuleBanner extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget? action;

  const _ModuleBanner({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CrmColors.border),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: CrmColors.navy.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: CrmColors.navy, size: 22),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: CrmColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: CrmColors.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          ?action,
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final String message;
  const _EmptyCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CrmColors.border),
      ),
      child: Text(
        message,
        style: const TextStyle(color: CrmColors.textMuted, fontSize: 13),
      ),
    );
  }
}

class _SmallTag extends StatelessWidget {
  final String text;
  final Color color;
  const _SmallTag({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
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
