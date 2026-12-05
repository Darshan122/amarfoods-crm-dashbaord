/// Represents an outreach or sales activity logged against a company.
class CrmActivity {
  final String id;
  final String buyerId;
  final String companyName;
  final String marketType; // 'International' | 'Domestic'
  final String type; // 'Email' | 'Call' | 'LinkedIn' | 'WhatsApp' | 'Meeting'
  final String
  outcome; // 'Sent' | 'Connected' | 'Replied' | 'No Answer' | 'Interested' | 'Closed'
  final String date; // yyyy-MM-dd
  final String contactPerson;
  final String product;
  final String notes;
  final String createdAt;

  const CrmActivity({
    required this.id,
    required this.buyerId,
    required this.companyName,
    this.marketType = 'International',
    this.type = 'Email',
    this.outcome = 'Sent',
    required this.date,
    this.contactPerson = '',
    this.product = '',
    this.notes = '',
    this.createdAt = '',
  });

  factory CrmActivity.fromJson(Map<String, dynamic> json) {
    return CrmActivity(
      id: json['id']?.toString() ?? '',
      buyerId: json['buyerId']?.toString() ?? '',
      companyName: json['companyName']?.toString() ?? '',
      marketType:
          json['marketType']?.toString().toLowerCase().contains('dom') == true
          ? 'Domestic'
          : 'International',
      type: json['type']?.toString() ?? 'Email',
      outcome: json['outcome']?.toString() ?? 'Sent',
      date: json['date']?.toString() ?? '',
      contactPerson: json['contactPerson']?.toString() ?? '',
      product: json['product']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'buyerId': buyerId,
    'companyName': companyName,
    'marketType': marketType,
    'type': type,
    'outcome': outcome,
    'date': date,
    'contactPerson': contactPerson,
    'product': product,
    'notes': notes,
    'createdAt': createdAt,
  };
}
