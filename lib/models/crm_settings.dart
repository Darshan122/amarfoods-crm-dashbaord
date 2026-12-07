/// CRM operational preferences persisted in Firestore (`crm_settings/default`).
class CrmSettings {
  final String companyName;
  final String timezone;
  final double usdToInrRate;
  final int defaultFollowupDays;
  final bool enableLegacySheetSync;
  final bool overdueBaselineCleared;
  final bool allFollowupsResetDone;

  const CrmSettings({
    this.companyName = 'Amar Foods',
    this.timezone = 'Asia/Kolkata',
    this.usdToInrRate = 88.0,
    this.defaultFollowupDays = 7,
    this.enableLegacySheetSync = false,
    this.overdueBaselineCleared = false,
    this.allFollowupsResetDone = false,
  });

  CrmSettings copyWith({
    String? companyName,
    String? timezone,
    double? usdToInrRate,
    int? defaultFollowupDays,
    bool? enableLegacySheetSync,
    bool? overdueBaselineCleared,
    bool? allFollowupsResetDone,
  }) {
    return CrmSettings(
      companyName: companyName ?? this.companyName,
      timezone: timezone ?? this.timezone,
      usdToInrRate: usdToInrRate ?? this.usdToInrRate,
      defaultFollowupDays: defaultFollowupDays ?? this.defaultFollowupDays,
      enableLegacySheetSync:
          enableLegacySheetSync ?? this.enableLegacySheetSync,
      overdueBaselineCleared:
          overdueBaselineCleared ?? this.overdueBaselineCleared,
      allFollowupsResetDone:
          allFollowupsResetDone ?? this.allFollowupsResetDone,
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
      overdueBaselineCleared: json['overdueBaselineCleared'] == true,
      allFollowupsResetDone: json['allFollowupsResetDone'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'companyName': companyName,
    'timezone': timezone,
    'usdToInrRate': usdToInrRate,
    'defaultFollowupDays': defaultFollowupDays,
    'enableLegacySheetSync': enableLegacySheetSync,
    'overdueBaselineCleared': overdueBaselineCleared,
    'allFollowupsResetDone': allFollowupsResetDone,
  };
}
