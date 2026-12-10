import 'package:market_square/models/user_model.dart';
import 'package:market_square/models/fetch_outcome.dart';
import 'package:market_square/models/submission_outcome.dart';
import 'package:market_square/models/validation_status.dart';
import 'package:market_square/services/user_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';

class RealUserService implements UserService {
  final client = Supabase.instance.client;

  // Convert to ValidationStatus Enum
  ValidationStatus _convertStatus(String status) {
    try {
      return ValidationStatus.values.byName(status);
    } catch (e) {
      debugPrint('$e');
      return ValidationStatus.unknown;
    }
  }

  // Get Registrations
  @override
  Future<FetchResult> getRegistrations(ValidationStatus? status) async {
    try {
      // Construct query
      var query = client
          .from('users')
          .select(
            'id, first_name, last_name, validation_status, created_at, buildings(name), units(unit_number)',
          );

      if (status != null) {
        query = query.eq('validation_status', status.name);
      }

      final rows = await query.order('created_at', ascending: true);

      // Parse results
      final List<RegistrationReviewModel> registrations = rows
          .map(
            (row) => RegistrationReviewModel(
              id: row['id'] as String,
              lastName: row['last_name'] as String,
              buildingName: row['buildings']?['name'] as String?,
              unitNumber: row['units']?['unit_number'] as String?,
              validationStatus: _convertStatus(
                row['validation_status'] as String,
              ),
              firstName: row['first_name'] as String?,
              createdDate: DateTime.tryParse(row['created_at'] as String)
                  ?.toLocal(),
            ),
          )
          .toList();

      return FetchResult(
        outcome: FetchOutcome.success,
        registrations: registrations,
      );
    } catch (e) {
      debugPrint('$e');
      debugPrint('${e.runtimeType}');
      return FetchResult(outcome: FetchOutcome.error);
    }
  }

  // Approve or Reject Registration (validation_status)
  @override
  Future<SubmissionOutcome> approveRejectRegistration(
    String userId,
    ValidationStatus status,
  ) async {
    try {
      final updateOutcome = await client
          .from('users')
          .update({'validation_status': status.name})
          .eq('id', userId)
          .eq('validation_status', 'pending')
          .select();

      // Check outcome
      if (updateOutcome.isEmpty) {
        return SubmissionOutcome.invalid;
      } else {
        return SubmissionOutcome.accepted;
      }
    } on PostgrestException catch (e) {
      debugPrint('$e.code');
      debugPrint(e.message);
      return SubmissionOutcome.error;
    } catch (e) {
      debugPrint('$e');
      return SubmissionOutcome.error;
    }
  }
}
