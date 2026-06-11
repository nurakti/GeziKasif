class PlaceModel {
  final String placeId;
  final String name;
  final String address;
  final double lat;
  final double lng;
  final double rating;
  final int userRatingsTotal;
  final String? photoRef; // Google Places photo_reference
  final List<String> types;
  final bool isOpen;
  double? distanceKm; // Kullanıcıya olan mesafe
  bool isFavorite;
  String? website;
  String? phoneNumber;
  String? openingHours;

  PlaceModel({
    required this.placeId,
    required this.name,
    required this.address,
    required this.lat,
    required this.lng,
    this.rating = 0,
    this.userRatingsTotal = 0,
    this.photoRef,
    this.types = const [],
    this.isOpen = false,
    this.distanceKm,
    this.isFavorite = false,
    this.website,
    this.phoneNumber,
    this.openingHours,
  });

  /// Google Places API JSON'undan model oluştur
  factory PlaceModel.fromGoogleJson(Map<String, dynamic> json) {
    final loc = json['geometry']?['location'] ?? {};
    final photos = json['photos'] as List?;
    final types =
        (json['types'] as List?)?.map((e) => e.toString()).toList() ?? [];

    return PlaceModel(
      placeId: json['place_id'] ?? '',
      name: json['name'] ?? '',
      address: json['vicinity'] ?? json['formatted_address'] ?? '',
      lat: (loc['lat'] ?? 0).toDouble(),
      lng: (loc['lng'] ?? 0).toDouble(),
      rating: (json['rating'] ?? 0).toDouble(),
      userRatingsTotal: json['user_ratings_total'] ?? 0,
      photoRef: photos != null && photos.isNotEmpty
          ? photos[0]['photo_reference']
          : null,
      types: types,
      isOpen: json['opening_hours']?['open_now'] ?? false,
    );
  }

  /// SQLite'dan model oluştur
  factory PlaceModel.fromDb(Map<String, dynamic> map) {
    return PlaceModel(
      placeId: map['place_id'],
      name: map['name'],
      address: map['address'],
      lat: map['lat'],
      lng: map['lng'],
      rating: map['rating'] ?? 0.0,
      userRatingsTotal: map['user_ratings_total'] ?? 0,
      photoRef: map['photo_ref'],
      types: (map['types'] as String? ?? '').split(','),
      isOpen: (map['is_open'] ?? 0) == 1,
      isFavorite: (map['is_favorite'] ?? 0) == 1,
      website: map['website'],
      phoneNumber: map['phone_number'],
      openingHours: map['opening_hours'],
    );
  }

  /// SQLite'a kayıt için Map
  Map<String, dynamic> toDb() => {
        'place_id': placeId,
        'name': name,
        'address': address,
        'lat': lat,
        'lng': lng,
        'rating': rating,
        'user_ratings_total': userRatingsTotal,
        'photo_ref': photoRef,
        'types': types.join(','),
        'is_open': isOpen ? 1 : 0,
        'is_favorite': isFavorite ? 1 : 0,
        'website': website,
        'phone_number': phoneNumber,
        'opening_hours': openingHours,
      };

  // Harita için fotoğraf URL'i
  String? get photoUrl => photoRef != null
      ? 'https://maps.googleapis.com/maps/api/place/photo'
          '?maxwidth=800&photo_reference=$photoRef'
          '&key=API KEY ÇIKARTILMIŞTIR!!!'
      : null;

  String get primaryType {
    const labels = {
      'museum': 'Müze',
      'tourist_attraction': 'Turistik Alan',
      'church': 'Kilise',
      'mosque': 'Cami',
      'park': 'Park',
      'natural_feature': 'Doğal Alan',
      'art_gallery': 'Galeri',
      'zoo': 'Hayvanat Bahçesi',
      'amusement_park': 'Eğlence Parkı',
      'aquarium': 'Akvaryum',
    };
    for (final t in types) {
      if (labels.containsKey(t)) return labels[t]!;
    }
    return types.isNotEmpty ? types[0] : 'Gezi Yeri';
  }
}
