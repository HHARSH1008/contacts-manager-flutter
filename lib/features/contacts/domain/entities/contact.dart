class Contact {
  final int id;
  final int? remoteId;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String? image;
  final bool isSynced;

  const Contact({
    required this.id,
    this.remoteId,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    this.image,
    required this.isSynced,
  });

  String get fullName => '$firstName $lastName'.trim();
}