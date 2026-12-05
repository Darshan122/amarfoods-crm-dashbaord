/// Represents a buyer product requirement / Request for Quotation (RFQ).
class RfqItem {
  final String id;
  final String buyerId;
  final String companyName;
  final String marketType; // 'International' | 'Domestic'
  final String location; // Country for International, State/City for Domestic
  final String productName;
  final String productSource; // 'Own-Manufactured' | 'Sourced / Trader'
  final double quantity;
  final String unit; // 'MT' | 'KG' | 'Container'
  final String targetPrice;
  final String status; // 'Active' | 'Quoted' | 'Won' | 'Lost' | 'Closed'
  final String createdAt; // yyyy-MM-dd
  final String dueDate; // yyyy-MM-dd
  final String contactPerson;
  final String notes;

  const RfqItem({
    required this.id,
    required this.buyerId,
    required this.companyName,
    this.marketType = 'International',
    this.location = '',
    required this.productName,
    this.productSource = 'Own-Manufactured',
    this.quantity = 0,
    this.unit = 'MT',
    this.targetPrice = '',
    this.status = 'Active',
    required this.createdAt,
    this.dueDate = '',
    this.contactPerson = '',
    this.notes = '',
  });

  bool get isActive {
    final s = status.toLowerCase();
    return s == 'active' || s == 'open' || s == 'new' || s == 'in progress';
  }

  RfqItem copyWith({
    String? id,
    String? buyerId,
    String? companyName,
    String? marketType,
    String? location,
    String? productName,
    String? productSource,
    double? quantity,
    String? unit,
    String? targetPrice,
    String? status,
    String? createdAt,
    String? dueDate,
    String? contactPerson,
    String? notes,
  }) {
    return RfqItem(
      id: id ?? this.id,
      buyerId: buyerId ?? this.buyerId,
      companyName: companyName ?? this.companyName,
      marketType: marketType ?? this.marketType,
      location: location ?? this.location,
      productName: productName ?? this.productName,
      productSource: productSource ?? this.productSource,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      targetPrice: targetPrice ?? this.targetPrice,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      dueDate: dueDate ?? this.dueDate,
      contactPerson: contactPerson ?? this.contactPerson,
      notes: notes ?? this.notes,
    );
  }

  factory RfqItem.fromJson(Map<String, dynamic> json) {
    final rawQty = json['quantity'];
    final qty = rawQty is num
        ? rawQty.toDouble()
        : double.tryParse(rawQty?.toString() ?? '0') ?? 0.0;
    return RfqItem(
      id: json['id']?.toString() ?? '',
      buyerId: json['buyerId']?.toString() ?? '',
      companyName: json['companyName']?.toString() ?? '',
      marketType:
          json['marketType']?.toString().toLowerCase().contains('dom') == true
          ? 'Domestic'
          : 'International',
      location: json['location']?.toString() ?? '',
      productName: json['productName']?.toString() ?? '',
      productSource: json['productSource']?.toString() ?? 'Own-Manufactured',
      quantity: qty,
      unit: json['unit']?.toString() ?? 'MT',
      targetPrice: json['targetPrice']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Active',
      createdAt: json['createdAt']?.toString() ?? '',
      dueDate: json['dueDate']?.toString() ?? '',
      contactPerson: json['contactPerson']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'buyerId': buyerId,
    'companyName': companyName,
    'marketType': marketType,
    'location': location,
    'productName': productName,
    'productSource': productSource,
    'quantity': quantity,
    'unit': unit,
    'targetPrice': targetPrice,
    'status': status,
    'createdAt': createdAt,
    'dueDate': dueDate,
    'contactPerson': contactPerson,
    'notes': notes,
  };
}
