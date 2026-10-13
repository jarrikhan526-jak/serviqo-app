import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

const _storage = FlutterSecureStorage();
String? _token;
http.Client createClient() => http.Client();
Future<void> restoreToken() async {
  _token = await _storage.read(key: 'serviqo_token');
}

Future<void> saveToken(http.Response response, bool persist) async {
  final match = RegExp(r'(?:^|,\s*)token=([^;,]+)')
      .firstMatch(response.headers['set-cookie'] ?? '');
  if (match == null) {
    throw StateError('The server did not return an authentication cookie.');
  }
  _token = match.group(1);
  if (persist) {
    await _storage.write(key: 'serviqo_token', value: _token);
  } else {
    await _storage.delete(key: 'serviqo_token');
  }
}

Future<void> clearToken() async {
  _token = null;
  await _storage.delete(key: 'serviqo_token');
}

Map<String, String> authHeaders() =>
    _token == null ? {} : {'Authorization': 'Bearer $_token'};
