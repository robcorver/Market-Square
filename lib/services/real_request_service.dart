import 'package:flutter/foundation.dart';
import 'package:market_square/services/request_service.dart';
import 'package:market_square/models/request_model.dart';
import 'package:market_square/models/fetch_outcome.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';

class RealRequestService implements RequestService {
  final client = Supabase.instance.client;

  // Submit new tenant request
  @override
  Future<SubmissionOutcome> submitRegistration(
    NewTenantRequestModel request,
  ) async {
    try {
      await client.from('requests').insert(request.toMap());
      return SubmissionOutcome.accepted;
    } on PostgrestException catch (e) {
      debugPrint('$e');
      debugPrint('${e.code}');
      debugPrint('${e.runtimeType}');
      if (e.code == '23505') {
        // Unique constraint violation
        return SubmissionOutcome.invalid;
      } else {
        return SubmissionOutcome.error;
      }
    } catch (e) {
      debugPrint('$e');
      debugPrint('${e.runtimeType}');
      return SubmissionOutcome.error;
    }
  }

  // Convert to RequestStatus Enum
  RequestStatus _convertStatus(String status) {
    try {
      return RequestStatus.values.byName(status);
    } catch (e) {
      debugPrint('$e');
      return RequestStatus.unknown;
    }
  }

  // Convert to RequestType Enum
  RequestType _convertType(String type) {
    try {
      return RequestType.values.byName(type);
    } catch (e) {
      debugPrint('$e');
      return RequestType.unknown;
    }
  }

  // Retrieve requests
  @override
  Future<FetchResult> getRequests({
    RequestStatus? status,
    RequestType? type,
  }) async {
    try {
      var query = client
          .from('requests')
          .select(
            'id, created_at, first_name, last_name, email, type, status, buildings(name), units(apartment_number)',
          );

      if (status != null) {
        query = query.eq('status', status.name);
      }

      if (type != null) {
        query = query.eq('type', type.name);
      }

      final rows = await query.order('created_at', ascending: true);

      // Parse Returned Requests
      final List<RequestModel> requests = rows
          .map(
            (row) => RequestModel(
              id: row['id'] as String,
              createdDate: DateTime.tryParse(row['created_at'] as String)
                  ?.toLocal(),
              requestStatus: _convertStatus(row['status'] as String),
              requestType: _convertType(row['type'] as String),
              lastName: row['last_name'] as String,
              emailAddress: row['email'] as String,
              buildingName: row['buildings']?['name'] as String?,
              aptNumber: row['units']?['apartment_number'] as String?,
              firstName: row['first_name'] as String?,
            ),
          )
          .toList();

      return FetchResult(outcome: FetchOutcome.success, requests: requests);
    } catch (e) {
      debugPrint('$e');
      debugPrint('${e.runtimeType}');
      return FetchResult(outcome: FetchOutcome.error);
    }
  }

  // Update request
  @override
  Future<SubmissionOutcome> updateRequest(RequestModel updatedRequest) async {
    return SubmissionOutcome.error;
  }

  // Approve or Reject request
  @override
  Future<SubmissionOutcome> approveRejectRequest(
    String requestId,
    RequestStatus status,
  ) async {
    try {
      final updateOutcome = await client
          .from('requests')
          .update({'status': status.name})
          .eq('id', requestId)
          .eq('status', 'pending')
          .select();

      // Check outcome
      if (updateOutcome.isEmpty) {
        return SubmissionOutcome.invalid;
      } else {
        return SubmissionOutcome.accepted;
      }
    } on PostgrestException catch (e) {
      debugPrint(e.message);
      return SubmissionOutcome.error;
    } catch (e) {
      debugPrint('$e');
      return SubmissionOutcome.error;
    }
  }
}
