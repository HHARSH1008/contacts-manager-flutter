
class ContactApiModel {
  final int id;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String image;

  const ContactApiModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.image,
  });

  factory ContactApiModel.fromJson(Map<String, dynamic> json) {
    return ContactApiModel(
      id: json['id'] as int,
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      image: json['image'] as String? ?? '',
    );
  }
}

class ContactPageModel {
  final List<ContactApiModel> users;
  final int total;
  final int skip;
  final int limit;

  const ContactPageModel({
    required this.users,
    required this.total,
    required this.skip,
    required this.limit,
  });

  factory ContactPageModel.fromJson(Map<String, dynamic> json) {
    return ContactPageModel(
      users: (json['users'] as List<dynamic>)
          .map(
            (user) => ContactApiModel.fromJson(
              user as Map<String, dynamic>,
            ),
          )
          .toList(),
      total: json['total'] as int,
      skip: json['skip'] as int,
      limit: json['limit'] as int,
    );
  }
}
