import 'package:market_square/services/request_service.dart';
import 'package:market_square/models/request_model.dart';
import 'package:market_square/models/fetch_outcome.dart';
import 'package:market_square/models/submission_outcome.dart';

class FakeRequestService implements RequestService {
  @override
  Future<FetchResult> getRequests({
    RequestStatus? status,
    RequestType? type,
  }) async {
    return FetchResult(outcome: FetchOutcome.success);
  }

  @override
  Future<SubmissionOutcome> updateRequest(RequestModel updatedRequest) async {
    return SubmissionOutcome.accepted;
  }

  @override
  Future<SubmissionOutcome> approveRejectRequest(
    String requestId,
    RequestStatus status,
  ) async {
    return SubmissionOutcome.accepted;
  }
}
