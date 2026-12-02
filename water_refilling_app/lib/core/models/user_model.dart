import '../providers/app_provider.dart' show UserRole;

class UserModel {
  final int? id;
  final String username;
  final String password;
  final UserRole role;
  final int? riderId;

  UserModel({
    this.id,
    required this.username,
    required this.password,
    required this.role,
    this.riderId,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'username': username,
        'password': password,
        'role': role.name,
        'rider_id': riderId,
      };

  factory UserModel.fromMap(Map<String, dynamic> map) => UserModel(
        id: map['id'],
        username: map['username'] as String,
        password: map['password'] as String,
        role: UserRole.values.firstWhere(
          (r) => r.name == map['role'],
          orElse: () => UserRole.rider,
        ),
        riderId: map['rider_id'] as int?,
      );

  UserModel copyWith({String? username, String? password, UserRole? role}) =>
      UserModel(
        id: id,
        username: username ?? this.username,
        password: password ?? this.password,
        role: role ?? this.role,
        riderId: riderId,
      );
}
