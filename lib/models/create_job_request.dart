// models/create_job_request.dart
class CreateJobRequest {
  final String title;
  final String companyId;
  final DateTime expiresAt;
  final String location;
  final String description;
  final String type; // maps to JobType enum server-side: 'FullTime', 'PartTime', 'Contract', 'Internship'
  final double? salaryMin;
  final double? salaryMax;

  const CreateJobRequest({
    required this.title,
    required this.companyId,
    required this.expiresAt,
    required this.location,
    required this.description,
    required this.type,
    this.salaryMin,
    this.salaryMax,
  });

  Map<String, dynamic> toJson() => {
    'title': title,
    'companyId': companyId,
    'expiresAt': expiresAt.toIso8601String(),
    'location': location,
    'description': description,
    'type': type,
    if (salaryMin != null) 'salaryMin': salaryMin,
    if (salaryMax != null) 'salaryMax': salaryMax,
  };
}