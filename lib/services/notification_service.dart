import 'auth_service.dart';

/// Notification records from `/api/notifications` (latest 30, newest first).
class NotificationService {
  final AuthService auth;
  NotificationService({AuthService? auth})
      : auth = auth ?? AuthService.instance;

  Future<List<Map<String, dynamic>>> list() async {
    final result = await auth.api('notifications');
    if (result['notifications'] is! List) {
      throw ApiException(
          'The server returned an unexpected notification list.');
    }
    return (result['notifications'] as List)
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<void> markAllRead() async {
    await auth.api('notifications/read', method: 'PUT', body: const {});
  }
}
