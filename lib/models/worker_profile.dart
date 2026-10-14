class WorkerProfile {
  final Map<String, dynamic> data;
  WorkerProfile(Map<String, dynamic> value) : data = Map.from(value);
  String text(String field) => data[field]?.toString() ?? '';
  String get id => text('_id');
  List<String> get skills =>
      (data['skills'] as List? ?? []).whereType<String>().toList();
  List<Map<String, dynamic>> get portfolio => (data['portfolio'] as List? ?? [])
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();
  double number(String field) => (data[field] as num?)?.toDouble() ?? 0;
  Map<String, DaySchedule> get availability {
    final raw = data['availability'] as Map? ?? {};
    return {
      for (final day in weekDays)
        day: DaySchedule.fromJson(raw[day] as Map? ?? {})
    };
  }

  int get completion {
    final fields = [
      text('serviceCategory').isNotEmpty,
      text('name').isNotEmpty,
      text('city').isNotEmpty,
      text('bio').isNotEmpty,
      text('profilePicture').isNotEmpty,
      skills.isNotEmpty,
      portfolio.isNotEmpty
    ];
    return (fields.where((e) => e).length / fields.length * 100).round();
  }

  bool get needsSetup =>
      text('serviceCategory').isEmpty ||
      text('city').isEmpty ||
      text('bio').isEmpty ||
      skills.isEmpty;
}

const weekDays = [
  'monday',
  'tuesday',
  'wednesday',
  'thursday',
  'friday',
  'saturday',
  'sunday'
];

class DaySchedule {
  bool available;
  String from;
  String to;
  DaySchedule({this.available = false, this.from = '09:00', this.to = '17:00'});
  factory DaySchedule.fromJson(Map value) => DaySchedule(
      available: value['available'] == true,
      from: value['from']?.toString() ?? '09:00',
      to: value['to']?.toString() ?? '17:00');
  String? validate() {
    if (!available) return null;
    final pattern = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');
    if (!pattern.hasMatch(from) || !pattern.hasMatch(to)) {
      return 'Use valid times in HH:mm format.';
    }
    if (from.compareTo(to) >= 0) return 'End time must be after start time.';
    return null;
  }

  Map<String, dynamic> toJson() =>
      {'available': available, 'from': from, 'to': to};
}

class WorkerReview {
  final Map<String, dynamic> data;
  WorkerReview(this.data);
  int get rating => (data['rating'] as num?)?.toInt() ?? 0;
  String get name =>
      (data['customer'] is Map ? data['customer']['name'] : null)?.toString() ??
      'Customer';
  String get photo =>
      (data['customer'] is Map ? data['customer']['profilePicture'] : null)
          ?.toString() ??
      '';
  String get comment => data['comment']?.toString() ?? '';
  DateTime? get date => DateTime.tryParse(data['createdAt']?.toString() ?? '');
}
