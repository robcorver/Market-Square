import 'package:market_square/models/user_model.dart';

enum SignInOutcome { signedIn, invalidCredentials, accountSuspended, error, validationPending, validationRejected }

enum SignUpOutcome { registered, invalidData, error }

class SignInResult {
  SignInResult({required this.outcome, this.user});

  final SignInOutcome outcome;
  final UserModel? user;
}

abstract class AuthService {
  Future<SignUpOutcome> signUp(
    String emailAddress,
    String password,
    SignUpModel user,
  );

  Future<SignInResult> signIn(String emailAddress, String password);

  Future<void> signOut();
}
