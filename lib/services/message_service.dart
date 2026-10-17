import 'auth_service.dart';

/// Job conversations through the existing `/api/messages` endpoints.
class MessageService {
  final AuthService auth;
  MessageService({AuthService? auth}) : auth = auth ?? AuthService.instance;

  List<Map<String, dynamic>> _list(Map<String, dynamic> result, String key) {
    if (result[key] is! List) {
      throw ApiException('The server returned an unexpected $key list.');
    }
    return (result[key] as List)
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Map<String, dynamic> _one(Map<String, dynamic> result, String key) {
    if (result[key] is! Map) {
      throw ApiException('The server did not return the $key.');
    }
    return Map<String, dynamic>.from(result[key] as Map);
  }

  Future<List<Map<String, dynamic>>> conversations() async =>
      _list(await auth.api('messages/conversations'), 'conversations');

  Future<Map<String, dynamic>> open(
          {required String participantId, required String jobId}) async =>
      _one(
          await auth.api('messages/conversations',
              method: 'POST',
              body: {'participantId': participantId, 'jobId': jobId}),
          'conversation');

  /// Also marks the other participant's messages as read on the server.
  Future<List<Map<String, dynamic>>> messages(
          String conversationId) async =>
      _list(
          await auth.api(
              'messages/conversations/${Uri.encodeComponent(conversationId)}'),
          'messages');

  Future<Map<String, dynamic>> send(String conversationId, String text) async {
    final value = text.trim();
    if (value.isEmpty) throw ApiException('Message text is required');
    return _one(
        await auth.api(
            'messages/conversations/${Uri.encodeComponent(conversationId)}',
            method: 'POST',
            body: {'text': value}),
        'message');
  }
}
