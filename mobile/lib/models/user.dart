class AppUser {
  final int id;
  final String email;
  final String? displayName;
  final bool isAdmin;

  AppUser({
    required this.id,
    required this.email,
    this.displayName,
    this.isAdmin = false,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: (json['id'] as num).toInt(),
      email: json['email'] as String,
      displayName: json['displayName'] as String?,
      isAdmin: (json['isAdmin'] as bool?) ?? false,
    );
  }

  String get display => displayName?.isNotEmpty == true ? displayName! : email;
}
