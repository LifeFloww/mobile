class User {
  final int id;
  final String email;
  final String nom;
  final String prenom;
  final String telephone;
  final String role;

  User({
    required this.id,
    required this.email,
    required this.nom,
    required this.prenom,
    required this.telephone,
    required this.role,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      // Robuste : accepte int ou String pour l'id
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      email: json['email']?.toString() ?? '',
      nom: json['nom']?.toString() ?? '',
      prenom: json['prenom']?.toString() ?? '',
      telephone: json['telephone']?.toString() ?? '',
      role: json['role']?.toString() ?? 'USER',
    );
  }

  User copyWith({
    int? id,
    String? email,
    String? nom,
    String? prenom,
    String? telephone,
    String? role,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      nom: nom ?? this.nom,
      prenom: prenom ?? this.prenom,
      telephone: telephone ?? this.telephone,
      role: role ?? this.role,
    );
  }

  String get fullName => '$prenom $nom';

  bool get isDonneur => role == 'USER';
  bool get isAdmin => role == 'ADMIN';
  bool get isSuperAdmin => role == 'SUPER_ADMIN';
}
