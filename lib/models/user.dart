class AppUser {
  final String id; // UUID
  final String email;
  final String fullName;
  final String? phoneNumber;
  final String userType; // 'user', 'staff', or 'admin'
  final DateTime createdAt;

  AppUser({
    required this.id,
    required this.email,
    required this.fullName,
    this.phoneNumber,
    required this.userType,
    required this.createdAt,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'],
        email: json['email'],
        fullName: json['full_name'],
        phoneNumber: json['phone_number'],
        userType: json['user_type'],
        createdAt: DateTime.parse(json['created_at']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'full_name': fullName,
        'phone_number': phoneNumber,
        'user_type': userType,
        'created_at': createdAt.toIso8601String(),
      };

  bool get isStaff => userType == 'staff' || userType == 'admin';
  bool get isAdmin => userType == 'admin';
}