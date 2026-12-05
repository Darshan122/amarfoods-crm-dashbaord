/// CRM operational preferences persisted in Firestore (`crm_settings/default`).
class CrmSettings {
  final String companyName;
  final String timezone;
  final double usdToInrRate;
  final int defaultFollowupDays;
  final bool enableLegacySheetSync;

  const CrmSettings({
    this.companyName = 'Amar Foods',
    this.timezone = 'Asia/Kolkata',
    this.usdToInrRate = 88.0,
    this.defaultFollowupDays = 7,
    this.enableLegacySheetSync = false,
  });

  CrmSettings copyWith({
    String? companyName,
    String? timezone,
    double? usdToInrRate,
    int? defaultFollowupDays,
    bool? enableLegacySheetSync,
  }) {
    return CrmSettings(
      companyName: companyName ?? this.companyName,
      timezone: timezone ?? this.timezone,
      usdToInrRate: usdToInrRate ?? this.usdToInrRate,
      defaultFollowupDays: defaultFollowupDays ?? this.defaultFollowupDays,
      enableLegacySheetSync:
          enableLegacySheetSync ?? this.enableLegacySheetSync,
    );
  }

  factory CrmSettings.fromJson(Map<String, dynamic> json) {
    final rateRaw = json['usdToInrRate'];
    final daysRaw = json['defaultFollowupDays'];
    return CrmSettings(
      companyName: json['companyName']?.toString() ?? 'Amar Foods',
      timezone: json['timezone']?.toString() ?? 'Asia/Kolkata',
      usdToInrRate: rateRaw is num
          ? rateRaw.toDouble()
          : double.tryParse(rateRaw?.toString() ?? '') ?? 88.0,
      defaultFollowupDays: daysRaw is num
          ? daysRaw.toInt()
          : int.tryParse(daysRaw?.toString() ?? '') ?? 7,
      enableLegacySheetSync: json['enableLegacySheetSync'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'companyName': companyName,
    'timezone': timezone,
    'usdToInrRate': usdToInrRate,
    'defaultFollowupDays': defaultFollowupDays,
    'enableLegacySheetSync': enableLegacySheetSync,
  };
}
