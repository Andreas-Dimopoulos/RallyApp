class UserModel {
  final int id;
  final String username;
  final String passwordHash;
  final String createdAt;
  final String? lastLogin;

  const UserModel({
    required this.id,
    required this.username,
    required this.passwordHash,
    required this.createdAt,
    this.lastLogin,
  });

  factory UserModel.fromMap(Map<String, dynamic> m) => UserModel(
        id: m['id'] as int,
        username: m['username'] as String,
        passwordHash: m['password_hash'] as String,
        createdAt: m['created_at'] as String,
        lastLogin: m['last_login'] as String?,
      );

  Map<String, dynamic> toMap() => {
        if (id != 0) 'id': id,
        'username': username,
        'password_hash': passwordHash,
        'created_at': createdAt,
        'last_login': lastLogin,
      };
}
