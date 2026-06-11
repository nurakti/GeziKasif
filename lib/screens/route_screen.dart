import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/app_theme.dart';
import '../core/route_manager.dart';
import '../models/place_model.dart';
import '../database/db_service.dart';

class RouteScreen extends StatefulWidget {
  const RouteScreen({super.key});

  @override
  State<RouteScreen> createState() => _RouteScreenState();
}

class _RouteScreenState extends State<RouteScreen> {
  final DbService _db = DbService();
  List<PlaceModel> _route = [];
  int _selectedIndex = 0;
  late ValueNotifier<List<PlaceModel>> _selectedPlaces;
  LatLng? _startPoint;
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};

  @override
  void initState() {
    super.initState();
    _selectedPlaces = routeManager.selectedPlaces;
    _selectedPlaces.addListener(_refreshRoute);
    _refreshRoute();
  }

  @override
  void dispose() {
    _selectedPlaces.removeListener(_refreshRoute);
    super.dispose();
  }

  void _refreshRoute() {
    setState(() {
      _startPoint = routeManager.startPoint;
      _route = routeManager.buildRoute();
      if (_selectedIndex >= _route.length) {
        _selectedIndex = _route.isEmpty ? 0 : _route.length - 1;
      }
      _buildMapOverlays();
    });
  }

  Future<void> _openFullRoute() async {
    if (_route.isEmpty || _startPoint == null) return;
    final waypoints = _route
        .take(_route.length - 1)
        .map((p) => '${p.lat},${p.lng}')
        .join('|');
    final destination = _route.last;
    final url = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&origin=${_startPoint!.latitude},${_startPoint!.longitude}'
      '&destination=${destination.lat},${destination.lng}'
      '&waypoints=$waypoints'
      '&travelmode=driving',
    );
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
      await _db.incrementStats(routes: 1, visits: _route.length);
    }
  }

  void _buildMapOverlays() {
    final markers = <Marker>{};

    if (_startPoint != null) {
      markers.add(Marker(
        markerId: const MarkerId('start'),
        position: _startPoint!,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        infoWindow: const InfoWindow(title: 'Başlangıç Noktası'),
      ));
    }

    for (int i = 0; i < _route.length; i++) {
      final place = _route[i];
      markers.add(Marker(
        markerId: MarkerId(place.placeId),
        position: LatLng(place.lat, place.lng),
        icon: BitmapDescriptor.defaultMarkerWithHue(
          i == _selectedIndex
              ? BitmapDescriptor.hueViolet
              : BitmapDescriptor.hueOrange,
        ),
        infoWindow: InfoWindow(title: '${i + 1}. ${place.name}'),
        onTap: () {
          setState(() {
            _selectedIndex = i;
          });
          _mapController?.animateCamera(
            CameraUpdate.newLatLngZoom(LatLng(place.lat, place.lng), 14),
          );
        },
      ));
    }

    _markers = markers;
    _polylines = {
      Polyline(
        polylineId: const PolylineId('route'),
        points: [
          if (_startPoint != null) _startPoint!,
          ..._route.map((p) => LatLng(p.lat, p.lng)),
        ],
        color: AppTheme.primary,
        width: 4,
        jointType: JointType.round,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
      ),
    };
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

  String _segmentDistanceText(int index) {
    if (_startPoint == null) return '-';
    final distance = _segmentDistance(index);
    if (distance < 1) {
      return '${(distance * 1000).toInt()} m';
    }
    return '${distance.toStringAsFixed(1)} km';
  }

  double _segmentDistance(int index) {
    if (_startPoint == null) return 0;
    final LatLng origin = index == 0
        ? _startPoint!
        : LatLng(_route[index - 1].lat, _route[index - 1].lng);
    final destination = _route[index];
    return _distanceKm(
      origin.latitude,
      origin.longitude,
      destination.lat,
      destination.lng,
    );
  }

  void _fitBounds() {
    if (_route.isEmpty || _startPoint == null) return;
    final allPoints = [
      _startPoint!,
      ..._route.map((p) => LatLng(p.lat, p.lng)),
    ];
    final minLat =
        allPoints.map((p) => p.latitude).reduce((a, b) => a < b ? a : b);
    final maxLat =
        allPoints.map((p) => p.latitude).reduce((a, b) => a > b ? a : b);
    final minLng =
        allPoints.map((p) => p.longitude).reduce((a, b) => a < b ? a : b);
    final maxLng =
        allPoints.map((p) => p.longitude).reduce((a, b) => a > b ? a : b);
    _mapController?.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat - 0.005, minLng - 0.005),
          northeast: LatLng(maxLat + 0.005, maxLng + 0.005),
        ),
        50,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Rotanız'),
        actions: [
          IconButton(
            icon: const Icon(Icons.clear_all_rounded),
            tooltip: 'Rotayı temizle',
            onPressed: () {
              routeManager.clear();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(flex: 4, child: _buildRouteMap()),
          Expanded(flex: 5, child: _buildRouteDetail()),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: ElevatedButton.icon(
            icon: const Icon(Icons.navigation_rounded),
            label: const Text('Google Harita’da Aç'),
            onPressed:
                _route.isEmpty || _startPoint == null ? null : _openFullRoute,
          ),
        ),
      ),
    );
  }

  Widget _buildRouteMap() {
    return Container(
      color: Colors.white,
      child: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _startPoint ?? const LatLng(41.0082, 28.9784),
              zoom: 12,
            ),
            markers: _markers,
            polylines: _polylines,
            onMapCreated: (ctrl) {
              _mapController = ctrl;
              Future.delayed(const Duration(milliseconds: 300), _fitBounds);
            },
            zoomControlsEnabled: false,
            myLocationButtonEnabled: false,
          ),
          Positioned(
            top: 12,
            right: 12,
            child: FloatingActionButton.small(
              heroTag: 'fit_bounds',
              backgroundColor: Colors.white,
              onPressed: _fitBounds,
              child: const Icon(Icons.fit_screen_rounded,
                  color: AppTheme.primary, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteDetail() {
    if (_route.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.route_outlined,
                  size: 48, color: AppTheme.textSecondary),
              SizedBox(height: 14),
              Text(
                'Rotaya eklenmiş bir yer yok. Harita ekranına dönüp yer seçin.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 16),
      itemCount: _route.length,
      itemBuilder: (_, index) {
        final place = _route[index];
        final current = index == _selectedIndex;
        return ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          tileColor:
              current ? AppTheme.primary.withOpacity(0.08) : Colors.white,
          leading: CircleAvatar(
            backgroundColor:
                current ? AppTheme.primary : AppTheme.primary.withOpacity(0.12),
            child: Text('${index + 1}',
                style: TextStyle(
                    color: current ? Colors.white : AppTheme.primary)),
          ),
          title: Text(place.name,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(place.address, maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Text(
                index == 0
                    ? 'Başlangıca ${_segmentDistanceText(index)}'
                    : 'Önceki noktaya ${_segmentDistanceText(index)}',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          onTap: () {
            setState(() => _selectedIndex = index);
            _mapController?.animateCamera(
              CameraUpdate.newLatLngZoom(LatLng(place.lat, place.lng), 14),
            );
          },
        );
      },
    );
  }
}
