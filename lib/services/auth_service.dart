import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'transport.dart' as transport;

class ApiException implements Exception {
  final String message;
  final int? status;
  final Map<String, dynamic> data;
  ApiException(this.message, {this.status, this.data = const {}});
  @override
  String toString() => message;
}

class AuthService {
  static final instance = AuthService();
  static const baseUrl = String.fromEnvironment('API_BASE_URL',
      defaultValue: 'http://localhost:5000');
  final http.Client _client;
  AuthService({http.Client? client})
      : _client = client ?? transport.createClient();
  Map<String, dynamic>? user;
  bool remember = true;

  Future<Map<String, dynamic>> request(String path,
      [Map<String, dynamic>? body]) async {
    if (path == 'auth/check-availability' &&
        body?['phone'] is String &&
        (body!['phone'] as String).startsWith('+923')) {
      final phone = body['phone'] as String;
      for (final candidate in [
        phone,
        '0${phone.substring(3)}',
        phone.substring(1),
        phone.substring(3)
      ]) {
        final result = await _request(path, {...body, 'phone': candidate});
        if (result['phoneAvailable'] != true ||
            result['emailAvailable'] != true) {
          return result;
        }
      }
      return {'phoneAvailable': true, 'emailAvailable': true};
    }
    // The reference backend stores phone strings verbatim. Support accounts
    // created by the web app with local or international phone formatting.
    final field = path == 'auth/request-login-otp' ? 'phone' : 'identifier';
    if (['auth/login', 'auth/forgot-password', 'auth/request-login-otp']
            .contains(path) &&
        body?[field] is String &&
        (body![field] as String).startsWith('+923')) {
      final phone = body[field] as String;
      final candidates = [
        phone,
        '0${phone.substring(3)}',
        phone.substring(1),
        phone.substring(3)
      ];
      for (var i = 0; i < candidates.length; i++) {
        try {
          return await _request(path, {...body, field: candidates[i]});
        } on ApiException catch (e) {
          if (i == candidates.length - 1 || ![401, 404].contains(e.status)) {
            rethrow;
          }
        }
      }
    }
    return _request(path, body);
  }

  Future<Map<String, dynamic>> _request(String path,
      [Map<String, dynamic>? body]) async {
    try {
      final uri = Uri.parse('$baseUrl/api/$path');
      final headers = {
        'Content-Type': 'application/json',
        ...transport.authHeaders()
      };
      final response = await (body == null
              ? _client.get(uri, headers: headers)
              : _client.post(uri, headers: headers, body: jsonEncode(body)))
          .timeout(const Duration(seconds: 20));
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) throw const FormatException();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
            decoded['error']?.toString() ?? 'Request failed. Please try again.',
            status: response.statusCode,
            data: decoded);
      }
      if (['auth/signup', 'auth/forgot-password', 'auth/request-login-otp']
              .contains(path) &&
          decoded['userId'] is! String) {
        throw const FormatException();
      }
      if (['auth/login', 'auth/verify-otp', 'auth/verify-login-otp', 'user/me']
              .contains(path) &&
          decoded['user'] is! Map) {
        throw const FormatException();
      }
      if (decoded['user'] != null && path.startsWith('auth/')) {
        final account = decoded['user'];
        if (account is! Map ||
            account['_id'] is! String ||
            account['name'] is! String ||
            !['customer', 'worker'].contains(account['role'])) {
          throw ApiException('The server returned an unsupported account.');
        }
        await transport.saveToken(response, remember);
        user = Map<String, dynamic>.from(decoded['user'] as Map);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('serviqo_remember', remember);
      }
      return decoded;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
          'The server took too long to respond. Please try again.');
    } on FormatException {
      throw ApiException('The server returned an unexpected response.');
    } on StateError {
      throw ApiException(
          'The server did not return a usable authentication session.');
    } catch (_) {
      throw ApiException(
          'Cannot connect to Serviqo. Check your connection and API configuration.');
    }
  }

  Future<bool> restore() async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool('serviqo_remember') ?? false)) return false;
    await transport.restoreToken();
    Map<String, dynamic> result;
    try {
      result = await request('user/me');
    } on ApiException catch (e) {
      if (e.status == 401 || e.status == 404) {
        user = null;
        await transport.clearToken();
        await prefs.remove('serviqo_remember');
        return false;
      }
      rethrow;
    }
    user = Map<String, dynamic>.from(result['user'] as Map);
    if (!['customer', 'worker'].contains(user?['role']) ||
        user?['isActive'] == false) {
      await logout();
      return false;
    }
    return true;
  }

  /// Reuses Module 1's browser cookie/native bearer transport for worker APIs.
  Future<Map<String, dynamic>> api(String path,
      {String method = 'GET',
      Map<String, dynamic>? body,
      Uint8List? imageBytes,
      String? imageName,
      List<http.MultipartFile>? files,
      String imageField = 'image'}) async {
    try {
      final uri = Uri.parse('$baseUrl/api/$path');
      http.BaseRequest outgoing;
      if (imageBytes != null || files != null) {
        final multipart = http.MultipartRequest(method, uri);
        body?.forEach((key, value) => multipart.fields[key] = value.toString());
        if (imageBytes != null) {
          final extension = (imageName ?? '').split('.').last.toLowerCase();
          final type =
              extension == 'jpg' || extension == 'jpeg' ? 'jpeg' : extension;
          multipart.files.add(http.MultipartFile.fromBytes(
              imageField, imageBytes,
              filename: imageName, contentType: MediaType('image', type)));
        }
        if (files != null) multipart.files.addAll(files);
        outgoing = multipart;
      } else {
        final request = http.Request(method, uri);
        if (body != null) {
          request.headers['Content-Type'] = 'application/json';
          request.body = jsonEncode(body);
        }
        outgoing = request;
      }
      outgoing.headers.addAll(transport.authHeaders());
      final response = await (() async {
        final streamed = await _client.send(outgoing);
        return http.Response.fromStream(streamed);
      })()
          .timeout(const Duration(seconds: 60));
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) throw const FormatException();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
            decoded['error']?.toString() ?? 'Unable to save your changes.',
            status: response.statusCode,
            data: decoded);
      }
      return decoded;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('The request timed out. Please retry.');
    } on FormatException {
      throw ApiException('The server returned an unexpected response.');
    } catch (_) {
      throw ApiException(
          'Cannot connect to Serviqo. Check your connection and try again.');
    }
  }

  Future<void> logout() async {
    await request('auth/logout', {});
    await clearSession();
  }

  Future<void> clearSession() async {
    await transport.clearToken();
    user = null;
    await (await SharedPreferences.getInstance()).remove('serviqo_remember');
  }
}

String normalizePhone(String value) {
  var phone = value.replaceAll(RegExp(r'[\s()+-]'), '');
  if (phone.startsWith('0092')) phone = phone.substring(2);
  if (phone.startsWith('0')) phone = '92${phone.substring(1)}';
  if (phone.startsWith('3') && phone.length == 10) phone = '92$phone';
  if (!RegExp(r'^923\d{9}$').hasMatch(phone)) {
    throw ApiException('Enter a valid Pakistani mobile number.');
  }
  return '+$phone';
}

String normalizeIdentifier(String value) {
  if (!value.contains('@')) return normalizePhone(value);
  final email = value.trim().toLowerCase();
  if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
    throw ApiException('Enter a valid email address.');
  }
  return email;
}
