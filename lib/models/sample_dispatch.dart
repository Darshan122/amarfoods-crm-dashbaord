import '../utils/ist_schedule.dart';
import 'product_catalog.dart';

/// Represents one product line inside a [SampleDispatch] parcel,
/// carrying its own weight, quoted supplier/broker rate, and manual supplier source.
class SampleProductItem {
  final String productName;
  final String productSource; // 'Own-Manufactured' | 'Sourced / Trader'
  final String sampleWeight; // e.g. '250g', '500g', '1 kg'
  final String rate; // Rate per kg / MT for this specific product
  final String
  sourceType; // 'Own Factory' | 'Process House' | 'Broker' | 'Supplier'
  final String supplierName; // Manual supplier / broker / process house name
  final String supplierPhone;
  final String lotOrSpec;

  const SampleProductItem({
    required this.productName,
    this.productSource = 'Own-Manufactured',
    this.sampleWeight = '250g',
    this.rate = '',
    this.sourceType = 'Supplier',
    this.supplierName = '',
    this.supplierPhone = '',
    this.lotOrSpec = '',
  });

  SampleProductItem copyWith({
    String? productName,
    String? productSource,
    String? sampleWeight,
    String? rate,
    String? sourceType,
    String? supplierName,
    String? supplierPhone,
    String? lotOrSpec,
  }) {
    return SampleProductItem(
      productName: productName ?? this.productName,
      productSource: productSource ?? this.productSource,
      sampleWeight: sampleWeight ?? this.sampleWeight,
      rate: rate ?? this.rate,
      sourceType: sourceType ?? this.sourceType,
      supplierName: supplierName ?? this.supplierName,
      supplierPhone: supplierPhone ?? this.supplierPhone,
      lotOrSpec: lotOrSpec ?? this.lotOrSpec,
    );
  }

  factory SampleProductItem.fromJson(Map<String, dynamic> json) {
    final pName = json['productName']?.toString() ?? '';
    final rawSrc = json['productSource']?.toString() ?? '';
    final resolvedSrc = rawSrc.isNotEmpty
        ? rawSrc
        : (AmarFoodsCatalog.classifyProductName(pName) ==
                  ProductSourceType.sourcedTrader
              ? 'Sourced / Trader'
              : 'Own-Manufactured');
    return SampleProductItem(
      productName: pName,
      productSource: resolvedSrc,
      sampleWeight: json['sampleWeight']?.toString() ?? '250g',
      rate: json['rate']?.toString() ?? '',
      sourceType: json['sourceType']?.toString() ?? 'Supplier',
      supplierName: json['supplierName']?.toString() ?? '',
      supplierPhone: json['supplierPhone']?.toString() ?? '',
      lotOrSpec: json['lotOrSpec']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'productName': productName,
    'productSource': productSource,
    'sampleWeight': sampleWeight,
    'rate': rate,
    'sourceType': sourceType,
    'supplierName': supplierName,
    'supplierPhone': supplierPhone,
    'lotOrSpec': lotOrSpec,
  };
}

/// Tracks a product sample end-to-end (single or multi-product parcel):
/// Who each product was taken from (manual Supplier / Broker / Process House / Own Factory)
/// with per-product rate, who it was sent to (Buyer), courier transit SLA
/// (1 day Gujarat, 4 days Rest of India, 8 days International), and follow-up.
class SampleDispatch {
  final String id;
  final String sampleCode; // Sticker code e.g. SMP-0001
  final String buyerId;
  final String companyName;
  final String contactPerson;
  final String buyerPhone;
  final String buyerEmail;
  final String marketType; // 'International' | 'Domestic'
  final String destinationLocation; // Country for Intl; State/City for Domestic

  // Legacy/primary product summary fields (auto-synced with first/summary of items)
  final String productName;
  final String productSource; // 'Own-Manufactured' | 'Sourced / Trader'
  final String sampleWeight; // e.g. '250g', '500g', '1 kg'
  final String rfqId;

  // Multi-product line items (each with own product, weight, rate & supplier)
  final List<SampleProductItem> items;

  // Legacy/primary source summary fields
  final String
  sourceType; // 'Own Factory' | 'Process House' | 'Broker' | 'Supplier'
  final String sourcePartyName;
  final String sourcePartyPhone;
  final String sourceLotOrSpec;
  final String sourceRate;
  final String takenDate; // yyyy-MM-dd

  // Dispatch & Courier transit
  final String dispatchDate; // yyyy-MM-dd
  final String expectedDeliveryDate; // yyyy-MM-dd
  final String deliveryDate; // yyyy-MM-dd
  final String courierName;
  final String trackingNumber;

  // Lifecycle & Follow-up
  final String stage;
  // 'Taken (Not Sent)' | 'Dispatched' | 'Delivered' | 'Approved' | 'Re-Sample' | 'Rejected' | 'Closed'
  final int trialFollowupDays;
  final String nextFollowupDate; // yyyy-MM-dd
  final String lastFollowupDate; // yyyy-MM-dd
  final String feedbackNotes;
  final String createdAt; // yyyy-MM-dd

  // 5-Point Sample Qualification Gatekeeper (prevents unqualified free samples)
  final bool qualSpecConfirmed;
  final bool qualPriceAccepted;
  final bool qualVolumeShared;
  final bool qualCourierCovered;
  final bool qualFeedbackDateSet;

  const SampleDispatch({
    required this.id,
    required this.sampleCode,
    this.buyerId = '',
    required this.companyName,
    this.contactPerson = '',
    this.buyerPhone = '',
    this.buyerEmail = '',
    this.marketType = 'Domestic',
    this.destinationLocation = '',
    this.productName = '',
    this.productSource = 'Own-Manufactured',
    this.sampleWeight = '250g',
    this.rfqId = '',
    this.items = const [],
    this.sourceType = 'Supplier',
    this.sourcePartyName = '',
    this.sourcePartyPhone = '',
    this.sourceLotOrSpec = '',
    this.sourceRate = '',
    this.takenDate = '',
    this.dispatchDate = '',
    this.expectedDeliveryDate = '',
    this.deliveryDate = '',
    this.courierName = '',
    this.trackingNumber = '',
    this.stage = 'Taken (Not Sent)',
    this.trialFollowupDays = 2,
    this.nextFollowupDate = '',
    this.lastFollowupDate = '',
    this.feedbackNotes = '',
    this.createdAt = '',
    this.qualSpecConfirmed = false,
    this.qualPriceAccepted = false,
    this.qualVolumeShared = false,
    this.qualCourierCovered = false,
    this.qualFeedbackDateSet = false,
  });

  int get qualificationScore => [
    qualSpecConfirmed,
    qualPriceAccepted,
    qualVolumeShared,
    qualCourierCovered,
    qualFeedbackDateSet,
  ].where((e) => e).length;

  bool get isSampleQualified => qualificationScore >= 4;

  /// Always returns at least one normalized [SampleProductItem], even for legacy single-product records.
  List<SampleProductItem> get effectiveItems {
    if (items.isNotEmpty) return items;
    if (productName.trim().isEmpty && sourcePartyName.trim().isEmpty) {
      return const [];
    }
    return [
      SampleProductItem(
        productName: productName,
        productSource: productSource,
        sampleWeight: sampleWeight,
        rate: sourceRate,
        sourceType: sourceType,
        supplierName: sourcePartyName,
        supplierPhone: sourcePartyPhone,
        lotOrSpec: sourceLotOrSpec,
      ),
    ];
  }

  String get productsHeadline {
    final list = effectiveItems;
    if (list.isEmpty) return productName;
    if (list.length == 1) {
      final it = list.first;
      return '${it.productName} (${it.sampleWeight})';
    }
    return '${list.first.productName} + ${list.length - 1} more (${list.length} products)';
  }

  bool get isDomestic => marketType.toLowerCase() == 'domestic';
  bool get isInternational => !isDomestic;

  bool get isGujarat =>
      isDomestic && destinationLocation.toLowerCase().contains('gujarat');

  bool get isTerminal =>
      stage == 'Approved' || stage == 'Rejected' || stage == 'Closed';

  int get estimatedTransitDays => calculateTransitDays(
    marketType: marketType,
    location: destinationLocation,
  );

  String get transitRuleLabel => describeTransitRule(
    marketType: marketType,
    location: destinationLocation,
  );

  /// Amar Foods real courier transit rules:
  /// - Within Gujarat: 1 day (next day)
  /// - Rest of India (Domestic): 4 days
  /// - International: 8 days
  static int calculateTransitDays({
    required String marketType,
    String location = '',
  }) {
    final isDom = marketType.toLowerCase().contains('dom');
    if (!isDom) return 8;
    if (location.toLowerCase().contains('gujarat')) return 1;
    return 4;
  }

  static int defaultTrialDays({required String marketType}) {
    return 2;
  }

  String get followupActionHint {
    switch (stage) {
      case 'Taken (Not Sent)':
        return 'Reminder: Dispatch sample to buyer';
      case 'Dispatched':
      case 'Re-Sample':
        return 'Reminder: Ask client if sample delivered';
      case 'Delivered':
        return 'Reminder: Take trial follow-up / enter next days';
      default:
        return '';
    }
  }

  static String describeTransitRule({
    required String marketType,
    String location = '',
  }) {
    final isDom = marketType.toLowerCase().contains('dom');
    if (!isDom) return 'International Courier • 8 Days Transit';
    if (location.toLowerCase().contains('gujarat')) {
      return 'Gujarat Courier • Next Day (1 Day Transit)';
    }
    return 'India Domestic Courier • 4 Days Transit';
  }

  static String addDaysKey(String baseDateKey, int days) {
    final parsed = _parseYmd(baseDateKey);
    final base = parsed ?? IstSchedule.todayIst();
    final target = DateTime(
      base.year,
      base.month,
      base.day,
    ).add(Duration(days: days));
    return _formatYmd(target);
  }

  static String calculateExpectedDeliveryDate({
    required String dispatchDate,
    required String marketType,
    String location = '',
  }) {
    if (dispatchDate.trim().isEmpty) return '';
    final days = calculateTransitDays(
      marketType: marketType,
      location: location,
    );
    return addDaysKey(dispatchDate, days);
  }

  static String calculateNextFollowupDate({
    required String stage,
    required String takenDate,
    required String dispatchDate,
    required String deliveryDate,
    required String marketType,
    String location = '',
    int? trialDays,
  }) {
    final today = IstSchedule.todayKey();
    switch (stage) {
      case 'Taken (Not Sent)':
        final base = takenDate.trim().isNotEmpty ? takenDate : today;
        return addDaysKey(base, 1);
      case 'Dispatched':
      case 'Re-Sample':
        final baseDispatch = dispatchDate.trim().isNotEmpty
            ? dispatchDate
            : today;
        return calculateExpectedDeliveryDate(
          dispatchDate: baseDispatch,
          marketType: marketType,
          location: location,
        );
      case 'Delivered':
        final baseDelivery = deliveryDate.trim().isNotEmpty
            ? deliveryDate
            : (dispatchDate.trim().isNotEmpty
                  ? calculateExpectedDeliveryDate(
                      dispatchDate: dispatchDate,
                      marketType: marketType,
                      location: location,
                    )
                  : today);
        final waitDays = trialDays ?? defaultTrialDays(marketType: marketType);
        return addDaysKey(baseDelivery, waitDays);
      case 'Approved':
      case 'Rejected':
      case 'Closed':
      default:
        return '';
    }
  }

  static DateTime? _parseYmd(String raw) {
    final clean = raw.trim();
    if (clean.isEmpty) return null;

    // 1. yyyy-MM-dd or yyyy/MM/dd
    final iso = RegExp(r'^(\d{4})[-/](\d{1,2})[-/](\d{1,2})').firstMatch(clean);
    if (iso != null) {
      return DateTime(
        int.parse(iso.group(1)!),
        int.parse(iso.group(2)!),
        int.parse(iso.group(3)!),
      );
    }

    // 2. dd-MM-yyyy or dd/MM/yyyy (Indian manual date entry)
    final dmy = RegExp(
      r'^(\d{1,2})[-/](\d{1,2})[-/](\d{4})$',
    ).firstMatch(clean);
    if (dmy != null) {
      final d = int.parse(dmy.group(1)!);
      final m = int.parse(dmy.group(2)!);
      final y = int.parse(dmy.group(3)!);
      if (m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        return DateTime(y, m, d);
      }
    }

    return DateTime.tryParse(clean);
  }

  static String _formatYmd(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  bool isOverdue([DateTime? referenceUtc]) {
    if (isTerminal || nextFollowupDate.trim().isEmpty) return false;
    final due = _parseYmd(nextFollowupDate);
    if (due == null) return false;
    final today = IstSchedule.todayIst(referenceUtc);
    return due.isBefore(today);
  }

  bool isDueToday([DateTime? referenceUtc]) {
    if (isTerminal || nextFollowupDate.trim().isEmpty) return false;
    final due = _parseYmd(nextFollowupDate);
    if (due == null) return false;
    final today = IstSchedule.todayIst(referenceUtc);
    return due.year == today.year &&
        due.month == today.month &&
        due.day == today.day;
  }

  bool get needsFollowupNow => isOverdue() || isDueToday();

  SampleDispatch copyWith({
    String? id,
    String? sampleCode,
    String? buyerId,
    String? companyName,
    String? contactPerson,
    String? buyerPhone,
    String? buyerEmail,
    String? marketType,
    String? destinationLocation,
    String? productName,
    String? productSource,
    String? sampleWeight,
    String? rfqId,
    List<SampleProductItem>? items,
    String? sourceType,
    String? sourcePartyName,
    String? sourcePartyPhone,
    String? sourceLotOrSpec,
    String? sourceRate,
    String? takenDate,
    String? dispatchDate,
    String? expectedDeliveryDate,
    String? deliveryDate,
    String? courierName,
    String? trackingNumber,
    String? stage,
    int? trialFollowupDays,
    String? nextFollowupDate,
    String? lastFollowupDate,
    String? feedbackNotes,
    String? createdAt,
    bool? qualSpecConfirmed,
    bool? qualPriceAccepted,
    bool? qualVolumeShared,
    bool? qualCourierCovered,
    bool? qualFeedbackDateSet,
  }) {
    return SampleDispatch(
      id: id ?? this.id,
      sampleCode: sampleCode ?? this.sampleCode,
      buyerId: buyerId ?? this.buyerId,
      companyName: companyName ?? this.companyName,
      contactPerson: contactPerson ?? this.contactPerson,
      buyerPhone: buyerPhone ?? this.buyerPhone,
      buyerEmail: buyerEmail ?? this.buyerEmail,
      marketType: marketType ?? this.marketType,
      destinationLocation: destinationLocation ?? this.destinationLocation,
      productName: productName ?? this.productName,
      productSource: productSource ?? this.productSource,
      sampleWeight: sampleWeight ?? this.sampleWeight,
      rfqId: rfqId ?? this.rfqId,
      items: items ?? this.items,
      sourceType: sourceType ?? this.sourceType,
      sourcePartyName: sourcePartyName ?? this.sourcePartyName,
      sourcePartyPhone: sourcePartyPhone ?? this.sourcePartyPhone,
      sourceLotOrSpec: sourceLotOrSpec ?? this.sourceLotOrSpec,
      sourceRate: sourceRate ?? this.sourceRate,
      takenDate: takenDate ?? this.takenDate,
      dispatchDate: dispatchDate ?? this.dispatchDate,
      expectedDeliveryDate: expectedDeliveryDate ?? this.expectedDeliveryDate,
      deliveryDate: deliveryDate ?? this.deliveryDate,
      courierName: courierName ?? this.courierName,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      stage: stage ?? this.stage,
      trialFollowupDays: trialFollowupDays ?? this.trialFollowupDays,
      nextFollowupDate: nextFollowupDate ?? this.nextFollowupDate,
      lastFollowupDate: lastFollowupDate ?? this.lastFollowupDate,
      feedbackNotes: feedbackNotes ?? this.feedbackNotes,
      createdAt: createdAt ?? this.createdAt,
      qualSpecConfirmed: qualSpecConfirmed ?? this.qualSpecConfirmed,
      qualPriceAccepted: qualPriceAccepted ?? this.qualPriceAccepted,
      qualVolumeShared: qualVolumeShared ?? this.qualVolumeShared,
      qualCourierCovered: qualCourierCovered ?? this.qualCourierCovered,
      qualFeedbackDateSet: qualFeedbackDateSet ?? this.qualFeedbackDateSet,
    );
  }

  factory SampleDispatch.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final parsedItems = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map(
                (e) => SampleProductItem.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList()
        : <SampleProductItem>[];

    final prodName = json['productName']?.toString().isNotEmpty == true
        ? json['productName'].toString()
        : (parsedItems.isNotEmpty ? parsedItems.first.productName : '');
    final rawProdSource = json['productSource']?.toString() ?? '';
    final resolvedProdSource = rawProdSource.isNotEmpty
        ? rawProdSource
        : (parsedItems.isNotEmpty
              ? parsedItems.first.productSource
              : (AmarFoodsCatalog.classifyProductName(prodName) ==
                        ProductSourceType.sourcedTrader
                    ? 'Sourced / Trader'
                    : 'Own-Manufactured'));
    final rawTrial = json['trialFollowupDays'];
    final trialDays = rawTrial is num
        ? rawTrial.toInt()
        : int.tryParse(rawTrial?.toString() ?? '') ?? 2;

    return SampleDispatch(
      id: json['id']?.toString() ?? '',
      sampleCode: json['sampleCode']?.toString() ?? '',
      buyerId: json['buyerId']?.toString() ?? '',
      companyName: json['companyName']?.toString() ?? '',
      contactPerson: json['contactPerson']?.toString() ?? '',
      buyerPhone: json['buyerPhone']?.toString() ?? '',
      buyerEmail: json['buyerEmail']?.toString() ?? '',
      marketType:
          json['marketType']?.toString().toLowerCase().contains('dom') == true
          ? 'Domestic'
          : 'International',
      destinationLocation: json['destinationLocation']?.toString() ?? '',
      productName: prodName,
      productSource: resolvedProdSource,
      sampleWeight:
          json['sampleWeight']?.toString() ??
          (parsedItems.isNotEmpty ? parsedItems.first.sampleWeight : '250g'),
      rfqId: json['rfqId']?.toString() ?? '',
      items: parsedItems,
      sourceType:
          json['sourceType']?.toString() ??
          (parsedItems.isNotEmpty ? parsedItems.first.sourceType : 'Supplier'),
      sourcePartyName:
          json['sourcePartyName']?.toString() ??
          (parsedItems.isNotEmpty ? parsedItems.first.supplierName : ''),
      sourcePartyPhone:
          json['sourcePartyPhone']?.toString() ??
          (parsedItems.isNotEmpty ? parsedItems.first.supplierPhone : ''),
      sourceLotOrSpec:
          json['sourceLotOrSpec']?.toString() ??
          (parsedItems.isNotEmpty ? parsedItems.first.lotOrSpec : ''),
      sourceRate:
          json['sourceRate']?.toString() ??
          (parsedItems.isNotEmpty ? parsedItems.first.rate : ''),
      takenDate: json['takenDate']?.toString() ?? '',
      dispatchDate: json['dispatchDate']?.toString() ?? '',
      expectedDeliveryDate: json['expectedDeliveryDate']?.toString() ?? '',
      deliveryDate: json['deliveryDate']?.toString() ?? '',
      courierName: json['courierName']?.toString() ?? '',
      trackingNumber: json['trackingNumber']?.toString() ?? '',
      stage: json['stage']?.toString() ?? 'Taken (Not Sent)',
      trialFollowupDays: trialDays,
      nextFollowupDate: json['nextFollowupDate']?.toString() ?? '',
      lastFollowupDate: json['lastFollowupDate']?.toString() ?? '',
      feedbackNotes: json['feedbackNotes']?.toString() ?? '',
      createdAt: json['createdAt']?.toString() ?? '',
      qualSpecConfirmed: json['qualSpecConfirmed'] == true,
      qualPriceAccepted: json['qualPriceAccepted'] == true,
      qualVolumeShared: json['qualVolumeShared'] == true,
      qualCourierCovered: json['qualCourierCovered'] == true,
      qualFeedbackDateSet: json['qualFeedbackDateSet'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'sampleCode': sampleCode,
    'buyerId': buyerId,
    'companyName': companyName,
    'contactPerson': contactPerson,
    'buyerPhone': buyerPhone,
    'buyerEmail': buyerEmail,
    'marketType': marketType,
    'destinationLocation': destinationLocation,
    'productName': productName,
    'productSource': productSource,
    'sampleWeight': sampleWeight,
    'rfqId': rfqId,
    'items': items.map((e) => e.toJson()).toList(),
    'sourceType': sourceType,
    'sourcePartyName': sourcePartyName,
    'sourcePartyPhone': sourcePartyPhone,
    'sourceLotOrSpec': sourceLotOrSpec,
    'sourceRate': sourceRate,
    'takenDate': takenDate,
    'dispatchDate': dispatchDate,
    'expectedDeliveryDate': expectedDeliveryDate,
    'deliveryDate': deliveryDate,
    'courierName': courierName,
    'trackingNumber': trackingNumber,
    'stage': stage,
    'trialFollowupDays': trialFollowupDays,
    'nextFollowupDate': nextFollowupDate,
    'lastFollowupDate': lastFollowupDate,
    'feedbackNotes': feedbackNotes,
    'createdAt': createdAt,
    'qualSpecConfirmed': qualSpecConfirmed,
    'qualPriceAccepted': qualPriceAccepted,
    'qualVolumeShared': qualVolumeShared,
    'qualCourierCovered': qualCourierCovered,
    'qualFeedbackDateSet': qualFeedbackDateSet,
  };
}
