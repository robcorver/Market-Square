import 'package:market_square/models/request_model.dart';
import 'package:market_square/models/fetch_outcome.dart';
import 'package:market_square/models/submission_outcome.dart';

class FetchResult {
  FetchResult({required this.outcome, this.requests = const []});

  final FetchOutcome outcome;
  final List<RequestModel> requests;
}

abstract class RequestService {
  // Retrieve requests
  Future<FetchResult> getRequests({RequestStatus? status, RequestType? type});

  // Update request
  Future<SubmissionOutcome> updateRequest(RequestModel updatedRequest);

  // Approve or Reject request
  Future<SubmissionOutcome> approveRejectRequest(
    String requestId,
    RequestStatus status,
  );
}
