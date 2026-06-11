

import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../database/db_service.dart';
import '../models/place_model.dart';
import '../models/user_profile_model.dart';
import '../widgets/place_card.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final DbService _db = DbService();

  UserProfile? _profile;
  List<PlaceModel> _favorites = [];
  List<Map<String, dynamic>> _history = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  /// Profil, favoriler ve geçmişi yükle
  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final profile = await _db.getProfile();
    final favorites = await _db.getFavorites();
    final history = await _db.getSearchHistory();
    setState(() {
      _profile = profile;
      _favorites = favorites;
      _history = history;
      _isLoading = false;
    });
  }

  /// Profil ismini düzenle
  Future<void> _editName() async {
    final ctrl = TextEditingController(text: _profile?.name);
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('İsim Güncelle'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'Adınızı girin'),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (_profile != null && ctrl.text.trim().isNotEmpty) {
                final updated = _profile!.copyWith(name: ctrl.text.trim());
                await _db.updateProfile(updated);
                setState(() => _profile = updated);
              }
              Navigator.pop(context);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  /// Arama geçmişini temizle
  Future<void> _clearHistory() async {
    await _db.clearSearchHistory();
    setState(() => _history = []);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Arama geçmişi temizlendi.')),
      );
    }
  }

  /// Favoriyi kaldır
  Future<void> _removeFavorite(PlaceModel place) async {
    await _db.toggleFavorite(place);
    await _loadData();
  }

  // --- Build ---

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: CustomScrollView(
        slivers: [
          _buildSliverHeader(),
          SliverToBoxAdapter(child: _buildStats()),
          SliverToBoxAdapter(child: _buildFavoritesSection()),
          SliverToBoxAdapter(child: _buildHistorySection()),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  /// Profil başlığı – gradient arka plan
  Widget _buildSliverHeader() {
    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      backgroundColor: AppTheme.primary,
      title: const Text('Profilim'),
      actions: [
        IconButton(
          icon: const Icon(Icons.edit_rounded, color: Colors.white),
          onPressed: _editName,
          tooltip: 'İsmi düzenle',
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(gradient: AppTheme.primaryGradient),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 48),
                // Avatar
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.5),
                  ),
                  child: const Center(
                    child: Icon(Icons.person_rounded, color: Colors.white, size: 44),
                  ),
                ),
                const SizedBox(height: 10),
                // İsim
                Text(
                  _profile?.name ?? 'Gezgin',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// İstatistik kartları
  Widget _buildStats() {
    if (_profile == null) return const SizedBox();

    final stats = [
      _StatItem(
        icon: Icons.place_rounded,
        label: 'Ziyaret',
        value: '${_profile!.totalVisits}',
        color: AppTheme.primary,
      ),
      _StatItem(
        icon: Icons.route_rounded,
        label: 'Rota',
        value: '${_profile!.totalRoutes}',
        color: AppTheme.accent,
      ),
      _StatItem(
        icon: Icons.directions_car_rounded,
        label: 'KM',
        value: _profile!.totalKm.toStringAsFixed(0),
        color: AppTheme.primaryLight,
      ),
      _StatItem(
        icon: Icons.favorite_rounded,
        label: 'Favori',
        value: '${_favorites.length}',
        color: Colors.redAccent,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        children: stats
            .map((s) => Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: s.color.withOpacity(0.10),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Icon(s.icon, color: s.color, size: 22),
                        const SizedBox(height: 4),
                        Text(
                          s.value,
                          style: TextStyle(
                            color: s.color,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          s.label,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ))
            .toList(),
      ),
    );
  }

  /// Favori yerler bölümü
  Widget _buildFavoritesSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.favorite_rounded, color: Colors.redAccent, size: 18),
                  SizedBox(width: 6),
                  Text(
                    'Favori Yerlerim',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Text(
                '${_favorites.length} yer',
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_favorites.isEmpty)
            _buildEmptyState(
              icon: Icons.favorite_border_rounded,
              message: 'Henüz favori yer eklemediniz.\nYerleri keşfet ve favorileyerek burada gör.',
            )
          else
            Column(
              children: _favorites
                  .map((p) => PlaceCard(
                        place: p,
                        onFavoriteTap: () => _removeFavorite(p),
                      ))
                  .toList(),
            ),
        ],
      ),
    );
  }

  /// Arama geçmişi bölümü
  Widget _buildHistorySection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.history_rounded, color: AppTheme.primary, size: 18),
                  SizedBox(width: 6),
                  Text(
                    'Arama Geçmişi',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              if (_history.isNotEmpty)
                TextButton(
                  onPressed: _clearHistory,
                  child: const Text('Temizle', style: TextStyle(color: AppTheme.error, fontSize: 13)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_history.isEmpty)
            _buildEmptyState(
              icon: Icons.search_rounded,
              message: 'Henüz arama geçmişi yok.',
            )
          else
            ...(_history.map((h) => _buildHistoryItem(h))),
        ],
      ),
    );
  }

  Widget _buildHistoryItem(Map<String, dynamic> h) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        children: [
          const Icon(Icons.history_rounded, color: AppTheme.textSecondary, size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  h['query'] ?? '',
                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w500),
                ),
                if (h['radius'] != null)
                  Text(
                    'Yarıçap: ${((h['radius'] as int) / 1000).toStringAsFixed(0)} km',
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                  ),
              ],
            ),
          ),
          Text(
            _formatDate(h['searched_at'] as String? ?? ''),
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
          ),
        ],
      ),
    );
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso);
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return iso;
    }
  }

  Widget _buildEmptyState({required IconData icon, required String message}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppTheme.textSecondary.withOpacity(0.5), size: 36),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

// İstatistik öğesi veri sınıfı
class _StatItem {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });
}
