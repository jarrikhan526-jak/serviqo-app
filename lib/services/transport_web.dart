import 'package:http/browser_client.dart';
import 'package:http/http.dart' as http;

http.Client createClient() => BrowserClient()..withCredentials = true;
Future<void> restoreToken() async {}
Future<void> saveToken(http.Response response, bool persist) async {}
Future<void> clearToken() async {}
Map<String, String> authHeaders() => {};
