import '../utils/ist_schedule.dart';

/// Represents a manually scheduled or follow-up task in the IST Daily Planner.
class PlannerTask {
  final String id;
  final String title;
  final String buyerId;
  final String companyName;
  final String marketType; // 'International' | 'Domestic'
  final String scheduledDate; // yyyy-MM-dd (IST)
  final int startHour; // 10..12 for International, 14..18 for Domestic
  final int startMinute;
  final int durationMinutes;
  final String status; // 'Pending' | 'Completed'
  final String priority; // 'High' | 'Medium' | 'Low'
  final String notes;

  const PlannerTask({
    required this.id,
    required this.title,
    this.buyerId = '',
    this.companyName = '',
    this.marketType = 'International',
    required this.scheduledDate,
    this.startHour = 10,
    this.startMinute = 0,
    this.durationMinutes = 30,
    this.status = 'Pending',
    this.priority = 'Medium',
    this.notes = '',
  });

  bool get isCompleted => status.toLowerCase() == 'completed';

  /// Productive minutes for this task (0 if scheduled during lunch or off-hours).
  int get productiveMinutes =>
      IstSchedule.isProductiveTime(startHour, startMinute)
      ? durationMinutes
      : 0;

  String get formattedTime =>
      IstSchedule.formatSlotTime(startHour, startMinute);

  PlannerTask copyWith({
    String? id,
    String? title,
    String? buyerId,
    String? companyName,
    String? marketType,
    String? scheduledDate,
    int? startHour,
    int? startMinute,
    int? durationMinutes,
    String? status,
    String? priority,
    String? notes,
  }) {
    return PlannerTask(
      id: id ?? this.id,
      title: title ?? this.title,
      buyerId: buyerId ?? this.buyerId,
      companyName: companyName ?? this.companyName,
      marketType: marketType ?? this.marketType,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      startHour: startHour ?? this.startHour,
      startMinute: startMinute ?? this.startMinute,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      notes: notes ?? this.notes,
    );
  }

  factory PlannerTask.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v, int fallback) =>
        v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? fallback;

    final market =
        json['marketType']?.toString().toLowerCase().contains('dom') == true
        ? 'Domestic'
        : 'International';
    return PlannerTask(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      buyerId: json['buyerId']?.toString() ?? '',
      companyName: json['companyName']?.toString() ?? '',
      marketType: market,
      scheduledDate: json['scheduledDate']?.toString() ?? '',
      startHour: toInt(
        json['startHour'],
        IstSchedule.defaultHourForMarket(market),
      ),
      startMinute: toInt(json['startMinute'], 0),
      durationMinutes: toInt(json['durationMinutes'], 30),
      status: json['status']?.toString() ?? 'Pending',
      priority: json['priority']?.toString() ?? 'Medium',
      notes: json['notes']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'buyerId': buyerId,
    'companyName': companyName,
    'marketType': marketType,
    'scheduledDate': scheduledDate,
    'startHour': startHour,
    'startMinute': startMinute,
    'durationMinutes': durationMinutes,
    'status': status,
    'priority': priority,
    'notes': notes,
  };
}
