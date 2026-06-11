

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../core/app_theme.dart';
import '../core/route_manager.dart';
import '../models/place_model.dart';
import '../services/location_service.dart';
import '../services/places_service.dart';
import '../database/db_service.dart';
import '../widgets/place_card.dart';
import 'place_detail_screen.dart';
import 'route_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final LocationService _locationService = LocationService();
  final PlacesService _placesService = PlacesService();
  final DbService _db = DbService();

  // Harita kontrolcüsü
  GoogleMapController? _mapController;

  // Durum değişkenleri
  LatLng? _center; 
  int _radius = 5000; 
  List<PlaceModel> _places = [];
  bool _isLoading = false;
  String? _errorMsg;

  // Aktif seçili kategoriler
  final Set<String> _selectedTypes = {'tourist_attraction', 'museum'};

  final Set<Marker> _markers = {};
  final Set<Circle> _circles = {};

  
  final TextEditingController _searchCtrl = TextEditingController();

 
  final ValueNotifier<List<PlaceModel>> _selectedRoute =
      routeManager.selectedPlaces;
  @override
  void initState() {
    super.initState();
    _initLocation(); // Uygulama açılınca konumu al
  }



  //GPS konumunu al ve haritayı merkeze taşı
  Future<void> _initLocation() async {
    setState(() => _isLoading = true);
    try {
      final pos = await _locationService.getCurrentPosition();
      final latlng = LatLng(pos.latitude, pos.longitude);
      setState(() {
        _center = latlng;
      });
      routeManager.setStartPoint(latlng);
      _mapController?.animateCamera(CameraUpdate.newLatLngZoom(latlng, 13));
      await _searchNearby();
    } catch (e) {
      setState(() => _errorMsg = e.toString());
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Adres metnini koordinata çevir ve yakındaki yerleri ara
  Future<void> _searchFromAddress() async {
    final query = _searchCtrl.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });

    final coords = await _placesService.geocodeAddress(query);
    if (coords == null) {
      setState(() {
        _errorMsg = 'Adres bulunamadı. Lütfen daha açık bir adres deneyin.';
        _isLoading = false;
      });
      return;
    }

    final latlng = LatLng(coords['lat']!, coords['lng']!);
    setState(() => _center = latlng);
    routeManager.setStartPoint(latlng);
    _mapController?.animateCamera(CameraUpdate.newLatLngZoom(latlng, 13));

    // Geçmişe kaydet
    await _db.saveSearchHistory(
      query: query,
      lat: latlng.latitude,
      lng: latlng.longitude,
      radius: _radius,
    );

    await _searchNearby();
  }

  // Mevcut merkez ve yarıçap ile yakındaki yerleri çek
  Future<void> _searchNearby() async {
    if (_center == null) return;

    setState(() {
      _isLoading = true;
      _places = [];
      _markers.clear();
    });

    final places = await _placesService.getNearbyPlaces(
      lat: _center!.latitude,
      lng: _center!.longitude,
      radius: _radius,
      types: _selectedTypes.toList(),
    );

    // Favorileri DB'den kontrol et
    for (final p in places) {
      p.isFavorite = await _db.isFavorite(p.placeId);
    }

    // Harita markerlarını oluştur
    final newMarkers = <Marker>{
     
      Marker(
        markerId: const MarkerId('center'),
        position: _center!,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        infoWindow: const InfoWindow(title: 'Arama Merkezi'),
      ),
     
      ...places.asMap().entries.map(
            (entry) => Marker(
              markerId: MarkerId(entry.value.placeId),
              position: LatLng(entry.value.lat, entry.value.lng),
              icon: BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueOrange),
              infoWindow: InfoWindow(
                title: entry.value.name,
                snippet: entry.value.distanceKm != null
                    ? '${entry.value.distanceKm!.toStringAsFixed(1)} km'
                    : '',
              ),
              onTap: () => _openDetail(entry.value),
            ),
          ),
    };

    
    final circle = Circle(
      circleId: const CircleId('radius'),
      center: _center!,
      radius: _radius.toDouble(),
      fillColor: AppTheme.primary.withOpacity(0.07),
      strokeColor: AppTheme.primary.withOpacity(0.4),
      strokeWidth: 1,
    );

    setState(() {
      _places = places;
      _markers.addAll(newMarkers);
      _circles
        ..clear()
        ..add(circle);
      _isLoading = false;
    });
  }


  void _openDetail(PlaceModel place) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlaceDetailScreen(
          places: _places,
          initialIndex: _places.indexOf(place),
          center: _center!,
        ),
      ),
    );
  }

  void _openRoute() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RouteScreen()),
    );
  }

  Future<void> _toggleFavorite(PlaceModel place) async {
    await _db.toggleFavorite(place);
    setState(() => place.isFavorite = !place.isFavorite);
  }

  

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          _buildMap(),
          SafeArea(child: _buildSearchPanel()),
           Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildBottomSheet(),
          ),
        ],
      ),
    );
  }

  /// Google Harita widget'ı
  Widget _buildMap() {
    return GoogleMap(
      initialCameraPosition: CameraPosition(
        target:
            _center ?? const LatLng(41.0082, 28.9784), // İstanbul varsayılan
        zoom: 13,
      ),
      markers: _markers,
      circles: _circles,
      myLocationEnabled: true,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      onMapCreated: (ctrl) => _mapController = ctrl,
      onTap: (latlng) {
        // Haritaya dokununca o noktadan ara
        setState(() => _center = latlng);
        _searchNearby();
      },
    );
  }

  // Üst arama ve filtre paneli
  Widget _buildSearchPanel() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                const SizedBox(width: 12),
                const Icon(Icons.search_rounded, color: AppTheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Adres veya şehir girin...',
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 14),
                    ),
                    onSubmitted: (_) => _searchFromAddress(),
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
                // GPS butonu
                IconButton(
                  icon: const Icon(Icons.my_location_rounded,
                      color: AppTheme.primary),
                  onPressed: _initLocation,
                  tooltip: 'Konumuma git',
                ),
                // Ara butonu
                Container(
                  margin: const EdgeInsets.only(right: 6),
                  child: ElevatedButton(
                    onPressed: _searchFromAddress,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Ara', style: TextStyle(fontSize: 13)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _buildRadiusSelector(),
          const SizedBox(height: 8),
          _buildCategoryChips(),
        ],
      ),
    );
  }

  /// Yarıçap slider'ı
  Widget _buildRadiusSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 8),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.radar_rounded, color: AppTheme.primary, size: 18),
          const SizedBox(width: 8),
          Text(
            'Yarıçap: ${_radius >= 1000 ? "${(_radius / 1000).toStringAsFixed(0)} km" : "$_radius m"}',
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          Expanded(
            child: Slider(
              value: _radius.toDouble(),
              min: AppConstants.minRadius.toDouble(),
              max: AppConstants.maxRadius.toDouble(),
              divisions: 99,
              activeColor: AppTheme.primary,
              inactiveColor: AppTheme.primary.withOpacity(0.2),
              onChanged: (v) => setState(() => _radius = v.round()),
              onChangeEnd: (_) => _searchNearby(), // Sürükleme bitince ara
            ),
          ),
        ],
      ),
    );
  }

  /// Yatay kaydırılabilir kategori chipleri
  Widget _buildCategoryChips() {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: AppConstants.categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final cat = AppConstants.categories[i];
          final selected = _selectedTypes.contains(cat.id);
          return GestureDetector(
            onTap: () {
              setState(() {
                if (selected) {
                  _selectedTypes.remove(cat.id);
                } else {
                  _selectedTypes.add(cat.id);
                }
              });
              _searchNearby();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: selected ? AppTheme.primary : Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.08), blurRadius: 6),
                ],
              ),
              child: Text(
                '${cat.icon} ${cat.label}',
                style: TextStyle(
                  color: selected ? Colors.white : AppTheme.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBottomSheet() {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.45,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
              color: Colors.black12, blurRadius: 20, offset: Offset(0, -4))
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Başlık
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ValueListenableBuilder<List<PlaceModel>>(
              valueListenable: _selectedRoute,
              builder: (_, selected, __) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        _isLoading
                            ? 'Aranıyor...'
                            : '${_places.length} yer bulundu • ${selected.length} rota seçildi',
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (_places.isNotEmpty)
                      TextButton.icon(
                        icon: const Icon(Icons.route_rounded, size: 16),
                        label: Text(
                          selected.isEmpty ? 'Rotayı Aç' : 'Rotayı Gör',
                          style: const TextStyle(fontSize: 13),
                        ),
                        onPressed: selected.isEmpty ? _openRoute : _openRoute,
                      ),
                  ],
                );
              },
            ),
          ),
          Flexible(
            child: _isLoading
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(color: AppTheme.primary),
                    ),
                  )
                : _errorMsg != null
                    ? _buildError()
                    : _places.isEmpty
                        ? _buildEmpty()
                        : ListView.builder(
                            padding: const EdgeInsets.only(bottom: 12),
                            itemCount: _places.length,
                            itemBuilder: (_, i) => PlaceCard(
                              place: _places[i],
                              routeOrder: i + 1,
                              routeSelected: routeManager.contains(_places[i]),
                              onRouteTap: () {
                                routeManager.togglePlace(_places[i]);
                                setState(() {});
                              },
                              onTap: () => _openDetail(_places[i]),
                              onFavoriteTap: () => _toggleFavorite(_places[i]),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.error_outline_rounded,
                color: AppTheme.error, size: 40),
            const SizedBox(height: 8),
            Text(_errorMsg!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.error)),
            const SizedBox(height: 12),
            ElevatedButton(
                onPressed: _initLocation, child: const Text('Tekrar Dene')),
          ],
        ),
      );

  Widget _buildEmpty() => const Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(Icons.explore_off_rounded,
                color: AppTheme.textSecondary, size: 40),
            SizedBox(height: 8),
            Text(
              'Bu alanda gezi yeri bulunamadı.\nYarıçapı büyütmeyi veya kategori eklemeyi deneyin.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
          ],
        ),
      );
}
