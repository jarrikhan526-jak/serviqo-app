import '../models/proposal.dart';
import 'auth_service.dart';

/// Worker proposals through the existing `/api/bids` endpoints.
class BidService {
  final AuthService auth;
  BidService({AuthService? auth}) : auth = auth ?? AuthService.instance;

  Proposal _bid(Map<String, dynamic> result) {
    if (result['bid'] is! Map) {
      throw ApiException('The server did not return the proposal.');
    }
    return Proposal(Map<String, dynamic>.from(result['bid'] as Map));
  }

  List<Proposal> _bids(Map<String, dynamic> result) {
    if (result['bids'] is! List) {
      throw ApiException('The server returned an unexpected proposal list.');
    }
    return (result['bids'] as List)
        .whereType<Map>()
        .map((e) => Proposal(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// Mirrors the server rules so mistakes are caught before a request.
  static String? validate(
      {required String amount, required String message, String? days}) {
    final value = num.tryParse(amount.replaceAll(',', '').trim());
    if (value == null || !value.isFinite || value <= 0) {
      return 'Enter a price greater than zero.';
    }
    final text = message.trim().length;
    if (text < 10 || text > 3000) {
      return 'Write a proposal message of 10–3,000 characters.';
    }
    if (days != null && days.trim().isNotEmpty) {
      final d = int.tryParse(days.trim());
      if (d == null || d <= 0 || d > 365) {
        return 'Estimated time must be 1–365 days.';
      }
    }
    return null;
  }

  Future<Proposal> submit(
      {required String jobId,
      required String amount,
      required String message,
      int? estimatedDays}) async {
    final error = validate(
        amount: amount, message: message, days: estimatedDays?.toString());
    if (error != null) throw ApiException(error);
    return _bid(await auth.api('bids', method: 'POST', body: {
      'jobId': jobId,
      'amount': num.parse(amount.replaceAll(',', '').trim()),
      'proposal': message.trim(),
      if (estimatedDays != null) 'estimatedDays': estimatedDays,
    }));
  }

  Future<List<Proposal>> mine() async => _bids(await auth.api('bids/mine'));

  Future<List<Proposal>> forJob(String jobId) async =>
      _bids(await auth.api('bids/job/${Uri.encodeComponent(jobId)}'));

  Future<Proposal> accept(String bidId) async => _bid(await auth
      .api('bids/${Uri.encodeComponent(bidId)}/accept', method: 'PUT'));

  Future<Proposal> reject(String bidId) async => _bid(await auth
      .api('bids/${Uri.encodeComponent(bidId)}/reject', method: 'PUT'));
}
