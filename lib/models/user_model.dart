import 'package:market_square/models/user_role.dart';
import 'package:market_square/models/validation_status.dart';

class SignUpModel {
  SignUpModel({
    required this.lastName,
    required this.buildingId,
    required this.unitId,
    required this.termsVersion,
    this.firstName,
  });

  final String lastName;
  final String buildingId;
  final String unitId;
  final String termsVersion;
  final String? firstName;

  // Method for converting to json payload
  Map<String, dynamic> toMap() => {
    if (firstName != null) 'first_name': firstName,
    'last_name': lastName,
    'building_id': buildingId,
    'unit_id': unitId,
    'terms_version': termsVersion,
  };
}

class RegistrationReviewModel {
  RegistrationReviewModel({
    required this.id,
    required this.lastName,
    required this.validationStatus,
    this.buildingName,
    this.unitNumber,
    this.firstName,
    this.createdDate,
  });

  final String id;
  final String lastName;
  final String? buildingName;
  final String? unitNumber;
  final DateTime? createdDate;
  final ValidationStatus validationStatus;
  final String? firstName;
}

class UserModel {
  UserModel({
    required this.role,
    required this.authId,
    required this.lastName,
    this.firstName,
    this.displayName,
    this.termsVersion,
  });

  final UserRole role;
  final String authId;
  final String lastName;
  final String? firstName;
  final String? displayName;
  final String? termsVersion;

  @override
  String toString() =>
      'UserModel(role: $role, lastName: $lastName, firstName: $firstName, displayName: $displayName, termsVersion: $termsVersion)';
}
