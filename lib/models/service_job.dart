import '../services/auth_service.dart';

class ServiceJob {
  final Map<String, dynamic> data;
  ServiceJob(this.data) {
    if (data['_id'] is! String ||
        data['title'] is! String ||
        data['status'] is! String) {
      throw ApiException('The server returned an invalid service request.');
    }
  }
  String text(String key) => data[key]?.toString() ?? '';
  String get id => text('_id');
  String get status => text('status');
  bool get editable => status == 'open';
  String get city =>
      data['location'] is Map ? data['location']['city']?.toString() ?? '' : '';
  String get area =>
      data['location'] is Map ? data['location']['area']?.toString() ?? '' : '';
  List<String> get images => data['images'] is List
      ? (data['images'] as List).whereType<String>().toList()
      : [];
  String get statusLabel =>
      const {
        'open': 'Open',
        'active': 'In Progress',
        'completed': 'Completed',
        'cancelled': 'Cancelled'
      }[status] ??
      status;
  DateTime? get createdAt => DateTime.tryParse(text('createdAt'));
  String get locationLabel =>
      [area, city].where((part) => part.trim().isNotEmpty).join(', ');
  int get totalBids => (data['totalBids'] as num?)?.toInt() ?? 0;
  Map<String, dynamic>? _ref(String key) =>
      data[key] is Map ? Map<String, dynamic>.from(data[key] as Map) : null;

  /// Populated references; null when the server returned only an id.
  Map<String, dynamic>? get customer => _ref('customer');
  Map<String, dynamic>? get assignedWorker => _ref('assignedWorker');
  Map<String, dynamic>? get acceptedBid => _ref('acceptedBid');
  String get customerName => customer?['name']?.toString() ?? '';
  String get workerName => assignedWorker?['name']?.toString() ?? '';
  num? get agreedAmount => acceptedBid?['amount'] as num?;
  Map<String, String> get fields => {
        'title': text('title'),
        'description': text('description'),
        'category': text('category'),
        'budgetRange': text('budgetRange'),
        'urgency': text('urgency'),
        'city': city,
        'area': area
      };
}

class JobPageData {
  final List<ServiceJob> jobs;
  final int page;
  final int totalPages;
  final int total;
  JobPageData(this.jobs, this.page, this.totalPages, this.total);
}
