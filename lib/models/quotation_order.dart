/// Represents a commercial Quotation and/or Confirmed Order.
class QuotationOrder {
  final String id;
  final String rfqId;
  final String buyerId;
  final String companyName;
  final String marketType; // 'International' | 'Domestic'
  final String location;
  final String productName;
  final double quantity;
  final String unit;
  final double amount; // Quote/Order value in native currency
  final String currency; // 'USD' | 'INR'
  final double inrValue; // Normalized INR value for combined reporting
  final String incoterm; // 'FOB' | 'CIF' | 'CFR' | 'Ex-Factory' | 'FOR'
  final String status; // 'Open' | 'Won' | 'Lost'
  final String quoteDate; // yyyy-MM-dd
  final String orderDate; // yyyy-MM-dd when won
  final String validUntil;
  final String notes;

  const QuotationOrder({
    required this.id,
    this.rfqId = '',
    required this.buyerId,
    required this.companyName,
    this.marketType = 'International',
    this.location = '',
    required this.productName,
    this.quantity = 0,
    this.unit = 'MT',
    this.amount = 0,
    this.currency = 'USD',
    this.inrValue = 0,
    this.incoterm = 'FOB',
    this.status = 'Open',
    required this.quoteDate,
    this.orderDate = '',
    this.validUntil = '',
    this.notes = '',
  });

  bool get isOpen =>
      status.toLowerCase() == 'open' || status.toLowerCase() == 'sent';
  bool get isWon =>
      status.toLowerCase() == 'won' || status.toLowerCase() == 'confirmed';
  bool get isLost => status.toLowerCase() == 'lost';

  double effectiveInrValue(double usdRate) {
    if (inrValue > 0) return inrValue;
    if (currency.toUpperCase() == 'USD') return amount * usdRate;
    return amount;
  }

  QuotationOrder copyWith({
    String? id,
    String? rfqId,
    String? buyerId,
    String? companyName,
    String? marketType,
    String? location,
    String? productName,
    double? quantity,
    String? unit,
    double? amount,
    String? currency,
    double? inrValue,
    String? incoterm,
    String? status,
    String? quoteDate,
    String? orderDate,
    String? validUntil,
    String? notes,
  }) {
    return QuotationOrder(
      id: id ?? this.id,
      rfqId: rfqId ?? this.rfqId,
      buyerId: buyerId ?? this.buyerId,
      companyName: companyName ?? this.companyName,
      marketType: marketType ?? this.marketType,
      location: location ?? this.location,
      productName: productName ?? this.productName,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      inrValue: inrValue ?? this.inrValue,
      incoterm: incoterm ?? this.incoterm,
      status: status ?? this.status,
      quoteDate: quoteDate ?? this.quoteDate,
      orderDate: orderDate ?? this.orderDate,
      validUntil: validUntil ?? this.validUntil,
      notes: notes ?? this.notes,
    );
  }

  factory QuotationOrder.fromJson(Map<String, dynamic> json) {
    double toDouble(dynamic v) =>
        v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '0') ?? 0.0;

    return QuotationOrder(
      id: json['id']?.toString() ?? '',
      rfqId: json['rfqId']?.toString() ?? '',
      buyerId: json['buyerId']?.toString() ?? '',
      companyName: json['companyName']?.toString() ?? '',
      marketType:
          json['marketType']?.toString().toLowerCase().contains('dom') == true
          ? 'Domestic'
          : 'International',
      location: json['location']?.toString() ?? '',
      productName: json['productName']?.toString() ?? '',
      quantity: toDouble(json['quantity']),
      unit: json['unit']?.toString() ?? 'MT',
      amount: toDouble(json['amount']),
      currency: json['currency']?.toString() ?? 'USD',
      inrValue: toDouble(json['inrValue']),
      incoterm: json['incoterm']?.toString() ?? 'FOB',
      status: json['status']?.toString() ?? 'Open',
      quoteDate: json['quoteDate']?.toString() ?? '',
      orderDate: json['orderDate']?.toString() ?? '',
      validUntil: json['validUntil']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'rfqId': rfqId,
    'buyerId': buyerId,
    'companyName': companyName,
    'marketType': marketType,
    'location': location,
    'productName': productName,
    'quantity': quantity,
    'unit': unit,
    'amount': amount,
    'currency': currency,
    'inrValue': inrValue,
    'incoterm': incoterm,
    'status': status,
    'quoteDate': quoteDate,
    'orderDate': orderDate,
    'validUntil': validUntil,
    'notes': notes,
  };
}
