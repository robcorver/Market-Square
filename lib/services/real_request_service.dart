import 'package:market_square/services/request_service.dart';
import 'package:market_square/models/request_model.dart';
import 'package:market_square/models/fetch_outcome.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';

class RealRequestService implements RequestService {
  final client = Supabase.instance.client;

  // Submit new tenant request
  @override
  Future<SubmissionOutcome> submitRegistration(NewTenantRequestModel request) async {
    try {
      await client
      .from('requests')
      .insert(request.toMap());
      return SubmissionOutcome.accepted;

    } on PostgrestException catch (e) {
      debugPrint('$e');
      debugPrint('${e.code}');
      debugPrint('${e.runtimeType}');
      if (e.code == '23505') return SubmissionOutcome.invalid; // Unique constraint violation
      
      return SubmissionOutcome.error;

    } catch (e) {
      debugPrint('$e');
      debugPrint('${e.runtimeType}');
      return SubmissionOutcome.error;
    }
  }

  // Retrieve requests
  @override
  Future<FetchResult> getRequests({RequestStatus? status, RequestType? type}) async{
    return FetchResult(outcome: FetchOutcome.success);
  }

  // Update request
  @override
  Future<SubmissionOutcome> updateRequest(RequestModel updatedRequest) async {
    return SubmissionOutcome.accepted;
  }

  // Approve or Reject request
  @override
  Future<SubmissionOutcome> approveRejectRequest(
    String requestId,
    RequestStatus status,
  ) async {
    return SubmissionOutcome.accepted;
  }
}