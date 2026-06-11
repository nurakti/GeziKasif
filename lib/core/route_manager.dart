import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/place_model.dart';

class RouteManager {
  RouteManager._internal();

  static final RouteManager instance = RouteManager._internal();

  final ValueNotifier<List<PlaceModel>> selectedPlaces = ValueNotifier([]);
  LatLng? startPoint;

  void setStartPoint(LatLng point) {
    startPoint = point;
  }

  bool contains(PlaceModel place) {
    return selectedPlaces.value.any((p) => p.placeId == place.placeId);
  }

  void togglePlace(PlaceModel place) {
    final current = List<PlaceModel>.from(selectedPlaces.value);
    final index = current.indexWhere((p) => p.placeId == place.placeId);
    if (index >= 0) {
      current.removeAt(index);
    } else {
      current.add(place);
    }
    selectedPlaces.value = current;
  }

  void clear() {
    selectedPlaces.value = [];
  }

  List<PlaceModel> buildRoute() {
    if (startPoint == null || selectedPlaces.value.isEmpty) {
      return selectedPlaces.value;
    }

    final remaining = List<PlaceModel>.from(selectedPlaces.value);
    final route = <PlaceModel>[];
    LatLng current = startPoint!;

    while (remaining.isNotEmpty) {
      remaining.sort((a, b) {
        final da =
            _distanceKm(current.latitude, current.longitude, a.lat, a.lng);
        final db =
            _distanceKm(current.latitude, current.longitude, b.lat, b.lng);
        return da.compareTo(db);
      });
      final next = remaining.removeAt(0);
      route.add(next);
      current = LatLng(next.lat, next.lng);
    }

    return route;
  }

  double _distanceKm(double lat1, double lng1, double lat2, double lng2) {
    const earthRadius = 6371.0;
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lng2 - lng1);
    final a = (sin(dLat / 2) * sin(dLat / 2)) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            (sin(dLon / 2) * sin(dLon / 2));
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  double _toRadians(double degrees) => degrees * (pi / 180.0);
}

final routeManager = RouteManager.instance;
