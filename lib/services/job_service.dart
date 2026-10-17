import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../models/service_job.dart';
import 'auth_service.dart';
import 'worker_service.dart';

class JobPhoto {
  final Uint8List bytes;
  final String name;
  JobPhoto(this.bytes, this.name);
}

class JobService {
  final AuthService auth;
  JobService({AuthService? auth}) : auth = auth ?? AuthService.instance;
  ServiceJob _job(Map<String, dynamic> result) {
    if (result['job'] is! Map) {
      throw ApiException(
          'The server did not return the saved service request.');
    }
    return ServiceJob(Map<String, dynamic>.from(result['job']));
  }

  Future<JobPageData> list(
      {String status = '',
      String category = '',
      String city = '',
      String query = '',
      int page = 1,
      int limit = 10}) async {
    final params = {
      'page': '$page',
      'limit': '$limit',
      if (status.isNotEmpty) 'status': status,
      if (category.isNotEmpty) 'category': category,
      if (city.isNotEmpty) 'city': city,
      if (query.isNotEmpty) 'q': RegExp.escape(query)
    };
    final result = await auth.api('jobs?${Uri(queryParameters: params).query}');
    if (result['jobs'] is! List ||
        result['page'] is! num ||
        result['totalPages'] is! num ||
        result['total'] is! num) {
      throw ApiException('The server returned an unexpected job list.');
    }
    return JobPageData(
        (result['jobs'] as List)
            .map((e) => ServiceJob(Map<String, dynamic>.from(e)))
            .toList(),
        (result['page'] as num).toInt(),
        (result['totalPages'] as num).toInt(),
        (result['total'] as num).toInt());
  }

  Future<ServiceJob> detail(String id) async =>
      _job(await auth.api('jobs/${Uri.encodeComponent(id)}'));
  Future<ServiceJob> save(Map<String, String> values,
      {String? id, List<JobPhoto> photos = const []}) async {
    final error = validate(values);
    if (error != null) throw ApiException(error);
    if (photos.length > 5) {
      throw ApiException('Choose up to five reference photos.');
    }
    if (id != null && photos.isNotEmpty) {
      throw ApiException('Photos cannot be changed after publishing.');
    }
    final files = <http.MultipartFile>[];
    for (final photo in photos) {
      final error = WorkerService.validateImage(photo.bytes, photo.name);
      if (error != null) throw ApiException(error);
      final extension = photo.name.split('.').last.toLowerCase();
      files.add(http.MultipartFile.fromBytes('images', photo.bytes,
          filename: photo.name,
          contentType:
              MediaType('image', extension == 'jpg' ? 'jpeg' : extension)));
    }
    return _job(await auth.api(
        id == null ? 'jobs' : 'jobs/${Uri.encodeComponent(id)}',
        method: id == null ? 'POST' : 'PUT',
        body: values,
        files: id == null ? files : null));
  }

  Future<void> delete(String id) async {
    await auth.api('jobs/${Uri.encodeComponent(id)}', method: 'DELETE');
  }

  Future<ServiceJob> complete(String id) async => _job(await auth
      .api('jobs/${Uri.encodeComponent(id)}/complete', method: 'PATCH'));
  static String? validate(Map<String, String> values) {
    for (final field in [
      'title',
      'description',
      'category',
      'budgetRange',
      'urgency',
      'city',
      'area'
    ]) {
      if (values[field]?.trim().isNotEmpty != true) {
        return 'Please complete $field.';
      }
    }
    final title = values['title']!.trim().length;
    if (title < 5 || title > 120) {
      return 'Use a title between 5 and 120 characters.';
    }
    final description = values['description']!.trim().length;
    if (description < 20 || description > 5000) {
      return 'Describe the job in 20–5,000 characters.';
    }
    if (values['city']!.trim().length > 100 ||
        values['area']!.trim().length > 150) {
      return 'City must be at most 100 characters and area at most 150.';
    }
    return null;
  }
}
