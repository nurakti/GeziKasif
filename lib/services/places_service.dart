
import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../core/app_theme.dart';
import '../models/place_model.dart';

class PlacesService {
  final String _apiKey = AppConstants.googleApiKey;
  final String _baseUrl = 'https://maps.googleapis.com/maps/api/place';


  /// Belirtilen koordinat ve yarıçap içindeki gezi yerlerini getir
  Future<List<PlaceModel>> getNearbyPlaces({
    required double lat,
    required double lng,
    required int radius,
    List<String> types = const ['tourist_attraction'],
    String? keyword,
  }) async {
    final allPlaces = <PlaceModel>[];

    // Her kategori için ayrı istek gönder (tekrarları placeId ile filtrele)
    for (final type in types) {
      final places = await _fetchNearby(
        lat: lat,
        lng: lng,
        radius: radius,
        type: type,
        keyword: keyword,
      );
      for (final p in places) {
        if (!allPlaces.any((x) => x.placeId == p.placeId)) {
          allPlaces.add(p);
        }
      }
    }

    // Kullanıcıya mesafeyi hesapla ve en yakından en uzağa sırala
    for (final place in allPlaces) {
      place.distanceKm = _haversine(lat, lng, place.lat, place.lng);
    }
    allPlaces.sort((a, b) => (a.distanceKm ?? 0).compareTo(b.distanceKm ?? 0));

    return allPlaces;
  }

  /// Google Places Nearby Search isteği
  Future<List<PlaceModel>> _fetchNearby({
    required double lat,
    required double lng,
    required int radius,
    required String type,
    String? keyword,
  }) async {
    final params = {
      'location': '$lat,$lng',
      'radius': radius.toString(),
      'type': type,
      'language': 'tr',
      'key': _apiKey,
      if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
    };

    final uri = Uri.parse('$_baseUrl/nearbysearch/json').replace(queryParameters: params);

    try {
      final response = await http.get(uri);
      if (response.statusCode != 200) return [];

      final data = jsonDecode(response.body) as Map;
      if (data['status'] != 'OK') return [];

      final results = data['results'] as List;
      return results.map((json) => PlaceModel.fromGoogleJson(json)).toList();
    } catch (e) {
      return [];
    }
  }



  /// Belirli bir yer için tam detayları getir (web sitesi, telefon, saatler)
  Future<PlaceModel?> getPlaceDetails(PlaceModel place) async {
    final params = {
      'place_id': place.placeId,
      'fields': 'name,formatted_address,website,formatted_phone_number,opening_hours,photos,rating,user_ratings_total',
      'language': 'tr',
      'key': _apiKey,
    };

    final uri = Uri.parse('$_baseUrl/details/json').replace(queryParameters: params);

    try {
      final response = await http.get(uri);
      if (response.statusCode != 200) return null;

      final data = jsonDecode(response.body) as Map;
      if (data['status'] != 'OK') return null;

      final result = data['result'] as Map<String, dynamic>;
      final hours = result['opening_hours'];
      final hoursText = hours != null
          ? (hours['weekday_text'] as List?)?.join('\n')
          : null;

      // Var olan model'i detaylarla güncelle
      return PlaceModel(
        placeId: place.placeId,
        name: result['name'] ?? place.name,
        address: result['formatted_address'] ?? place.address,
        lat: place.lat,
        lng: place.lng,
        rating: (result['rating'] ?? place.rating).toDouble(),
        userRatingsTotal: result['user_ratings_total'] ?? place.userRatingsTotal,
        photoRef: (result['photos'] as List?)?.isNotEmpty == true
            ? result['photos'][0]['photo_reference']
            : place.photoRef,
        types: place.types,
        isOpen: hours?['open_now'] ?? place.isOpen,
        distanceKm: place.distanceKm,
        isFavorite: place.isFavorite,
        website: result['formatted_phone_number'],   // website alanı için
        phoneNumber: result['formatted_phone_number'],
        openingHours: hoursText,
      );
    } catch (e) {
      return null;
    }
  }

 

  /// Metin adresini koordinata çevir
  Future<Map<String, double>?> geocodeAddress(String address) async {
    final params = {
      'address': address,
      'language': 'tr',
      'key': _apiKey,
    };

    final uri = Uri.parse('https://maps.googleapis.com/maps/api/geocode/json')
        .replace(queryParameters: params);

    try {
      final response = await http.get(uri);
      final data = jsonDecode(response.body) as Map;
      if (data['status'] != 'OK') return null;

      final loc = data['results'][0]['geometry']['location'];
      return {'lat': loc['lat'].toDouble(), 'lng': loc['lng'].toDouble()};
    } catch (e) {
      return null;
    }
  }

 
  double _haversine(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0; // Dünya yarıçapı km
    final dLat = _toRad(lat2 - lat1);
    final dLng = _toRad(lng2 - lng1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRad(lat1)) * cos(_toRad(lat2)) * sin(dLng / 2) * sin(dLng / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return r * c;
  }

  double _toRad(double deg) => deg * pi / 180;
}
