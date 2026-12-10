import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:market_square/models/user_model.dart';
import 'package:market_square/models/user_role.dart';
import 'package:market_square/models/validation_status.dart';
import 'package:market_square/services/auth_service.dart';

class RealAuthService implements AuthService {
  final client = Supabase.instance.client;

  @override
  Future<SignUpOutcome> signUp(
    String emailAddress,
    String password,
    SignUpModel user,
  ) async {
    try {
      await client.auth.signUp(
        email: emailAddress,
        password: password,
        data: user.toMap(),
      );
      await signOut();
      return SignUpOutcome.registered;
    } on AuthApiException catch (e) {
      debugPrint('$e');
      if (e.code == 'email_address_invalid' || e.code == 'user_already_exists') {
        return SignUpOutcome.invalidData;
      }
      return SignUpOutcome.error;
    } catch (e) {
      debugPrint('$e');
      return SignUpOutcome.error;
    }
  }

  @override
  Future<SignInResult> signIn(String emailAddress, String password) async {
    try {
      await client.auth.signInWithPassword(
        email: emailAddress,
        password: password,
      );
      final userId = client.auth.currentUser?.id;

      if (userId == null) {
        return SignInResult(outcome: SignInOutcome.error);
      }

      final userProfile = await client
          .from('users')
          .select()
          .eq('id', userId)
          .maybeSingle();

      // Missing Profile
      if (userProfile == null) {
        await client.auth.signOut();
        return SignInResult(outcome: SignInOutcome.error);
      }

      // Check validationStatus
      ValidationStatus validationStatus;

      try {
        validationStatus = ValidationStatus.values.byName(userProfile['validation_status'] as String);
      } catch (e) {
        debugPrint('$e');
        validationStatus = ValidationStatus.pending;
      }

      switch (validationStatus) {
        case ValidationStatus.approved:
          break;
        case ValidationStatus.pending:
          await client.auth.signOut();
          return SignInResult(outcome: SignInOutcome.validationPending);
        case ValidationStatus.rejected:
          await client.auth.signOut();
          return SignInResult(outcome: SignInOutcome.validationRejected);
        case ValidationStatus.unknown:
          await client.auth.signOut();
          return SignInResult(outcome: SignInOutcome.error);
      }

      // User De-Activated
      if (userProfile['is_active'] != true) {
        await client.auth.signOut();
        return SignInResult(outcome: SignInOutcome.accountSuspended);
      }

      UserRole userRole;

      // Unknown Role
      try {
        userRole = UserRole.values.byName(userProfile['role'] as String);
      } catch (e) {
        debugPrint('$e');
        userRole = UserRole.tenant;
      }

      final String lastName = userProfile['last_name'] as String;
      final String? firstName = userProfile['first_name'] as String?;
      final String? displayName = userProfile['display_name'] as String?;
      final String? termsVersion = userProfile['terms_version'] as String?;

      return SignInResult(
        outcome: SignInOutcome.signedIn,
        user: UserModel(
          role: userRole,
          authId: userId,
          lastName: lastName,
          firstName: firstName,
          displayName: displayName,
          termsVersion: termsVersion,
        ),
      );
    } on AuthRetryableFetchException catch (e) {
      debugPrint('$e');
      await client.auth.signOut();
      return SignInResult(outcome: SignInOutcome.error);
    } on AuthException catch (e) {
      debugPrint('$e');
      return SignInResult(outcome: SignInOutcome.invalidCredentials);
    } catch (e) {
      debugPrint('$e');
      await client.auth.signOut();
      return SignInResult(outcome: SignInOutcome.error);
    }
  }

  @override
  Future<void> signOut() async {
    await client.auth.signOut();
  }
}
