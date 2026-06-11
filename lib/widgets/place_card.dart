

import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../models/place_model.dart';

class PlaceCard extends StatelessWidget {
  final PlaceModel place;
  final int? routeOrder; // Rotadaki sıra numarası (null = sırasız)
  final bool routeSelected;
  final VoidCallback? onRouteTap;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteTap;

  const PlaceCard({
    super.key,
    required this.place,
    this.routeOrder,
    this.routeSelected = false,
    this.onRouteTap,
    this.onTap,
    this.onFavoriteTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            _buildLeading(),
            Expanded(child: _buildInfo()),
            _buildTrailing(),
          ],
        ),
      ),
    );
  }

  Widget _buildLeading() {
    if (place.photoUrl != null) {
      return ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          bottomLeft: Radius.circular(16),
        ),
        child: Stack(
          alignment: Alignment.topLeft,
          children: [
            Image.network(
              place.photoUrl!,
              width: 90,
              height: 90,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _placeholder(),
            ),
            if (routeOrder != null)
              Container(
                margin: const EdgeInsets.all(6),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: AppTheme.accent,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '$routeOrder',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }
    return _placeholder(withOrder: true);
  }

  Widget _placeholder({bool withOrder = false}) {
    return Container(
      width: 90,
      height: 90,
      decoration: BoxDecoration(
        color: AppTheme.primary.withOpacity(0.08),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          bottomLeft: Radius.circular(16),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (routeOrder != null && withOrder)
            Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(
                color: AppTheme.accent,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '$routeOrder',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            )
          else
            const Icon(Icons.place_outlined, color: AppTheme.primary, size: 32),
        ],
      ),
    );
  }

  Widget _buildInfo() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kategori etiketi
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              place.primaryType,
              style: const TextStyle(
                color: AppTheme.primary,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 4),
          // Yer adı
          Text(
            place.name,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          // Adres
          Text(
            place.address,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          // Puan + mesafe + açık/kapalı
          Row(
            children: [
              if (place.rating > 0) ...[
                const Icon(Icons.star_rounded,
                    color: AppTheme.accent, size: 14),
                const SizedBox(width: 2),
                Text(
                  place.rating.toStringAsFixed(1),
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              if (place.distanceKm != null) ...[
                const Icon(Icons.near_me_rounded,
                    color: AppTheme.primaryLight, size: 13),
                const SizedBox(width: 2),
                Text(
                  place.distanceKm! < 1
                      ? '${(place.distanceKm! * 1000).toInt()} m'
                      : '${place.distanceKm!.toStringAsFixed(1)} km',
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 11),
                ),
                const SizedBox(width: 8),
              ],
              // Açık/kapalı rozeti
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: place.isOpen
                      ? AppTheme.success.withOpacity(0.12)
                      : AppTheme.error.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  place.isOpen ? 'Açık' : 'Kapalı',
                  style: TextStyle(
                    color: place.isOpen ? AppTheme.success : AppTheme.error,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTrailing() {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Favori butonu
          IconButton(
            icon: Icon(
              place.isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color:
                  place.isFavorite ? Colors.redAccent : AppTheme.textSecondary,
              size: 22,
            ),
            onPressed: onFavoriteTap,
          ),
          if (onRouteTap != null)
            IconButton(
              icon: Icon(
                routeSelected
                    ? Icons.check_circle_rounded
                    : Icons.add_road_rounded,
                color:
                    routeSelected ? AppTheme.primary : AppTheme.textSecondary,
                size: 22,
              ),
              onPressed: onRouteTap,
              tooltip: routeSelected ? 'Rotadan çıkar' : 'Rotaya ekle',
            )
          else
            const SizedBox(height: 10),
          // İleri oku
          const Icon(Icons.chevron_right_rounded,
              color: AppTheme.textSecondary, size: 20),
        ],
      ),
    );
  }
}
