class User {
  final String id;
  final String email;
  final String fullName;
  final String role;

  const User({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
  });

  bool get isEmployer => role == 'employer';

  String? get companyId => isEmployer ? id : null;
}