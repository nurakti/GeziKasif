
class UserProfile {
  final int? id;
  final String name;
  final String email;
  final String? avatarPath;
  final int totalVisits;        // Toplam ziyaret edilen yer
  final int totalRoutes;        // Oluşturulan rota sayısı
  final double totalKm;         
  final String preferredRadius;
  final List<String> favoriteTypes; 

  UserProfile({
    this.id,
    this.name = 'Gezgin',
    this.email = '',
    this.avatarPath,
    this.totalVisits = 0,
    this.totalRoutes = 0,
    this.totalKm = 0,
    this.preferredRadius = '5000',
    this.favoriteTypes = const [],
  });

  factory UserProfile.fromDb(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'],
      name: map['name'] ?? 'Gezgin',
      email: map['email'] ?? '',
      avatarPath: map['avatar_path'],
      totalVisits: map['total_visits'] ?? 0,
      totalRoutes: map['total_routes'] ?? 0,
      totalKm: (map['total_km'] ?? 0).toDouble(),
      preferredRadius: map['preferred_radius'] ?? '5000',
      favoriteTypes: (map['favorite_types'] as String? ?? '').split(','),
    );
  }

  Map<String, dynamic> toDb() => {
        'id': id,
        'name': name,
        'email': email,
        'avatar_path': avatarPath,
        'total_visits': totalVisits,
        'total_routes': totalRoutes,
        'total_km': totalKm,
        'preferred_radius': preferredRadius,
        'favorite_types': favoriteTypes.join(','),
      };

  UserProfile copyWith({
    String? name,
    String? email,
    String? avatarPath,
    int? totalVisits,
    int? totalRoutes,
    double? totalKm,
    String? preferredRadius,
    List<String>? favoriteTypes,
  }) {
    return UserProfile(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      avatarPath: avatarPath ?? this.avatarPath,
      totalVisits: totalVisits ?? this.totalVisits,
      totalRoutes: totalRoutes ?? this.totalRoutes,
      totalKm: totalKm ?? this.totalKm,
      preferredRadius: preferredRadius ?? this.preferredRadius,
      favoriteTypes: favoriteTypes ?? this.favoriteTypes,
    );
  }
}
