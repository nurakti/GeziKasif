

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/app_theme.dart';
import '../models/place_model.dart';
import '../database/db_service.dart';

class PlaceDetailScreen extends StatefulWidget {
  final List<PlaceModel> places;   
  final int initialIndex;          
  final LatLng center;             
  const PlaceDetailScreen({
    super.key,
    required this.places,
    required this.initialIndex,
    required this.center,
  });

  @override
  State<PlaceDetailScreen> createState() => _PlaceDetailScreenState();
}

class _PlaceDetailScreenState extends State<PlaceDetailScreen>
    with SingleTickerProviderStateMixin {
  final DbService _db = DbService();
  late TabController _tabCtrl;
  late int _selectedIndex;

  // Harita kontrolcüsü (rota sekmesinde)
  GoogleMapController? _mapCtrl;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
    _tabCtrl = TabController(length: 2, vsync: this);
    _buildRouteOverlay();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  PlaceModel get _current => widget.places[_selectedIndex];


  void _buildRouteOverlay() {
    final markers = <Marker>{
      Marker(
        markerId: const MarkerId('start'),
        position: widget.center,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        infoWindow: const InfoWindow(title: '📍 Başlangıç'),
      ),
    };

    for (int i = 0; i < widget.places.length; i++) {
      final p = widget.places[i];
      markers.add(Marker(
        markerId: MarkerId(p.placeId),
        position: LatLng(p.lat, p.lng),
        icon: BitmapDescriptor.defaultMarkerWithHue(
          i == _selectedIndex
              ? BitmapDescriptor.hueViolet
              : BitmapDescriptor.hueOrange,
        ),
        infoWindow: InfoWindow(title: '${i + 1}. ${p.name}'),
        onTap: () => setState(() => _selectedIndex = i),
      ));
    }

    // Rota çizgisi: merkez → yer 1 → yer 2 → ...
    final routePoints = [
      widget.center,
      ...widget.places.map((p) => LatLng(p.lat, p.lng)),
    ];

    final polyline = Polyline(
      polylineId: const PolylineId('route'),
      points: routePoints,
      color: AppTheme.primary,
      width: 4,
      patterns: [],
      jointType: JointType.round,
      endCap: Cap.roundCap,
      startCap: Cap.roundCap,
    );

    setState(() {
      _markers = markers;
      _polylines = {polyline};
    });
  }

  /// Favori durumunu değiştir
  Future<void> _toggleFavorite() async {
    await _db.toggleFavorite(_current);
    setState(() => _current.isFavorite = !_current.isFavorite);
  }

  /// Google Maps uygulamasında yol tarifi aç
  Future<void> _openNavigation() async {
    final url = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&destination=${_current.lat},${_current.lng}'
      '&travelmode=driving',
    );
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  /// Web sitesini aç
  Future<void> _openWebsite() async {
    if (_current.website == null) return;
    final url = Uri.parse(_current.website!);
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  /// Telefonu ara
  Future<void> _callPhone() async {
    if (_current.phoneNumber == null) return;
    final url = Uri.parse('tel:${_current.phoneNumber}');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [_buildSliverAppBar()],
        body: Column(
          children: [
            // Sekme çubuğu
            _buildTabBar(),
            Expanded(
              child: TabBarView(
                controller: _tabCtrl,
                children: [
                  _buildDetailTab(),
                  _buildRouteTab(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomActions(),
    );
  }


  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 240,
      pinned: true,
      backgroundColor: AppTheme.primary,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        IconButton(
          icon: Icon(
            _current.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: _current.isFavorite ? Colors.redAccent : Colors.white,
          ),
          onPressed: _toggleFavorite,
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          _current.name,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            shadows: [Shadow(color: Colors.black45, blurRadius: 8)],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        background: _current.photoUrl != null
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    _current.photoUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _placeholderBg(),
                  ),
                  // Gradient overlay
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black54],
                      ),
                    ),
                  ),
                ],
              )
            : _placeholderBg(),
      ),
    );
  }

  Widget _placeholderBg() => Container(
        decoration: const BoxDecoration(gradient: AppTheme.primaryGradient),
        child: const Center(
          child: Icon(Icons.photo_camera_outlined, color: Colors.white54, size: 48),
        ),
      );

  /// Detay / Rota sekme çubuğu
  Widget _buildTabBar() {
    return Container(
      color: Colors.white,
      child: TabBar(
        controller: _tabCtrl,
        labelColor: AppTheme.primary,
        unselectedLabelColor: AppTheme.textSecondary,
        indicatorColor: AppTheme.primary,
        indicatorWeight: 3,
        tabs: const [
          Tab(icon: Icon(Icons.info_outline_rounded, size: 18), text: 'Detaylar'),
          Tab(icon: Icon(Icons.route_rounded, size: 18), text: 'Rota'),
        ],
      ),
    );
  }



  Widget _buildDetailTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Puan ve durum
          _buildRatingRow(),
          const SizedBox(height: 16),
          // Adres
          _buildInfoTile(Icons.location_on_rounded, 'Adres', _current.address),
          // Mesafe
          if (_current.distanceKm != null)
            _buildInfoTile(
              Icons.near_me_rounded,
              'Mesafe',
              _current.distanceKm! < 1
                  ? '${(_current.distanceKm! * 1000).toInt()} metre'
                  : '${_current.distanceKm!.toStringAsFixed(2)} km',
            ),
          if (_current.openingHours != null)
            _buildInfoTile(Icons.schedule_rounded, 'Çalışma Saatleri', _current.openingHours!),
          if (_current.phoneNumber != null)
            _buildInfoTile(Icons.phone_rounded, 'Telefon', _current.phoneNumber!,
                onTap: _callPhone),
          if (_current.website != null)
            _buildInfoTile(Icons.language_rounded, 'Web Sitesi', _current.website!,
                onTap: _openWebsite, isLink: true),
          const SizedBox(height: 8),
          _buildCategories(),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildRatingRow() {
    return Row(
      children: [
        // Puan
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.accent.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const Icon(Icons.star_rounded, color: AppTheme.accent, size: 20),
              const SizedBox(width: 4),
              Text(
                _current.rating.toStringAsFixed(1),
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '(${_current.userRatingsTotal})',
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        // Açık/Kapalı
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _current.isOpen
                ? AppTheme.success.withOpacity(0.10)
                : AppTheme.error.withOpacity(0.10),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(
                _current.isOpen ? Icons.check_circle_rounded : Icons.cancel_rounded,
                color: _current.isOpen ? AppTheme.success : AppTheme.error,
                size: 16,
              ),
              const SizedBox(width: 4),
              Text(
                _current.isOpen ? 'Şu an Açık' : 'Şu an Kapalı',
                style: TextStyle(
                  color: _current.isOpen ? AppTheme.success : AppTheme.error,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoTile(
    IconData icon,
    String label,
    String value, {
    VoidCallback? onTap,
    bool isLink = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.divider),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppTheme.primary, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          color: AppTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: TextStyle(
                      color: isLink ? AppTheme.primary : AppTheme.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      decoration: isLink ? TextDecoration.underline : null,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildCategories() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _current.types.map((t) {
        final cat = AppConstants.categories.firstWhere(
          (c) => c.id == t,
          orElse: () => PlaceCategory(id: t, label: t, icon: '📍z'),
        );
        return Chip(
          label: Text('${cat.icon} ${cat.label}'),
        );
      }).toList(),
    );
  }



  Widget _buildRouteTab() {
    return Column(
      children: [
        // Harita (üst yarı)
        Expanded(
          flex: 5,
          child: GoogleMap(
            initialCameraPosition: CameraPosition(
              target: widget.center,
              zoom: 13,
            ),
            markers: _markers,
            polylines: _polylines,
            onMapCreated: (ctrl) {
              _mapCtrl = ctrl;
              // Tüm yerlerin görünmesi için kamera sınırlarını ayarla
              _fitBounds();
            },
            zoomControlsEnabled: false,
            myLocationButtonEnabled: false,
          ),
        ),
        // Rota listesi (alt yarı)
        Expanded(
          flex: 4,
          child: _buildRouteList(),
        ),
      ],
    );
  }

  void _fitBounds() {
    if (widget.places.isEmpty) return;
    final allPoints = [
      widget.center,
      ...widget.places.map((p) => LatLng(p.lat, p.lng)),
    ];
    double minLat = allPoints.map((p) => p.latitude).reduce((a, b) => a < b ? a : b);
    double maxLat = allPoints.map((p) => p.latitude).reduce((a, b) => a > b ? a : b);
    double minLng = allPoints.map((p) => p.longitude).reduce((a, b) => a < b ? a : b);
    double maxLng = allPoints.map((p) => p.longitude).reduce((a, b) => a > b ? a : b);

    _mapCtrl?.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat - 0.005, minLng - 0.005),
          northeast: LatLng(maxLat + 0.005, maxLng + 0.005),
        ),
        50,
      ),
    );
  }


  Widget _buildRouteList() {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          // Başlık
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(
              children: [
                const Icon(Icons.timeline_rounded, color: AppTheme.primary, size: 18),
                const SizedBox(width: 6),
                Text(
                  '${widget.places.length} Durak Rotası',
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                // Toplam mesafe
                Text(
                  _totalDistanceText(),
                  style: const TextStyle(color: AppTheme.primary, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppTheme.divider),
          // Liste
          Expanded(
            child: ListView.builder(
              itemCount: widget.places.length,
              itemBuilder: (_, i) => _buildRouteStep(i),
            ),
          ),
        ],
      ),
    );
  }

  String _totalDistanceText() {
    double total = 0;
    for (final p in widget.places) {
      total += p.distanceKm ?? 0;
    }
    return total < 1 ? '${(total * 1000).toInt()} m toplam' : '${total.toStringAsFixed(1)} km toplam';
  }

  Widget _buildRouteStep(int index) {
    final place = widget.places[index];
    final isSelected = index == _selectedIndex;

    return GestureDetector(
      onTap: () {
        setState(() => _selectedIndex = index);
        _mapCtrl?.animateCamera(
          CameraUpdate.newLatLngZoom(LatLng(place.lat, place.lng), 15),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primary.withOpacity(0.06) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: isSelected ? Border.all(color: AppTheme.primary.withOpacity(0.3)) : null,
        ),
        child: Row(
          children: [
            // Adım numarası
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.primary : AppTheme.primary.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: isSelected ? Colors.white : AppTheme.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            // Bağlantı çizgisi (son hariç)
            if (index < widget.places.length - 1)
              Container(
                margin: const EdgeInsets.only(left: 0),
                // Görsel çizgi yerine margin ile simüle ediyoruz
              ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place.name,
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 13,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    place.primaryType,
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                  ),
                ],
              ),
            ),
            // Mesafe
            if (place.distanceKm != null)
              Text(
                place.distanceKm! < 1
                    ? '${(place.distanceKm! * 1000).toInt()} m'
                    : '${place.distanceKm!.toStringAsFixed(1)} km',
                style: const TextStyle(color: AppTheme.primaryLight, fontSize: 11, fontWeight: FontWeight.w600),
              ),
          ],
        ),
      ),
    );
  }



  Widget _buildBottomActions() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 12, offset: Offset(0, -3))],
        ),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.navigation_rounded, size: 18),
                label: const Text('Yol Tarifi'),
                onPressed: _openNavigation,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.route_rounded, size: 18),
                label: const Text('Rotayı Başlat'),
                onPressed: () {
                  // Tüm yerleri Google Maps rotası olarak aç
                  _openFullRoute();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Tüm rota noktalarını Google Maps'ta aç
  Future<void> _openFullRoute() async {
    if (widget.places.isEmpty) return;

    final waypoints = widget.places
        .take(widget.places.length - 1)
        .map((p) => '${p.lat},${p.lng}')
        .join('|');
    final destination = widget.places.last;

    final url = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&origin=${widget.center.latitude},${widget.center.longitude}'
      '&destination=${destination.lat},${destination.lng}'
      '&waypoints=$waypoints'
      '&travelmode=driving',
    );

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
      // İstatistik güncelle
      await _db.incrementStats(routes: 1, visits: widget.places.length);
    }
  }
}

