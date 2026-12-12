import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/buyer.dart';
import '../models/buyer_contact.dart';
import '../models/product_catalog.dart';
import '../utils/ist_schedule.dart';

class _ContactEntry {
  final String id;
  final TextEditingController nameCtrl;
  String role;
  final TextEditingController linkedInCtrl;
  final TextEditingController emailCtrl;

  _ContactEntry({
    String? id,
    required this.nameCtrl,
    this.role = 'Procurement',
    required this.linkedInCtrl,
    required this.emailCtrl,
  }) : id = id ?? UniqueKey().toString();

  void dispose() {
    nameCtrl.dispose();
    linkedInCtrl.dispose();
    emailCtrl.dispose();
  }
}

class BuyerDialog extends StatefulWidget {
  final Buyer? buyer;
  final int nextSrNo;
  final List<Buyer> existingBuyers;
  final String? defaultMarket;
  final Function(Buyer buyer) onSave;

  const BuyerDialog({
    super.key,
    this.buyer,
    this.nextSrNo = 1,
    this.existingBuyers = const [],
    this.defaultMarket,
    required this.onSave,
  });

  @override
  State<BuyerDialog> createState() => _BuyerDialogState();
}

class _BuyerDialogState extends State<BuyerDialog> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _companyCtrl;
  final List<TextEditingController> _emailCtrls = [];
  late TextEditingController _websiteCtrl;
  final List<TextEditingController> _phoneCtrls = [];
  late TextEditingController _followUpDateCtrl;
  late TextEditingController _notesCtrl;
  late TextEditingController _countryCtrl;
  late TextEditingController _stateCtrl;
  late TextEditingController _cityCtrl;
  late TextEditingController _clusterCtrl;
  late TextEditingController _callsCtrl;
  final List<_ContactEntry> _contactEntries = [];

  String _connectionType = 'Email';
  String _status = 'New';
  String _clientReply = 'Pending';
  String _marketType = 'International';
  String _buyerCategory = '';
  String _priority = 'Medium';
  bool _qualified = false;
  final List<String> _interestedProducts = [];
  String? _validationError;

  final List<String> _connectionTypes = [
    'Email',
    'WhatsApp',
    'LinkedIn',
    'Phone Call',
    'Viber',
    'Web Form',
    'Social Media',
  ];
  final List<String> _statuses = [
    'New',
    'Contacted',
    'First Email Sent',
    'Follow-Up Sent',
    'Qualified',
    'Interested',
    'Replied',
    'Converted',
    'Hold',
    'Lost',
  ];
  final List<String> _clientReplies = [
    'Pending',
    'Hold',
    'Yes',
    'No',
    'No Interest',
  ];
  final List<String> _marketTypes = ['International', 'Domestic'];

  @override
  void initState() {
    super.initState();
    final b = widget.buyer;

    _companyCtrl = TextEditingController(text: b?.company ?? '');

    final rawEmails = b?.email ?? '';
    final emailList = rawEmails
        .split(RegExp(r'[,;/]\s*'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (emailList.isEmpty) {
      _emailCtrls.add(TextEditingController());
    } else {
      for (var em in emailList) {
        _emailCtrls.add(TextEditingController(text: em));
      }
    }

    _websiteCtrl = TextEditingController(text: b?.website ?? '');

    final rawPhone = b?.phone ?? '';
    final phoneList = rawPhone
        .split(RegExp(r'[,;\n]\s*'))
        .map((p) {
          String s = p.trim();
          if (s.startsWith("'")) s = s.substring(1).trim();
          return s;
        })
        .where((p) {
          final lower = p.toLowerCase();
          return p.isNotEmpty &&
              !lower.contains('#error') &&
              lower != 'n/a' &&
              p != '-' &&
              lower != 'null';
        })
        .toList();
    if (phoneList.isEmpty) {
      _phoneCtrls.add(TextEditingController());
    } else {
      for (var ph in phoneList) {
        _phoneCtrls.add(TextEditingController(text: ph));
      }
    }

    String dateVal = b?.nextDueDate ?? '';
    if (dateVal.isNotEmpty) {
      try {
        DateTime parsed = DateFormat('yyyy-MM-dd').parse(dateVal);
        dateVal = DateFormat('dd-MM-yyyy').format(parsed);
      } catch (_) {}
    }
    _followUpDateCtrl = TextEditingController(text: dateVal);
    _notesCtrl = TextEditingController(text: b?.notesWithoutContacts ?? '');
    _countryCtrl = TextEditingController(text: b?.country ?? '');
    _stateCtrl = TextEditingController(text: b?.state ?? '');
    _cityCtrl = TextEditingController(text: b?.city ?? '');
    _clusterCtrl = TextEditingController(text: b?.industrialCluster ?? '');
    _callsCtrl = TextEditingController(text: (b?.callsMade ?? 0).toString());
    _buyerCategory = b?.buyerCategory ?? '';
    _priority = Buyer.priorityOptions.contains(b?.priority)
        ? b!.priority
        : 'Medium';
    _qualified = b?.qualified ?? false;
    if (b != null) {
      _interestedProducts.addAll(b.interestedProducts);
    }

    final initialContacts = b?.contacts ?? [];
    final isFallbackSingle =
        initialContacts.length == 1 &&
        initialContacts.first.name == b?.company &&
        initialContacts.first.linkedInUrl == b?.website;

    if (!isFallbackSingle) {
      for (var c in initialContacts) {
        if (c.name.isNotEmpty || c.linkedInUrl.isNotEmpty) {
          _contactEntries.add(
            _ContactEntry(
              nameCtrl: TextEditingController(text: c.name),
              role: c.role,
              linkedInCtrl: TextEditingController(text: c.linkedInUrl),
              emailCtrl: TextEditingController(text: c.email),
            ),
          );
        }
      }
    }

    final initialMarket =
        b?.marketType ?? widget.defaultMarket ?? 'International';
    _marketType = initialMarket.toLowerCase().contains('dom')
        ? 'Domestic'
        : 'International';

    _connectionType = b?.connectionMethod.isNotEmpty == true
        ? b!.connectionMethod
        : 'Email';
    _status = b?.status.isNotEmpty == true ? b!.status : 'New';
    _clientReply = b?.clientReply.isNotEmpty == true
        ? b!.clientReply
        : 'Pending';
  }

  void _addContactEntry([BuyerContact? contact]) {
    setState(() {
      _contactEntries.add(
        _ContactEntry(
          nameCtrl: TextEditingController(text: contact?.name ?? ''),
          role: contact?.role ?? 'Procurement',
          linkedInCtrl: TextEditingController(text: contact?.linkedInUrl ?? ''),
          emailCtrl: TextEditingController(text: contact?.email ?? ''),
        ),
      );
    });
  }

  void _removeContactEntry(int index) {
    if (index >= _contactEntries.length) return;
    setState(() {
      _contactEntries[index].dispose();
      _contactEntries.removeAt(index);
    });
  }

  void _addEmailField([String text = '']) {
    setState(() {
      _emailCtrls.add(TextEditingController(text: text));
    });
  }

  void _removeEmailField(int index) {
    if (_emailCtrls.length <= 1) return;
    setState(() {
      _emailCtrls[index].dispose();
      _emailCtrls.removeAt(index);
    });
  }

  void _addPhoneField([String text = '']) {
    setState(() {
      _phoneCtrls.add(TextEditingController(text: text));
    });
  }

  void _removePhoneField(int index) {
    if (_phoneCtrls.length <= 1) return;
    setState(() {
      _phoneCtrls[index].dispose();
      _phoneCtrls.removeAt(index);
    });
  }

  @override
  void dispose() {
    _companyCtrl.dispose();
    for (var ctrl in _emailCtrls) {
      ctrl.dispose();
    }
    _websiteCtrl.dispose();
    for (var ctrl in _phoneCtrls) {
      ctrl.dispose();
    }
    _followUpDateCtrl.dispose();
    _notesCtrl.dispose();
    _countryCtrl.dispose();
    _stateCtrl.dispose();
    _cityCtrl.dispose();
    _clusterCtrl.dispose();
    _callsCtrl.dispose();
    for (var ce in _contactEntries) {
      ce.dispose();
    }
    super.dispose();
  }

  Future<void> _selectDate() async {
    DateTime initial = DateTime.now();
    try {
      if (_followUpDateCtrl.text.isNotEmpty) {
        initial = DateFormat('dd-MM-yyyy').parse(_followUpDateCtrl.text);
      }
    } catch (_) {}

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF009647),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Color(0xFF0F172A),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      if (picked.weekday == DateTime.sunday) {
        // Skip Sunday -> Monday
        final monday = picked.add(const Duration(days: 1));
        _followUpDateCtrl.text = DateFormat('dd-MM-yyyy').format(monday);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: Color(0xFF8B2C69),
              content: Text(
                'Sunday selected. Automatically shifted to Monday for business delivery.',
              ),
            ),
          );
        }
      } else {
        _followUpDateCtrl.text = DateFormat('dd-MM-yyyy').format(picked);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isEditing = widget.buyer != null;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 650;

    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      insetPadding: isMobile
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 24)
          : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: SelectionArea(
        child: SizedBox(
          width: isMobile ? screenWidth * 0.96 : 760,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Bar
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 16 : 24,
                  vertical: 14,
                ),
                color: Colors.white,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        isEditing
                            ? 'Edit Importer Lead Specs'
                            : 'Add New Importer Lead',
                        style: TextStyle(
                          color: const Color(0xFF0F172A),
                          fontWeight: FontWeight.bold,
                          fontSize: isMobile ? 15 : 18,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF8B2C69).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: const Color(
                            0xFF8B2C69,
                          ).withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        'Sr. No. #${isEditing ? widget.buyer!.srNo : widget.nextSrNo}',
                        style: const TextStyle(
                          color: Color(0xFF8B2C69),
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: Colors.grey,
                        size: 20,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),

              // Form Body
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(isMobile ? 16 : 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ROW 1: Importer Company | Email Addresses
                        _buildFormPair(
                          isMobile,
                          _buildLabeledField(
                            label: 'Importer Company *',
                            child: TextFormField(
                              controller: _companyCtrl,
                              style: const TextStyle(
                                color: Color(0xFF0F172A),
                                fontSize: 13,
                              ),
                              decoration: _inputDecoration('Company Name'),
                              validator: (val) =>
                                  (val == null || val.trim().isEmpty)
                                  ? 'Company Name is required'
                                  : null,
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Email Addresses (Optional)',
                                style: const TextStyle(
                                  color: Color(0xFF334155),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Press Enter or click + Add Email to add another email.',
                                style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 6),
                              ..._emailCtrls.asMap().entries.map((entry) {
                                final idx = entry.key;
                                final ctrl = entry.value;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: TextFormField(
                                          controller: ctrl,
                                          style: const TextStyle(
                                            color: Color(0xFF0F172A),
                                            fontSize: 13,
                                          ),
                                          textInputAction: TextInputAction.next,
                                          onFieldSubmitted: (_) =>
                                              _addEmailField(),
                                          decoration: _inputDecoration(
                                            idx == 0
                                                ? 'Primary Email (primary@company.com)'
                                                : 'Secondary Email ${idx + 1}',
                                          ),
                                        ),
                                      ),
                                      if (idx > 0) ...[
                                        const SizedBox(width: 4),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            color: Color(0xFFEF4444),
                                            size: 18,
                                          ),
                                          onPressed: () =>
                                              _removeEmailField(idx),
                                          tooltip: 'Remove Email',
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              }),
                              InkWell(
                                onTap: () => _addEmailField(),
                                borderRadius: BorderRadius.circular(6),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(
                                      0xFF009647,
                                    ).withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: const Color(
                                        0xFF009647,
                                      ).withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.add_rounded,
                                        color: Color(0xFF009647),
                                        size: 16,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        '+ Add Email Field',
                                        style: TextStyle(
                                          color: Color(0xFF009647),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // ROW 2: Website URL | Phone / WhatsApp
                        _buildFormPair(
                          isMobile,
                          _buildLabeledField(
                            label: _connectionType == 'LinkedIn'
                                ? 'LinkedIn Profile / Website URL'
                                : 'Website URL',
                            child: TextFormField(
                              controller: _websiteCtrl,
                              style: const TextStyle(
                                color: Color(0xFF0F172A),
                                fontSize: 13,
                              ),
                              decoration: _inputDecoration(
                                _connectionType == 'LinkedIn'
                                    ? 'https://www.linkedin.com/in/... or website'
                                    : 'https://...',
                              ),
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Phone / WhatsApp (Multiple)',
                                style: TextStyle(
                                  color: Color(0xFF334155),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Press Enter or click + Add Phone to add another phone.',
                                style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 6),
                              ..._phoneCtrls.asMap().entries.map((entry) {
                                final idx = entry.key;
                                final ctrl = entry.value;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: TextFormField(
                                          controller: ctrl,
                                          style: const TextStyle(
                                            color: Color(0xFF0F172A),
                                            fontSize: 13,
                                          ),
                                          textInputAction: TextInputAction.next,
                                          onFieldSubmitted: (_) =>
                                              _addPhoneField(),
                                          decoration: _inputDecoration(
                                            idx == 0
                                                ? 'Primary Phone (+91 92055 58838)'
                                                : 'Secondary Phone ${idx + 1}',
                                          ),
                                        ),
                                      ),
                                      if (idx > 0) ...[
                                        const SizedBox(width: 4),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            color: Color(0xFFEF4444),
                                            size: 18,
                                          ),
                                          onPressed: () =>
                                              _removePhoneField(idx),
                                          tooltip: 'Remove Phone',
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              }),
                              InkWell(
                                onTap: () => _addPhoneField(),
                                borderRadius: BorderRadius.circular(6),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(
                                      0xFF009647,
                                    ).withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: const Color(
                                        0xFF009647,
                                      ).withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.add_rounded,
                                        color: Color(0xFF009647),
                                        size: 16,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        '+ Add Phone Field',
                                        style: TextStyle(
                                          color: Color(0xFF009647),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // ROW 3: Market Segment | Connection Type
                        _buildFormPair(
                          isMobile,
                          _buildLabeledField(
                            label: 'Market Segment *',
                            child: DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: _marketTypes.contains(_marketType)
                                  ? _marketType
                                  : 'International',
                              dropdownColor: Colors.white,
                              style: const TextStyle(
                                color: Color(0xFF0F172A),
                                fontSize: 13,
                              ),
                              decoration: _inputDecoration(''),
                              items: const [
                                DropdownMenuItem(
                                  value: 'International',
                                  child: Text('🌍 International (Export)'),
                                ),
                                DropdownMenuItem(
                                  value: 'Domestic',
                                  child: Text('🇮🇳 Domestic (India)'),
                                ),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() {
                                    _marketType = val;
                                    final allowed = val == 'Domestic'
                                        ? Buyer.domesticCategories
                                        : Buyer.internationalCategories;
                                    if (!allowed.contains(_buyerCategory)) {
                                      _buyerCategory = '';
                                    }
                                  });
                                }
                              },
                            ),
                          ),
                          _buildLabeledField(
                            label: 'Connection Type',
                            child: DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue:
                                  _connectionTypes.contains(_connectionType)
                                  ? _connectionType
                                  : _connectionTypes.first,
                              dropdownColor: Colors.white,
                              style: const TextStyle(
                                color: Color(0xFF0F172A),
                                fontSize: 13,
                              ),
                              decoration: _inputDecoration(''),
                              items: _connectionTypes
                                  .map(
                                    (t) => DropdownMenuItem(
                                      value: t,
                                      child: Text(t),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _connectionType = val);
                                }
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // ROW 3b: Market-Specific Location & Category Fields
                        if (_marketType == 'International')
                          _buildFormPair(
                            isMobile,
                            _buildLabeledField(
                              label: 'Country (International)',
                              child: TextFormField(
                                controller: _countryCtrl,
                                style: const TextStyle(
                                  color: Color(0xFF0F172A),
                                  fontSize: 13,
                                ),
                                decoration: _inputDecoration(
                                  'e.g., Germany, USA, Vietnam, UAE',
                                ),
                              ),
                            ),
                            _buildLabeledField(
                              label: 'International Buyer Category',
                              child: DropdownButtonFormField<String>(
                                initialValue:
                                    Buyer.internationalCategories.contains(
                                      _buyerCategory,
                                    )
                                    ? _buyerCategory
                                    : null,
                                hint: const Text(
                                  'Select category',
                                  style: TextStyle(fontSize: 13),
                                ),
                                dropdownColor: Colors.white,
                                style: const TextStyle(
                                  color: Color(0xFF0F172A),
                                  fontSize: 13,
                                ),
                                decoration: _inputDecoration(''),
                                items: Buyer.internationalCategories
                                    .map(
                                      (c) => DropdownMenuItem(
                                        value: c,
                                        child: Text(c),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) =>
                                    setState(() => _buyerCategory = val ?? ''),
                              ),
                            ),
                          )
                        else ...[
                          _buildFormPair(
                            isMobile,
                            _buildLabeledField(
                              label: 'Indian State (Domestic)',
                              child: TextFormField(
                                controller: _stateCtrl,
                                style: const TextStyle(
                                  color: Color(0xFF0F172A),
                                  fontSize: 13,
                                ),
                                decoration: _inputDecoration(
                                  'e.g., Gujarat, Maharashtra, Rajasthan',
                                ),
                              ),
                            ),
                            _buildLabeledField(
                              label: 'City',
                              child: TextFormField(
                                controller: _cityCtrl,
                                style: const TextStyle(
                                  color: Color(0xFF0F172A),
                                  fontSize: 13,
                                ),
                                decoration: _inputDecoration(
                                  'e.g., Ahmedabad, Unjha, Indore',
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          _buildFormPair(
                            isMobile,
                            _buildLabeledField(
                              label: 'Industrial Cluster / Hub',
                              child: TextFormField(
                                controller: _clusterCtrl,
                                style: const TextStyle(
                                  color: Color(0xFF0F172A),
                                  fontSize: 13,
                                ),
                                decoration: _inputDecoration(
                                  'e.g., Unjha Spice Hub, Naroda GIDC',
                                ),
                              ),
                            ),
                            _buildLabeledField(
                              label: 'Domestic Buyer Category',
                              child: DropdownButtonFormField<String>(
                                initialValue:
                                    Buyer.domesticCategories.contains(
                                      _buyerCategory,
                                    )
                                    ? _buyerCategory
                                    : null,
                                hint: const Text(
                                  'Select category',
                                  style: TextStyle(fontSize: 13),
                                ),
                                dropdownColor: Colors.white,
                                style: const TextStyle(
                                  color: Color(0xFF0F172A),
                                  fontSize: 13,
                                ),
                                decoration: _inputDecoration(''),
                                items: Buyer.domesticCategories
                                    .map(
                                      (c) => DropdownMenuItem(
                                        value: c,
                                        child: Text(c),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) =>
                                    setState(() => _buyerCategory = val ?? ''),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),

                        // ROW 3c: Priority | Calls Made | Qualified Flag
                        _buildFormPair(
                          isMobile,
                          _buildLabeledField(
                            label: 'Priority',
                            child: DropdownButtonFormField<String>(
                              initialValue: _priority,
                              dropdownColor: Colors.white,
                              style: const TextStyle(
                                color: Color(0xFF0F172A),
                                fontSize: 13,
                              ),
                              decoration: _inputDecoration(''),
                              items: Buyer.priorityOptions
                                  .map(
                                    (pr) => DropdownMenuItem(
                                      value: pr,
                                      child: Text(pr),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _priority = val);
                                }
                              },
                            ),
                          ),
                          _buildLabeledField(
                            label: 'Calls Made & Qualification',
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 90,
                                  child: TextFormField(
                                    controller: _callsCtrl,
                                    keyboardType: TextInputType.number,
                                    style: const TextStyle(
                                      color: Color(0xFF0F172A),
                                      fontSize: 13,
                                    ),
                                    decoration: _inputDecoration('0'),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: CheckboxListTile(
                                    contentPadding: EdgeInsets.zero,
                                    dense: true,
                                    title: const Text(
                                      'Qualified Lead',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    value: _qualified,
                                    onChanged: (v) =>
                                        setState(() => _qualified = v ?? false),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Interested Products Quick Selector
                        _buildLabeledField(
                          label:
                              'Interested Products (Own-Manufactured & Sourced)',
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children:
                                [
                                  'Dehydrated White Onion',
                                  'Dehydrated Red Onion',
                                  'Dehydrated Pink Onion',
                                  'Dehydrated Garlic',
                                  'Crispy Fried Onion',
                                  'Cumin',
                                  'Coriander',
                                  'Fennel',
                                  'Turmeric',
                                  'Sesame',
                                  'Dry Ginger',
                                  'Moringa',
                                  'Kasuri Methi',
                                ].map((prod) {
                                  final isSel = _interestedProducts.contains(
                                    prod,
                                  );
                                  final isOwn =
                                      AmarFoodsCatalog.classifyProductName(
                                        prod,
                                      ) ==
                                      ProductSourceType.ownManufactured;
                                  return FilterChip(
                                    label: Text(
                                      prod,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: isSel
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: isSel
                                            ? Colors.white
                                            : const Color(0xFF334155),
                                      ),
                                    ),
                                    selected: isSel,
                                    selectedColor: isOwn
                                        ? const Color(0xFF7D245E)
                                        : const Color(0xFF009846),
                                    backgroundColor: const Color(0xFFF8FAFC),
                                    onSelected: (checked) {
                                      setState(() {
                                        if (checked) {
                                          _interestedProducts.add(prod);
                                        } else {
                                          _interestedProducts.remove(prod);
                                        }
                                      });
                                    },
                                  );
                                }).toList(),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // ROW 4: Current Status | Client Reply
                        _buildFormPair(
                          isMobile,
                          _buildLabeledField(
                            label: 'Current Status *',
                            child: DropdownButtonFormField<String>(
                              initialValue: _statuses.contains(_status)
                                  ? _status
                                  : _statuses.first,
                              dropdownColor: Colors.white,
                              style: const TextStyle(
                                color: Color(0xFF0F172A),
                                fontSize: 13,
                              ),
                              decoration: _inputDecoration(''),
                              items: _statuses
                                  .map(
                                    (s) => DropdownMenuItem(
                                      value: s,
                                      child: Text(s),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) setState(() => _status = val);
                              },
                            ),
                          ),
                          _buildLabeledField(
                            label: 'Client Reply',
                            child: DropdownButtonFormField<String>(
                              initialValue:
                                  _clientReplies.contains(_clientReply)
                                  ? _clientReply
                                  : _clientReplies.first,
                              dropdownColor: Colors.white,
                              style: const TextStyle(
                                color: Color(0xFF0F172A),
                                fontSize: 13,
                              ),
                              decoration: _inputDecoration(''),
                              items: _clientReplies
                                  .map(
                                    (r) => DropdownMenuItem(
                                      value: r,
                                      child: Text(r),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _clientReply = val);
                                }
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // ROW 5: Next Follow-Up Date
                        _buildLabeledField(
                          label: 'Next Follow-Up Date',
                          child: TextFormField(
                            controller: _followUpDateCtrl,
                            readOnly: true,
                            onTap: _selectDate,
                            style: const TextStyle(
                              color: Color(0xFF0F172A),
                              fontSize: 13,
                            ),
                            decoration: _inputDecoration('dd-MM-yyyy').copyWith(
                              suffixIcon: IconButton(
                                icon: const Icon(
                                  Icons.calendar_today_outlined,
                                  color: Color(0xFF64748B),
                                  size: 18,
                                ),
                                onPressed: _selectDate,
                              ),
                            ),
                          ),
                        ),
                        // KEY DECISION-MAKERS & LINKEDIN CONTACTS
                        _buildDecisionMakersSection(isMobile),
                        const SizedBox(height: 18),

                        // ROW 6: Buyer Notes & Specifications
                        _buildLabeledField(
                          label: 'Buyer Notes & Specifications',
                          child: TextFormField(
                            controller: _notesCtrl,
                            maxLines: 4,
                            style: const TextStyle(
                              color: Color(0xFF0F172A),
                              fontSize: 13,
                            ),
                            decoration: _inputDecoration(
                              'Note preferred onion/garlic mesh sizes, packaging requirements, target pricing...',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const Divider(height: 1, color: Color(0xFFE2E8F0)),
              if (_validationError != null)
                Container(
                  width: double.infinity,
                  color: const Color(0xFFFEF2F2),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: Color(0xFFDC2626),
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _validationError!,
                          style: const TextStyle(
                            color: Color(0xFFDC2626),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Action Buttons
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 16 : 24,
                  vertical: 14,
                ),
                color: const Color(0xFFF8FAFC),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF64748B),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF009647),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: 2,
                      ),
                      onPressed: _saveForm,
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: Text(
                        isEditing ? 'Save Changes' : 'Create Importer Lead',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _saveForm() {
    if (!_formKey.currentState!.validate()) {
      setState(() {
        _validationError =
            'Please fill in the required Company Name marked with *.';
      });
      return;
    }
    if (_validationError != null) {
      setState(() => _validationError = null);
    }

    String standardDate = _followUpDateCtrl.text.trim();
    try {
      DateTime parsed = DateFormat('dd-MM-yyyy').parse(standardDate);
      standardDate = DateFormat('yyyy-MM-dd').format(parsed);
    } catch (_) {}

    final companyName = _companyCtrl.text.trim();
    final emailStr = _emailCtrls
        .map((c) => c.text.trim())
        .where((e) => e.isNotEmpty)
        .join(', ');

    final phoneStr = _phoneCtrls
        .map((c) => c.text.trim())
        .where((e) => e.isNotEmpty && !e.toLowerCase().contains('#error'))
        .join(', ');

    final contactsList = _contactEntries
        .map(
          (e) => BuyerContact(
            name: e.nameCtrl.text.trim(),
            role: e.role,
            linkedInUrl: e.linkedInCtrl.text.trim(),
            email: e.emailCtrl.text.trim(),
          ),
        )
        .where((c) => c.name.isNotEmpty || c.linkedInUrl.isNotEmpty)
        .toList();

    final notesWithContacts = Buyer.embedContactsInNotes(
      _notesCtrl.text.trim(),
      contactsList,
    );

    final bool isNewLead = widget.buyer == null;
    final srNoVal = isNewLead ? 0 : widget.buyer!.srNo;
    final newBuyer = Buyer(
      id: isNewLead ? '' : widget.buyer!.id,
      srNo: srNoVal,
      company: companyName,
      website: _websiteCtrl.text.trim(),
      email: emailStr,
      phone: phoneStr,
      connectionMethod: _connectionType,
      connectionDate: widget.buyer?.connectionDate ?? IstSchedule.todayKey(),
      firstEmailDate: widget.buyer?.firstEmailDate ?? '',
      nextDueDate: standardDate,
      clientReply: _clientReply,
      lastEmailDate: widget.buyer?.lastEmailDate ?? '',
      followupCount: widget.buyer?.followupCount ?? 0,
      status: _status,
      nextAction: widget.buyer?.nextAction ?? 'Follow-Up',
      notes: notesWithContacts,
      marketType: _marketType,
      country: _marketType == 'International' ? _countryCtrl.text.trim() : '',
      state: _marketType == 'Domestic' ? _stateCtrl.text.trim() : '',
      city: _marketType == 'Domestic' ? _cityCtrl.text.trim() : '',
      industrialCluster: _marketType == 'Domestic'
          ? _clusterCtrl.text.trim()
          : '',
      buyerCategory: _buyerCategory,
      interestedProducts: List<String>.from(_interestedProducts),
      priority: _priority,
      qualified: _qualified,
      callsMade:
          int.tryParse(_callsCtrl.text.trim()) ??
          (widget.buyer?.callsMade ?? 0),
      lastContactDate: widget.buyer?.lastContactDate ?? '',
      lostReason: widget.buyer?.lostReason ?? '',
      createdAt: widget.buyer?.createdAt ?? IstSchedule.todayKey(),
    );

    Buyer? duplicate;
    for (var b in widget.existingBuyers) {
      if (widget.buyer != null &&
          (b.id == widget.buyer!.id || b.srNo == widget.buyer!.srNo)) {
        continue; // Skip self when editing
      }
      if (newBuyer.matchesDuplicate(b)) {
        duplicate = b;
        break;
      }
    }

    if (duplicate != null) {
      _showDuplicateWarningDialog(context, duplicate, newBuyer);
      return;
    }

    widget.onSave(newBuyer);
    Navigator.pop(context);
  }

  void _showDuplicateWarningDialog(
    BuildContext parentContext,
    Buyer existing,
    Buyer newBuyer,
  ) {
    final String reason = newBuyer.getDuplicateReason(existing);

    showDialog(
      context: parentContext,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(
              Icons.warning_amber_rounded,
              color: Color(0xFFD97706),
              size: 28,
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Duplicate Lead Detected',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RichText(
              text: TextSpan(
                style: const TextStyle(
                  color: Color(0xFF334155),
                  fontSize: 14,
                  height: 1.5,
                ),
                children: [
                  const TextSpan(
                    text: 'This lead matches an existing record via ',
                  ),
                  TextSpan(
                    text: '$reason.\n\n',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFD97706),
                    ),
                  ),
                  const TextSpan(text: 'Existing Company: '),
                  TextSpan(
                    text: '"${existing.company}"\n',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const TextSpan(text: 'Position in CRM: '),
                  TextSpan(
                    text: 'Sr. No. #${existing.srNo} (${existing.id})',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF8B2C69),
                    ),
                  ),
                  if (existing.email.isNotEmpty)
                    TextSpan(text: '\nEmail: ${existing.email}'),
                  if (existing.phone.isNotEmpty)
                    TextSpan(text: '\nPhone: ${existing.phone}'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                children: const [
                  Icon(Icons.info_outline, color: Color(0xFFB45309), size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'To ensure data integrity, duplicate leads cannot be saved separately. Would you like to merge these contact details into the existing record?',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF92400E),
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text(
              'Cancel / Edit',
              style: TextStyle(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF009647),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              // Merge emails
              String combinedEmail = existing.email;
              for (final em in Buyer.extractEmails(newBuyer.email)) {
                if (!combinedEmail.toLowerCase().contains(em.toLowerCase())) {
                  combinedEmail = combinedEmail.isEmpty
                      ? em
                      : '$combinedEmail, $em';
                }
              }

              // Merge phones
              String combinedPhone = existing.phone;
              final newPhoneDigits = Buyer.cleanPhoneDigits(newBuyer.phone);
              if (newPhoneDigits.isNotEmpty &&
                  !Buyer.cleanPhoneDigits(
                    combinedPhone,
                  ).contains(newPhoneDigits)) {
                combinedPhone = combinedPhone.isEmpty
                    ? newBuyer.phone
                    : '$combinedPhone, ${newBuyer.phone}';
              }

              // Merge notes
              String combinedNotes = existing.notes;
              if (newBuyer.notes.isNotEmpty &&
                  !combinedNotes.contains(newBuyer.notes)) {
                combinedNotes = combinedNotes.isEmpty
                    ? newBuyer.notes
                    : '$combinedNotes | ${newBuyer.notes}';
              }

              final mergedBuyer = existing.copyWith(
                email: combinedEmail,
                website: existing.website.isEmpty
                    ? newBuyer.website
                    : existing.website,
                phone: combinedPhone,
                notes: combinedNotes,
              );

              Navigator.pop(dialogCtx);
              widget.onSave(mergedBuyer);
              Navigator.pop(parentContext);
            },
            child: const Text('Merge into Existing Lead'),
          ),
        ],
      ),
    );
  }

  Widget _buildLabeledField({
    required String label,
    String? subtext,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF334155),
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        if (subtext != null) ...[
          const SizedBox(height: 2),
          Text(
            subtext,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
          ),
        ],
        const SizedBox(height: 6),
        child,
      ],
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF009647), width: 1.5),
      ),
    );
  }

  Widget _buildFormPair(bool isMobile, Widget child1, Widget child2) {
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [child1, const SizedBox(height: 16), child2],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: child1),
        const SizedBox(width: 20),
        Expanded(child: child2),
      ],
    );
  }

  Widget _buildDecisionMakersSection(bool isMobile) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFF0A66C2).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  Icons.people_alt_rounded,
                  color: Color(0xFF0A66C2),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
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
                          'Key Decision-Makers & LinkedIn Profiles',
                          style: TextStyle(
                            color: Color(0xFF0F172A),
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        if (_contactEntries.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0A66C2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${_contactEntries.length}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Store multiple people (Procurement, Purchasing, Sourcing, R&D) under this single company.',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0A66C2),
                  side: const BorderSide(color: Color(0xFF0A66C2)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () => _addContactEntry(),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text(
                  '+ Add Person',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          if (_contactEntries.isEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: Colors.blueGrey.shade400,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'No specific contacts added yet. Click "+ Add Person" to add individual Procurement, Purchasing, or R&D leads with their direct LinkedIn URLs.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blueGrey.shade600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            ...List.generate(_contactEntries.length, (index) {
              final entry = _contactEntries[index];
              return Container(
                key: ValueKey(entry.id),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: isMobile
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 11,
                                backgroundColor: const Color(0xFFE2E8F0),
                                child: Text(
                                  '${index + 1}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF334155),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextFormField(
                                  controller: entry.nameCtrl,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF0F172A),
                                  ),
                                  decoration:
                                      _inputDecoration(
                                        'Contact Full Name',
                                      ).copyWith(
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 8,
                                            ),
                                      ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: Colors.redAccent,
                                  size: 20,
                                ),
                                onPressed: () => _removeContactEntry(index),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            key: ValueKey(
                              'role_mobile_${entry.id}_${entry.role}',
                            ),
                            initialValue:
                                BuyerContact.standardRoles.contains(entry.role)
                                ? entry.role
                                : BuyerContact.standardRoles.first,
                            dropdownColor: Colors.white,
                            style: const TextStyle(
                              color: Color(0xFF0F172A),
                              fontSize: 13,
                            ),
                            decoration: _inputDecoration('Role').copyWith(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                            ),
                            items: BuyerContact.standardRoles.map((r) {
                              return DropdownMenuItem(value: r, child: Text(r));
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => entry.role = val);
                            },
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: entry.linkedInCtrl,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF0F172A),
                            ),
                            decoration: _inputDecoration('LinkedIn Profile URL')
                                .copyWith(
                                  prefixIcon: const Icon(
                                    Icons.link_rounded,
                                    size: 16,
                                    color: Color(0xFF0A66C2),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: entry.emailCtrl,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF0F172A),
                            ),
                            decoration:
                                _inputDecoration(
                                  'Direct Email (optional)',
                                ).copyWith(
                                  prefixIcon: const Icon(
                                    Icons.alternate_email_rounded,
                                    size: 16,
                                    color: Color(0xFF64748B),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                ),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 11,
                                backgroundColor: const Color(0xFFE2E8F0),
                                child: Text(
                                  '${index + 1}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF334155),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 3,
                                child: TextFormField(
                                  controller: entry.nameCtrl,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF0F172A),
                                  ),
                                  decoration:
                                      _inputDecoration(
                                        'Contact Full Name (e.g. David Clark)',
                                      ).copyWith(
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 8,
                                            ),
                                      ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: DropdownButtonFormField<String>(
                                  key: ValueKey(
                                    'role_desktop_${entry.id}_${entry.role}',
                                  ),
                                  initialValue:
                                      BuyerContact.standardRoles.contains(
                                        entry.role,
                                      )
                                      ? entry.role
                                      : BuyerContact.standardRoles.first,
                                  dropdownColor: Colors.white,
                                  style: const TextStyle(
                                    color: Color(0xFF0F172A),
                                    fontSize: 12,
                                  ),
                                  decoration: _inputDecoration('').copyWith(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                  ),
                                  items: BuyerContact.standardRoles.map((r) {
                                    return DropdownMenuItem(
                                      value: r,
                                      child: Text(
                                        r,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => entry.role = val);
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: Colors.redAccent,
                                  size: 20,
                                ),
                                tooltip: 'Remove contact',
                                onPressed: () => _removeContactEntry(index),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const SizedBox(width: 30),
                              Expanded(
                                flex: 3,
                                child: TextFormField(
                                  controller: entry.linkedInCtrl,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF0F172A),
                                  ),
                                  decoration:
                                      _inputDecoration(
                                        'LinkedIn Profile URL (https://linkedin.com/in/...)',
                                      ).copyWith(
                                        prefixIcon: const Icon(
                                          Icons.link_rounded,
                                          size: 16,
                                          color: Color(0xFF0A66C2),
                                        ),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 8,
                                            ),
                                      ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: TextFormField(
                                  controller: entry.emailCtrl,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF0F172A),
                                  ),
                                  decoration:
                                      _inputDecoration(
                                        'Direct Email (optional)',
                                      ).copyWith(
                                        prefixIcon: const Icon(
                                          Icons.alternate_email_rounded,
                                          size: 16,
                                          color: Color(0xFF64748B),
                                        ),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 8,
                                            ),
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
