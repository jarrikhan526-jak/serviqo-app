import 'dart:typed_data';
import '../models/worker_profile.dart';
import 'auth_service.dart';

class WorkerService {
  final AuthService auth;
  WorkerService({AuthService? auth}) : auth = auth ?? AuthService.instance;
  Future<WorkerProfile> profile() async {
    final result = await auth.api('user/me');
    final value = result['user'];
    if (value is! Map || value['_id'] is! String || value['role'] != 'worker') {
      throw ApiException(
          'A worker account is required to manage this profile.');
    }
    final profile = WorkerProfile(Map<String, dynamic>.from(value));
    auth.user = profile.data;
    return profile;
  }

  Future<void> updateProfile(Map<String, dynamic> values,
      {Uint8List? image, String? filename}) async {
    final result = await auth.api('worker/profile',
        method: 'PUT',
        body: values,
        imageBytes: image,
        imageName: filename,
        imageField: 'profilePicture');
    if (result['user'] is! Map || result['user']['_id'] is! String) {
      throw ApiException('The server did not return the saved profile.');
    }
    auth.user = {...?auth.user, ...Map<String, dynamic>.from(result['user'])};
  }

  Future<void> updateSkills(
      List<String> skills, String category, double? hourlyRate) async {
    final result = await auth.api('worker/skills', method: 'PUT', body: {
      'skills': skills,
      'serviceCategory': category,
      if (hourlyRate != null) 'hourlyRate': hourlyRate
    });
    if (result['user'] is! Map || result['user']['skills'] is! List) {
      throw ApiException('The server did not return the saved skills.');
    }
    auth.user = {...?auth.user, ...Map<String, dynamic>.from(result['user'])};
  }

  Future<void> updateAvailability(Map<String, DaySchedule> schedule) async {
    for (final entry in schedule.entries) {
      final error = entry.value.validate();
      if (error != null) throw ApiException('${entry.key}: $error');
    }
    final result = await auth.api('worker/availability', method: 'PUT', body: {
      'availability':
          schedule.map((day, value) => MapEntry(day, value.toJson()))
    });
    if (result['availability'] is! Map) {
      throw ApiException('The server did not return the saved schedule.');
    }
    auth.user = {...?auth.user, 'availability': result['availability']};
  }

  Future<Map<String, dynamic>> addPortfolio(
      Uint8List image, String filename, String caption) async {
    final result = await auth.api('worker/portfolio',
        method: 'POST',
        body: {'caption': caption},
        imageBytes: image,
        imageName: filename);
    if (result['item'] is! Map ||
        result['item']['_id'] is! String ||
        result['item']['image'] is! String ||
        (result['item']['image'] as String).isEmpty) {
      throw ApiException('The server did not return the uploaded work photo.');
    }
    return Map<String, dynamic>.from(result['item']);
  }

  Future<List<Map<String, dynamic>>> removePortfolio(String id) async {
    final result = await auth.api('worker/portfolio/${Uri.encodeComponent(id)}',
        method: 'DELETE');
    if (result['portfolio'] is! List) {
      throw ApiException('The server did not return the updated portfolio.');
    }
    return (result['portfolio'] as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<List<WorkerReview>> reviews(String id) async {
    final result = await auth.api('reviews/worker/${Uri.encodeComponent(id)}');
    if (result['reviews'] is! List) {
      throw ApiException('The server did not return customer reviews.');
    }
    return (result['reviews'] as List)
        .map((e) => WorkerReview(Map<String, dynamic>.from(e)))
        .toList();
  }

  static String imageUrl(String value) {
    if (value.isEmpty) return '';
    final uri = Uri.tryParse(value);
    if (uri == null) return '';
    if (uri.hasScheme) {
      return ['http', 'https'].contains(uri.scheme) ? value : '';
    }
    return Uri.parse('${AuthService.baseUrl}/').resolve(value).toString();
  }

  static String? validateImage(Uint8List bytes, String filename) {
    if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      return 'Choose an image smaller than 5 MB.';
    }
    if (!RegExp(r'\.(jpe?g|png|webp)$', caseSensitive: false)
        .hasMatch(filename)) {
      return 'Choose a JPG, PNG, or WebP image.';
    }
    return null;
  }
}
