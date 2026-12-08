class UserModel {
  final String id;
  final String fullName;
  final String email;
  final String? phoneNumber;
  final String? profilePicture;
  final bool isEmailVerified;
  final String? accessToken;
  final String? refreshToken;
  final DateTime? createdAt;

  const UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    this.phoneNumber,
    this.profilePicture,
    this.isEmailVerified = false,
    this.accessToken,
    this.refreshToken,
    this.createdAt,
  });

  /// Supports two response shapes:
  ///   Shape A — Django Simple JWT: { "access": "...", "refresh": "...", "user": { ... } }
  ///   Shape B — Flat:              { "id": 1, "email": "...", "access_token": "..." }
  factory UserModel.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : json;

    final access = json['access'] as String? ??
        json['access_token'] as String? ??
        userMap['access_token'] as String?;

    final refresh = json['refresh'] as String? ??
        json['refresh_token'] as String? ??
        userMap['refresh_token'] as String?;

    return UserModel(
      id: userMap['id']?.toString() ?? '',
      fullName: userMap['full_name'] as String? ??
          userMap['name'] as String? ??
          '${userMap['first_name'] ?? ''} ${userMap['last_name'] ?? ''}'.trim(),
      email: userMap['email'] as String? ?? '',
      phoneNumber: userMap['phone_number'] as String?,
      profilePicture: userMap['picture'] as String? ??
          userMap['profile_picture'] as String? ??
          userMap['avatar'] as String?,
      isEmailVerified: userMap['is_email_verified'] as bool? ??
          userMap['is_verified'] as bool? ??
          false,
      accessToken: access,
      refreshToken: refresh,
      createdAt: userMap['created_at'] != null
          ? DateTime.tryParse(userMap['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'full_name': fullName,
        'email': email,
        if (phoneNumber != null) 'phone_number': phoneNumber,
        if (profilePicture != null) 'profile_picture': profilePicture,
        'is_email_verified': isEmailVerified,
        if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      };

  UserModel copyWith({
    String? id,
    String? fullName,
    String? email,
    String? phoneNumber,
    String? profilePicture,
    bool? isEmailVerified,
    String? accessToken,
    String? refreshToken,
    DateTime? createdAt,
  }) =>
      UserModel(
        id: id ?? this.id,
        fullName: fullName ?? this.fullName,
        email: email ?? this.email,
        phoneNumber: phoneNumber ?? this.phoneNumber,
        profilePicture: profilePicture ?? this.profilePicture,
        isEmailVerified: isEmailVerified ?? this.isEmailVerified,
        accessToken: accessToken ?? this.accessToken,
        refreshToken: refreshToken ?? this.refreshToken,
        createdAt: createdAt ?? this.createdAt,
      );

  @override
  String toString() => 'UserModel(id: $id, name: $fullName, email: $email)';
}
