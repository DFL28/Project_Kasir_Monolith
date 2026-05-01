enum UserRole { owner, admin, karyawan }

class User {
  final String id;
  String name;
  String username;
  String password;
  UserRole role;
  double baseSalary;
  double kasbon;
  String? profileImageUrl;
  DateTime joinDate;
  String? branchId;

  User({
    required this.id,
    required this.name,
    required this.username,
    required this.password,
    required this.role,
    this.baseSalary = 0.0,
    this.kasbon = 0.0,
    this.profileImageUrl,
    required this.joinDate,
    this.branchId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'username': username,
      'password': password,
      'role': role.index,
      'baseSalary': baseSalary,
      'kasbon': kasbon,
      'profileImageUrl': profileImageUrl,
      'joinDate': joinDate.toIso8601String(),
      'branchId': branchId,
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'],
      name: map['name'],
      username: map['username'],
      password: map['password'],
      role: UserRole.values[map['role'] ?? 2],
      baseSalary: (map['baseSalary'] as num?)?.toDouble() ?? 0.0,
      kasbon: (map['kasbon'] as num?)?.toDouble() ?? 0.0,
      profileImageUrl: map['profileImageUrl'],
      joinDate: map['joinDate'] != null ? DateTime.parse(map['joinDate']) : DateTime.now(),
      branchId: map['branchId'],
    );
  }
}

