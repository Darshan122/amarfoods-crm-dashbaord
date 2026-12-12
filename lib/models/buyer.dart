import 'package:intl/intl.dart';
import '../utils/ist_schedule.dart';
import 'buyer_contact.dart';

class Buyer {
  final String id; // Permanent ID e.g. AF-00001
  final int srNo; // Col 1: Sr. No.
  final String company; // Col 2: Importer Company
  String get name => company;
  final String website; // Col 3: Importer Website
  final String email; // Col 4: Email
  final String phone; // Col 5: Phone
  final String connectionMethod; // Col 6: Connection Method
  final String connectionDate; // Col 7: Connection Date
  final String firstEmailDate; // Col 8: First Email Date
  final String nextDueDate; // Col 9: Follow Up Date
  final String clientReply; // Col 10: Client Reply
  final String lastEmailDate; // Col 11: Last Email Date
  final int followupCount; // Col 12: Follow-Up Count
  final String status; // Col 13: Current Status
  final String nextAction; // Col 14: Next Action
  final String notes; // Col 15: Notes
  final String marketType; // 'International' or 'Domestic'

  // Structured market, pipeline & follow-up fields (additive, backward-compatible)
  final String country; // International: target country
  final String state; // Domestic: Indian state
  final String city; // Domestic: city
  final String industrialCluster; // Domestic: industrial cluster/GIDC
  final String buyerCategory; // Segment-specific category
  final List<String> interestedProducts; // Product names from Product Master
  final String priority; // 'High' | 'Medium' | 'Low'
  final bool qualified; // Qualified lead flag
  final int callsMade; // Domestic/Intl call counter
  final String lastContactDate; // yyyy-MM-dd
  final String lostReason; // Optional reason when lost
  final String createdAt; // yyyy-MM-dd

  static const List<String> internationalCategories = [
    'Importer',
    'Distributor',
    'Food Manufacturer',
    'Ingredient Buyer',
    'Seasoning Manufacturer',
    'Merchant Exporter',
    'Sourcing Agent',
  ];

  static const List<String> domesticCategories = [
    'Masala Manufacturer',
    'Spice Manufacturer',
    'Namkeen Manufacturer',
    'Snack Manufacturer',
    'Food Processor',
    'Ingredient Distributor',
    'Wholesaler',
    'Merchant Exporter',
  ];

  static const List<String> priorityOptions = ['High', 'Medium', 'Low'];

  Buyer({
    required this.id,
    this.srNo = 1,
    required this.company,
    this.website = '',
    required this.email,
    this.phone = '',
    this.connectionMethod = 'Email',
    required this.connectionDate,
    required this.firstEmailDate,
    required this.nextDueDate,
    this.clientReply = 'Pending',
    required this.lastEmailDate,
    this.followupCount = 0,
    required this.status,
    this.nextAction = 'Follow-Up',
    required this.notes,
    this.marketType = 'International',
    this.country = '',
    this.state = '',
    this.city = '',
    this.industrialCluster = '',
    this.buyerCategory = '',
    this.interestedProducts = const [],
    this.priority = 'Medium',
    this.qualified = false,
    this.callsMade = 0,
    this.lastContactDate = '',
    this.lostReason = '',
    this.createdAt = '',
  });

  static String formatBuyerId(int number) {
    return 'AF-${number.toString().padLeft(5, '0')}';
  }

  factory Buyer.fromJson(
    Map<String, dynamic> json, [
    int index = 1,
    String? documentId,
  ]) {
    final rawId = json['ID']?.toString() ?? json['BuyerID']?.toString() ?? '';
    final formattedId = (documentId != null && documentId.trim().isNotEmpty)
        ? documentId.trim()
        : (rawId.startsWith('AF-') ? rawId : formatBuyerId(index));

    String rawWebsite = '';
    for (var k in [
      'Importer Website',
      'Website',
      'website',
      'importer_website',
      'importerWebsite',
      'Url',
      'url',
      'Link',
      'link',
    ]) {
      if (json[k] != null &&
          json[k].toString().trim().isNotEmpty &&
          json[k].toString().trim() != 'N/A') {
        rawWebsite = json[k].toString().trim();
        break;
      }
    }

    String connDate = '';
    for (var k in [
      'Connection Date',
      'ConnectionDate',
      'connection_date',
      'Connection_Date',
      'connectionDate',
      'CONN_DATE',
      'Date',
    ]) {
      if (json[k] != null && json[k].toString().trim().isNotEmpty) {
        connDate = json[k].toString().trim();
        break;
      }
    }

    String rawMarket = 'International';
    for (var k in [
      'Market Type',
      'MarketType',
      'market_type',
      'Market',
      'market',
      'Region',
      'region',
    ]) {
      if (json[k] != null && json[k].toString().trim().isNotEmpty) {
        final val = json[k].toString().trim();
        if (val.toLowerCase().contains('dom')) {
          rawMarket = 'Domestic';
        } else {
          rawMarket = 'International';
        }
        break;
      }
    }

    String rawPhone =
        json['Phone']?.toString() ?? json['phone']?.toString() ?? '';
    if (rawPhone.startsWith("'")) rawPhone = rawPhone.substring(1).trim();
    final lowerPhone = rawPhone.toLowerCase();
    if (lowerPhone == '#error!' ||
        lowerPhone.contains('#error') ||
        lowerPhone == '#ref!' ||
        lowerPhone == '#value!' ||
        lowerPhone == '#n/a' ||
        lowerPhone == 'n/a' ||
        lowerPhone == '-' ||
        lowerPhone == 'null') {
      rawPhone = '';
    }

    final rawProducts =
        json['interestedProducts'] ?? json['InterestedProducts'];
    final List<String> parsedProducts = rawProducts is List
        ? rawProducts
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList()
        : (rawProducts is String && rawProducts.trim().isNotEmpty
              ? rawProducts
                    .split(',')
                    .map((e) => e.trim())
                    .where((e) => e.isNotEmpty)
                    .toList()
              : <String>[]);

    final rawCalls = json['callsMade'] ?? json['CallsMade'];
    final parsedCalls = rawCalls is num
        ? rawCalls.toInt()
        : int.tryParse(rawCalls?.toString() ?? '0') ?? 0;

    return Buyer(
      id: formattedId,
      srNo: int.tryParse(json['SR_NO']?.toString() ?? '') ?? index,
      company:
          json['Company']?.toString() ??
          json['Importer Company']?.toString() ??
          'Importer #$index',
      website: rawWebsite,
      email: json['Email']?.toString() ?? '',
      phone: rawPhone,
      connectionMethod:
          json['ConnectionMethod']?.toString() ??
          json['Connection Method']?.toString() ??
          'Email',
      connectionDate: connDate,
      firstEmailDate:
          json['FirstEmailDate']?.toString() ??
          json['First Email Date']?.toString() ??
          '',
      nextDueDate:
          json['FollowUpDate']?.toString() ??
          json['Follow Up Date']?.toString() ??
          '',
      clientReply:
          json['ClientReply']?.toString() ??
          json['Client Reply']?.toString() ??
          'Pending',
      lastEmailDate:
          json['LastEmailDate']?.toString() ??
          json['Last Email Date']?.toString() ??
          '',
      followupCount:
          int.tryParse(
            json['FollowupCount']?.toString() ??
                json['Follow-Up Count']?.toString() ??
                '0',
          ) ??
          0,
      status:
          json['CurrentStatus']?.toString() ??
          json['Current Status']?.toString() ??
          json['Status']?.toString() ??
          'New',
      nextAction:
          json['NextAction']?.toString() ??
          json['Next Action']?.toString() ??
          'Follow-Up',
      notes: json['Notes']?.toString() ?? '',
      marketType: rawMarket,
      country: json['country']?.toString() ?? json['Country']?.toString() ?? '',
      state: json['state']?.toString() ?? json['State']?.toString() ?? '',
      city: json['city']?.toString() ?? json['City']?.toString() ?? '',
      industrialCluster:
          json['industrialCluster']?.toString() ??
          json['IndustrialCluster']?.toString() ??
          '',
      buyerCategory:
          json['buyerCategory']?.toString() ??
          json['BuyerCategory']?.toString() ??
          '',
      interestedProducts: parsedProducts,
      priority: json['priority']?.toString().isNotEmpty == true
          ? json['priority'].toString()
          : 'Medium',
      qualified: json['qualified'] == true,
      callsMade: parsedCalls,
      lastContactDate: json['lastContactDate']?.toString() ?? '',
      lostReason: json['lostReason']?.toString() ?? '',
      createdAt: json['createdAt']?.toString() ?? connDate,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ID': id,
      'SR_NO': srNo.toString(),
      'Importer Company': company,
      'Importer Website': website,
      'Email': email,
      'Phone': phone,
      'Connection Method': connectionMethod,
      'Connection Date': connectionDate,
      'First Email Date': firstEmailDate,
      'Follow Up Date': nextDueDate,
      'Client Reply': clientReply,
      'Last Email Date': lastEmailDate,
      'Follow-Up Count': followupCount.toString(),
      'Current Status': status,
      'Next Action': nextAction,
      'Notes': notes,
      'Market Type': marketType,
      if (country.isNotEmpty) 'country': country,
      if (state.isNotEmpty) 'state': state,
      if (city.isNotEmpty) 'city': city,
      if (industrialCluster.isNotEmpty) 'industrialCluster': industrialCluster,
      if (buyerCategory.isNotEmpty) 'buyerCategory': buyerCategory,
      if (interestedProducts.isNotEmpty)
        'interestedProducts': interestedProducts,
      'priority': priority,
      'qualified': qualified,
      'callsMade': callsMade,
      if (lastContactDate.isNotEmpty) 'lastContactDate': lastContactDate,
      if (lostReason.isNotEmpty) 'lostReason': lostReason,
      if (createdAt.isNotEmpty) 'createdAt': createdAt,
    };
  }

  Buyer copyWith({
    String? id,
    int? srNo,
    String? company,
    String? website,
    String? email,
    String? phone,
    String? connectionMethod,
    String? connectionDate,
    String? firstEmailDate,
    String? nextDueDate,
    String? clientReply,
    String? lastEmailDate,
    int? followupCount,
    String? status,
    String? nextAction,
    String? notes,
    String? marketType,
    String? country,
    String? state,
    String? city,
    String? industrialCluster,
    String? buyerCategory,
    List<String>? interestedProducts,
    String? priority,
    bool? qualified,
    int? callsMade,
    String? lastContactDate,
    String? lostReason,
    String? createdAt,
  }) {
    return Buyer(
      id: id ?? this.id,
      srNo: srNo ?? this.srNo,
      company: company ?? this.company,
      website: website ?? this.website,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      connectionMethod: connectionMethod ?? this.connectionMethod,
      connectionDate: connectionDate ?? this.connectionDate,
      firstEmailDate: firstEmailDate ?? this.firstEmailDate,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      clientReply: clientReply ?? this.clientReply,
      lastEmailDate: lastEmailDate ?? this.lastEmailDate,
      followupCount: followupCount ?? this.followupCount,
      status: status ?? this.status,
      nextAction: nextAction ?? this.nextAction,
      notes: notes ?? this.notes,
      marketType: marketType ?? this.marketType,
      country: country ?? this.country,
      state: state ?? this.state,
      city: city ?? this.city,
      industrialCluster: industrialCluster ?? this.industrialCluster,
      buyerCategory: buyerCategory ?? this.buyerCategory,
      interestedProducts: interestedProducts ?? this.interestedProducts,
      priority: priority ?? this.priority,
      qualified: qualified ?? this.qualified,
      callsMade: callsMade ?? this.callsMade,
      lastContactDate: lastContactDate ?? this.lastContactDate,
      lostReason: lostReason ?? this.lostReason,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static DateTime? parseDate(String? raw) {
    if (raw == null) return null;
    final str = raw.trim();
    if (str.isEmpty || str == 'N/A' || str == '-') return null;

    // Try standard ISO 8601 (yyyy-MM-dd)
    final iso = DateTime.tryParse(str);
    if (iso != null) {
      return DateTime(iso.year, iso.month, iso.day);
    }

    // Try parsing dd-MM-yyyy or dd/MM/yyyy or yyyy/MM/dd
    final parts = str.split(RegExp(r'[-/.]'));
    if (parts.length == 3) {
      final p1 = int.tryParse(parts[0]);
      final p2 = int.tryParse(parts[1]);
      final p3 = int.tryParse(parts[2]);

      if (p1 != null && p2 != null && p3 != null) {
        if (p3 > 1000) {
          return DateTime(p3, p2, p1);
        } else if (p1 > 1000) {
          return DateTime(p1, p2, p3);
        }
      }
    }

    for (var fmt in ['dd-MM-yyyy', 'dd/MM/yyyy', 'dd-MMM-yyyy', 'yyyy-MM-dd']) {
      try {
        final d = DateFormat(fmt).parseStrict(str);
        return DateTime(d.year, d.month, d.day);
      } catch (_) {}
    }

    return null;
  }

  bool get isDomestic => marketType.toLowerCase().contains('dom');
  bool get isInternational => !isDomestic;

  String get effectiveLocation {
    if (isInternational) return country.trim();
    return [
      city.trim(),
      state.trim(),
      industrialCluster.trim(),
    ].where((e) => e.isNotEmpty).join(', ');
  }

  String get effectiveLastContactDate {
    if (lastContactDate.trim().isNotEmpty) return lastContactDate.trim();
    if (lastEmailDate.trim().isNotEmpty) return lastEmailDate.trim();
    if (firstEmailDate.trim().isNotEmpty) return firstEmailDate.trim();
    return connectionDate.trim();
  }

  String get primaryProduct => interestedProducts.isNotEmpty
      ? interestedProducts.first
      : 'Dehydrated Onion / Spices';

  String get primaryContactName {
    final c = contacts;
    if (c.isNotEmpty && c.first.name.trim().isNotEmpty) {
      return c.first.name.trim();
    }
    return email.isNotEmpty ? email.split(',').first.trim() : 'Primary Contact';
  }

  bool get isLostLead {
    final s = status.toLowerCase();
    final r = clientReply.toLowerCase();
    return s == 'lost' ||
        s == 'no interest' ||
        s == 'not interested' ||
        r == 'no interest' ||
        r == 'no';
  }

  bool get isWonOrConverted {
    final s = status.trim().toLowerCase();
    final r = clientReply.trim().toLowerCase();
    return s == 'converted' || s == 'won' || r == 'yes' || r == 'converted';
  }

  bool get isHoldOrClosed {
    final s = status.trim().toLowerCase();
    final r = clientReply.trim().toLowerCase();
    return s == 'hold' ||
        s == 'on hold' ||
        r == 'hold' ||
        r == 'on hold' ||
        s == 'closed' ||
        s == 'completed';
  }

  bool get isInactiveForFollowup =>
      isWonOrConverted || isLostLead || isHoldOrClosed;

  bool get isFollowupCandidate =>
      followupCount > 0 ||
      firstEmailDate.trim().isNotEmpty ||
      lastContactDate.trim().isNotEmpty ||
      status.toLowerCase().contains('follow-up') ||
      status == 'First Email Sent';

  bool get isQualifiedLead => qualified || status.toLowerCase() == 'qualified';

  bool get isContacted {
    final s = status.toLowerCase();
    return followupCount > 0 ||
        callsMade > 0 ||
        firstEmailDate.trim().isNotEmpty ||
        lastEmailDate.trim().isNotEmpty ||
        lastContactDate.trim().isNotEmpty ||
        (s != 'new' && s != 'first email pending');
  }

  bool get hasReply {
    final s = status.toLowerCase();
    final r = clientReply.toLowerCase();
    return r == 'yes' ||
        s == 'replied' ||
        s == 'interested' ||
        s == 'converted';
  }

  bool isDueToday([DateTime? referenceUtc]) {
    if (!isFollowupCandidate || isInactiveForFollowup || hasReply) {
      return false;
    }
    if (nextDueDate.trim().isEmpty) return false;

    final dueDate = parseDate(nextDueDate);
    if (dueDate == null) return false;

    final today = IstSchedule.todayIst(referenceUtc);
    return !dueDate.isAfter(today);
  }

  bool isStrictlyDueToday([DateTime? referenceUtc]) {
    if (!isFollowupCandidate || isInactiveForFollowup || hasReply) {
      return false;
    }
    if (nextDueDate.trim().isEmpty) return false;

    final dueDate = parseDate(nextDueDate);
    if (dueDate == null) return false;

    final today = IstSchedule.todayIst(referenceUtc);
    return dueDate.year == today.year &&
        dueDate.month == today.month &&
        dueDate.day == today.day;
  }

  bool isOverdue([DateTime? referenceUtc]) {
    if (!isFollowupCandidate || isInactiveForFollowup || hasReply) {
      return false;
    }
    if (nextDueDate.trim().isEmpty) return false;

    final dueDate = parseDate(nextDueDate);
    if (dueDate == null) return false;

    final today = IstSchedule.todayIst(referenceUtc);
    return dueDate.isBefore(today);
  }

  bool isUpcoming([DateTime? referenceUtc]) {
    if (!isFollowupCandidate || isInactiveForFollowup) return false;
    if (nextDueDate.trim().isEmpty) return false;

    final dueDate = parseDate(nextDueDate);
    if (dueDate == null) return false;

    final today = IstSchedule.todayIst(referenceUtc);
    return dueDate.isAfter(today);
  }

  bool isCompletedFollowup([DateTime? referenceUtc]) {
    if (status.trim().toLowerCase() == 'completed') return true;
    final todayKey = IstSchedule.todayKey(referenceUtc);
    return (lastEmailDate.trim() == todayKey ||
            lastContactDate.trim() == todayKey) &&
        isUpcoming(referenceUtc);
  }

  int get nextFollowupStep {
    if (firstEmailDate.trim().isEmpty) return 0;

    int manualStep = followupCount > 0 ? followupCount + 1 : 0;

    // Calculate dynamic step based on scheduled date timeline from Connection Date
    int dateStep = 1;
    final targetDate = parseDate(nextDueDate);
    final conn = parseDate(connectionDate);
    final firstMail = parseDate(firstEmailDate);

    if (targetDate != null && conn != null) {
      final diffDays = targetDate.difference(conn).inDays;
      if (diffDays > 10) {
        dateStep = (diffDays / 7).round();
      } else {
        dateStep = 1;
      }
    } else if (targetDate != null && firstMail != null) {
      final diffDays = targetDate.difference(firstMail).inDays;
      if (diffDays > 10) {
        dateStep = ((diffDays + 7) / 7).round();
      } else {
        dateStep = 1;
      }
    }

    if (manualStep > dateStep) return manualStep;
    return dateStep >= 1 ? dateStep : 1;
  }

  String suggestNextEmailType() {
    if (firstEmailDate.trim().isEmpty) return 'First Email';
    return 'Follow-Up $nextFollowupStep';
  }

  String get actionButtonLabel {
    if (clientReply.toLowerCase() == 'yes' ||
        status.toLowerCase() == 'converted') {
      return 'Converted';
    }
    if (firstEmailDate.trim().isEmpty) {
      return 'Send First Email';
    }
    return 'Send Follow-Up $nextFollowupStep';
  }

  static String calculateNextDueDate([
    DateTime? fromDate,
    int intervalDays = 4,
  ]) {
    final safeDays = intervalDays > 0 ? intervalDays : 4;
    DateTime base = fromDate ?? DateTime.now();
    DateTime next = base.add(Duration(days: safeDays));
    if (next.weekday == DateTime.sunday) {
      next = next.add(const Duration(days: 1)); // Sunday -> Monday
    }
    return DateFormat('yyyy-MM-dd').format(next);
  }

  static const String contactsStartMarker = '<<<CONTACTS_START>>>';
  static const String contactsEndMarker = '<<<CONTACTS_END>>>';

  /// Parses multiple decision-makers from notes with auto-repair support
  List<BuyerContact> get contacts {
    final list = <BuyerContact>[];

    // 1. Primary format: <<<CONTACTS_START>>> ... <<<CONTACTS_END>>>
    final blockMatch = RegExp(
      r'<<<CONTACTS_START>>>(.*?)<<<CONTACTS_END>>>',
      dotAll: true,
    ).firstMatch(notes);
    if (blockMatch != null) {
      final content = blockMatch.group(1)?.trim() ?? '';
      final lines = content.split('\n');
      for (var line in lines) {
        final trimmed = line.trim();
        if (trimmed.isNotEmpty) {
          final c = BuyerContact.fromStorageLine(trimmed);
          if (c.name.isNotEmpty || c.linkedInUrl.isNotEmpty) {
            list.add(c);
          }
        }
      }
      if (list.isNotEmpty) return list;
    }

    // 2. Backward compatibility & Auto-Repair for legacy [CONTACTS: ...] format
    if (notes.contains('[CONTACTS:')) {
      final startIdx = notes.indexOf('[CONTACTS:');
      String contactSection = notes.substring(startIdx + '[CONTACTS:'.length);
      int endIdx = contactSection.lastIndexOf(']');
      if (endIdx != -1) {
        contactSection = contactSection.substring(0, endIdx);
      }
      final rawEntries = contactSection.split(RegExp(r'[;\n]'));
      for (var entry in rawEntries) {
        final trimmed = entry.trim();
        if (trimmed.isNotEmpty) {
          final c = BuyerContact.parseCompact(trimmed);
          if (c.name.isNotEmpty || c.linkedInUrl.isNotEmpty) {
            list.add(c);
          }
        }
      }
    }

    // 3. Auto-Repair: Extract any loose contacts or severed lines containing linkedin.com
    if (list.length <= 1 && notes.contains('linkedin.com')) {
      final parts = notes.split(RegExp(r'[;\n]'));
      for (var p in parts) {
        final trimmed = p.trim();
        if (trimmed.contains('linkedin.com') &&
            !trimmed.startsWith('<<<') &&
            !trimmed.contains('[CONTACTS:')) {
          final c = BuyerContact.parseCompact(trimmed);
          if (c.name.isNotEmpty || c.linkedInUrl.isNotEmpty) {
            // Avoid duplicate if already in list
            final alreadyExists = list.any(
              (existing) =>
                  (c.linkedInUrl.isNotEmpty &&
                      existing.linkedInUrl.isNotEmpty &&
                      existing.linkedInUrl == c.linkedInUrl) ||
                  (c.name.isNotEmpty &&
                      existing.name.isNotEmpty &&
                      existing.name.toLowerCase() == c.name.toLowerCase()),
            );
            if (!alreadyExists) {
              list.add(c);
            }
          }
        }
      }
    }

    return list;
  }

  /// Embeds multiple contacts cleanly into notes string (100% backward compatible with Sheet1 Column O)
  static String embedContactsInNotes(
    String baseNotes,
    List<BuyerContact> contactsList,
  ) {
    String cleanNotes = _stripAllContactsFromNotes(baseNotes);
    if (contactsList.isEmpty) return cleanNotes;

    final buffer = StringBuffer();
    if (cleanNotes.isNotEmpty) {
      buffer.writeln(cleanNotes);
    }
    buffer.writeln(contactsStartMarker);
    for (var c in contactsList) {
      buffer.writeln(c.toStorageLine());
    }
    buffer.write(contactsEndMarker);
    return buffer.toString().trim();
  }

  /// Strips all contact blocks and legacy tags from notes
  static String _stripAllContactsFromNotes(String text) {
    var result = text;
    // Strip <<<CONTACTS_START>>> ... <<<CONTACTS_END>>>
    result = result.replaceAll(
      RegExp(r'<<<CONTACTS_START>>>[\s\S]*?<<<CONTACTS_END>>>'),
      '',
    );

    // Strip legacy [CONTACTS: ... ]
    if (result.contains('[CONTACTS:')) {
      final startIdx = result.indexOf('[CONTACTS:');
      final endIdx = result.lastIndexOf(']');
      if (endIdx > startIdx) {
        result = result.substring(0, startIdx) + result.substring(endIdx + 1);
      } else {
        result = result.replaceAll(RegExp(r'\[CONTACTS:[\s\S]*'), '');
      }
    }

    // Clean any severed leaked contact lines (e.g. "(https://...); Name (https://...)]")
    result = result.replaceAll(RegExp(r'\(https?://[^\s\)]+\)[\s\S]*?\]'), '');
    return result.trim();
  }

  /// Strips contacts block from notes for clean UI display
  String get notesWithoutContacts {
    return _stripAllContactsFromNotes(notes);
  }

  // ---------------------------------------------------------------------------
  // DUPLICATE DETECTION & NORMALIZATION HELPERS
  // ---------------------------------------------------------------------------

  /// Normalizes company name by stripping legal suffixes, punctuation, and extra whitespace.
  static String normalizeCompany(String name) {
    String s = name.trim().toLowerCase();
    if (s.isEmpty || s == 'n/a' || s == '-' || s.startsWith('importer #')) {
      return '';
    }
    // Remove punctuation
    s = s.replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');
    // Remove legal corporate suffixes (inc, ltd, llc, pvt, corp, co, etc.)
    s = s.replaceAll(
      RegExp(
        r'\b(sole member co ltd|company limited|company ltd|pvt ltd|private limited|corp|corporation|inc|incorporated|ltd|limited|llc|pvt|co)\b',
      ),
      ' ',
    );
    // Collapse whitespace
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return s;
  }

  /// Extracts root host/domain from a website URL.
  /// Excludes shared social/directory/webmail domains so profiles on
  /// LinkedIn, Alibaba, IndiaMART, Gmail, etc. don't trigger false duplicates.
  static String normalizeDomain(String url) {
    String s = url.trim().toLowerCase();
    if (s.isEmpty || s == 'n/a' || s == '-' || s.contains('@')) return '';
    s = s
        .replaceAll('https://', '')
        .replaceAll('http://', '')
        .replaceAll('www.', '');
    // Strip trailing paths, queries, fragments
    s = s.split('/')[0].split('?')[0].split('#')[0].trim();
    if (s.length < 4 || !s.contains('.')) return '';
    const sharedDomains = {
      'linkedin.com',
      'in.linkedin.com',
      'facebook.com',
      'fb.com',
      'm.facebook.com',
      'instagram.com',
      'twitter.com',
      'x.com',
      'youtube.com',
      'alibaba.com',
      'indiamart.com',
      'tradeindia.com',
      'exportersindia.com',
      'justdial.com',
      'gmail.com',
      'yahoo.com',
      'outlook.com',
      'hotmail.com',
      'live.com',
    };
    if (sharedDomains.contains(s)) return '';
    return s;
  }

  /// Extracts a list of clean email addresses from a comma/semicolon/slash string.
  static List<String> extractEmails(String emailField) {
    if (emailField.trim().isEmpty) return [];
    final split = emailField.split(RegExp(r'[,;/\s]+'));
    final List<String> results = [];
    for (var raw in split) {
      final clean = raw
          .replaceAll('"', '')
          .replaceAll("'", '')
          .trim()
          .toLowerCase();
      if (clean.contains('@') &&
          !clean.startsWith('n/a') &&
          !clean.startsWith('-') &&
          !results.contains(clean)) {
        results.add(clean);
      }
    }
    return results;
  }

  /// Strips all non-digit characters from phone number.
  static String cleanPhoneDigits(String phoneField) {
    String s = phoneField.replaceAll(RegExp(r'\D'), '');
    // Remove leading zeros if any
    return s.replaceFirst(RegExp(r'^0+'), '');
  }

  /// Checks if this buyer represents the same business entity as [other]
  /// based on normalized company name, shared email, matching website domain, or phone.
  bool matchesDuplicate(Buyer other) {
    if (identical(this, other)) return false;

    // 1. Normalized company name match (min 3 chars)
    final normA = normalizeCompany(company);
    final normB = normalizeCompany(other.company);
    if (normA.isNotEmpty &&
        normB.isNotEmpty &&
        normA.length >= 3 &&
        normB.length >= 3) {
      if (normA == normB) return true;
    }

    // 2. Email match (any shared email address)
    final emailsA = extractEmails(email);
    final emailsB = extractEmails(other.email);
    for (final emA in emailsA) {
      if (emailsB.contains(emA)) return true;
    }

    // 3. Website domain match (min 4 chars)
    final domA = normalizeDomain(website);
    final domB = normalizeDomain(other.website);
    if (domA.isNotEmpty &&
        domB.isNotEmpty &&
        domA.length >= 4 &&
        domB.length >= 4) {
      if (domA == domB) return true;
    }

    // 4. Phone digits match (min 8 digits)
    final phA = cleanPhoneDigits(phone);
    final phB = cleanPhoneDigits(other.phone);
    if (phA.isNotEmpty &&
        phB.isNotEmpty &&
        phA.length >= 8 &&
        phB.length >= 8) {
      if (phA == phB || phA.endsWith(phB) || phB.endsWith(phA)) return true;
    }

    return false;
  }

  /// Returns a human-friendly string describing why [other] is considered a duplicate.
  String getDuplicateReason(Buyer other) {
    final normA = normalizeCompany(company);
    final normB = normalizeCompany(other.company);
    if (normA.isNotEmpty && normB.isNotEmpty && normA == normB) {
      return 'Matching Company Name ("$company")';
    }

    final emailsA = extractEmails(email);
    final emailsB = extractEmails(other.email);
    for (final emA in emailsA) {
      if (emailsB.contains(emA)) {
        return 'Matching Email Address ($emA)';
      }
    }

    final domA = normalizeDomain(website);
    final domB = normalizeDomain(other.website);
    if (domA.isNotEmpty && domB.isNotEmpty && domA == domB) {
      return 'Matching Website Domain ($domA)';
    }

    final phA = cleanPhoneDigits(phone);
    final phB = cleanPhoneDigits(other.phone);
    if (phA.isNotEmpty &&
        phB.isNotEmpty &&
        (phA == phB || phA.endsWith(phB) || phB.endsWith(phA))) {
      return 'Matching Phone Number (${other.phone})';
    }

    return 'Duplicate lead data';
  }
}
