import 'package:market_square/models/user_model.dart';
import 'package:market_square/models/submission_outcome.dart';
import 'package:market_square/models/fetch_outcome.dart';
import 'package:market_square/models/validation_status.dart';
import 'package:market_square/services/user_service.dart';

class FakeUserService implements UserService{
  // Retrieve Registrations
  @override
  Future<FetchResult> getRegistrations (ValidationStatus? status) async{
    return FetchResult(outcome: FetchOutcome.success);
  }

  // Approve / Reject Registration
  @override
  Future<SubmissionOutcome> approveRejectRegistration (String id, ValidationStatus status) async{
    return SubmissionOutcome.accepted;
  }
}