import 'package:market_square/models/user_model.dart';
import 'package:market_square/models/fetch_outcome.dart';
import 'package:market_square/models/validation_status.dart';
import 'package:market_square/models/submission_outcome.dart';

class FetchResult {
  FetchResult({required this.outcome, this.registrations = const []});

  final FetchOutcome outcome;
  final List<RegistrationReviewModel> registrations;
}

abstract class UserService {
  // Get Registrations
  Future<FetchResult> getRegistrations(ValidationStatus? status);

  // Approve or Reject Registration (validation_status)
  Future<SubmissionOutcome> approveRejectRegistration(
    String userId,
    ValidationStatus status,
  );
}
