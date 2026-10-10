class UserModel {
  final int id;
  final String name;
  final String email;
  final String role; // 'client' | 'trainer' | 'club_manager' | 'super_admin'
  final String? phone;
  final String? avatar;
  final String? birthDate;
  final String? gender;
  final Map<String, dynamic>? healthData;
  final String? token; // Optional auth token attached upon login/registration

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.avatar,
    this.birthDate,
    this.gender,
    this.healthData,
    this.token,
  });

  bool get isTrainer => role == 'trainer';
  bool get isClient => role == 'client';
  bool get isAdmin => role == 'super_admin' || role == 'club_manager';
  String get uid => id.toString();
  String get displayName => name;

  factory UserModel.fromJson(Map<String, dynamic> json, {String? token}) {
    return UserModel(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id'].toString()) ?? 0,
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? 'client',
      phone: json['phone'] as String?,
      avatar: json['avatar'] as String?,
      birthDate: json['birth_date'] as String?,
      gender: json['gender'] as String?,
      healthData: json['health_data'] is Map<String, dynamic>
          ? json['health_data'] as Map<String, dynamic>
          : null,
      token: token ?? json['token'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role,
    'phone': phone,
    'avatar': avatar,
    'birth_date': birthDate,
    'gender': gender,
    'health_data': healthData,
  };

  UserModel copyWith({
    int? id,
    String? name,
    String? email,
    String? role,
    String? phone,
    String? avatar,
    String? birthDate,
    String? gender,
    Map<String, dynamic>? healthData,
    String? token,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      avatar: avatar ?? this.avatar,
      birthDate: birthDate ?? this.birthDate,
      gender: gender ?? this.gender,
      healthData: healthData ?? this.healthData,
      token: token ?? this.token,
    );
  }
}
