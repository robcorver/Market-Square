enum RequestStatus { pending, approved, rejected, resolved, unknown }

enum RequestType { registration, support, feature, unknown }

class NewTenantRequestModel {
  NewTenantRequestModel({
    required this.lastName,
    required this.emailAddress,
    required this.buildingId,
    required this.unitId,
    required this.termsVersion,
    this.firstName,
  });

  final String lastName;
  final String emailAddress;
  final String buildingId;
  final String unitId;
  final String termsVersion;
  final String? firstName;

  Map<String, dynamic> toMap() => {
    'type': RequestType.registration.name,
    'first_name': firstName,
    'last_name': lastName,
    'email': emailAddress,
    'building_id': buildingId,
    'apartment_id': unitId,
    'terms_version': termsVersion,
  };
}

class RequestModel {
  RequestModel({
    required this.id,
    required this.requestStatus,
    required this.requestType,
    required this.lastName,
    required this.emailAddress,
    this.buildingId,
    this.buildingName,
    this.unitId,
    this.aptNumber,
    this.firstName,
    this.createdDate,
    this.resolvedDate,
  });

  final String id;
  final RequestStatus requestStatus;
  final RequestType requestType;
  final String lastName;
  final String emailAddress;
  final String? buildingId;
  final String? buildingName;
  final String? unitId;
  final String? aptNumber;
  final String? firstName;
  final DateTime? createdDate;
  final DateTime? resolvedDate;
}
