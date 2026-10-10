import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/services/club_service.dart';
import '../../../../shared/services/user_service.dart';
import '../../../../shared/models/club.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/brutalist_button.dart';

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  String _selectedCity = 'Москва';
  SportType? _selectedSport;
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadUserCity();
  }

  Future<void> _loadUserCity() async {
    try {
      final user = await ref.read(currentAppUserProvider.future);
      if (user?.city != null && user!.city!.isNotEmpty) {
        if (mounted) setState(() => _selectedCity = user.city!);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clubsAsync = ref.watch(clubsByCityProvider(_selectedCity));

    return Scaffold(
      appBar: AppBar(
        title: const Text('СПОРТИВНЫЕ КЛУБЫ'),
        actions: [
          IconButton(
            icon: const Icon(Icons.location_on_rounded, color: AppTheme.neonGreen),
            onPressed: _showCityPicker,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search & city bar
          _buildSearchBar(theme),

          // Sport filter chips
          _buildSportFilter(theme),

          // Club list
          Expanded(
            child: clubsAsync.when(
              data: (clubs) {
                final filtered = _filterClubs(clubs);
                if (filtered.isEmpty) {
                  return _EmptyCatalog(
                    city: _selectedCity,
                    onResetFilter: () => setState(() {
                      _selectedSport = null;
                      _searchQuery = '';
                      _searchCtrl.clear();
                    }),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (ctx, i) => _ClubCard(
                    club: filtered[i],
                    onTap: () => context.push('/catalog/club/${filtered[i].id}'),
                  ).animate(delay: Duration(milliseconds: i * 50)).fadeIn().slideY(begin: 0.05, end: 0),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.neonGreen)),
              error: (e, _) => Center(child: Text('Ошибка загрузки: $e')),
            ),
          ),
        ],
      ),
    );
  }

  List<Club> _filterClubs(List<Club> clubs) {
    var result = clubs;
    if (_selectedSport != null) {
      result = result.where((c) => c.sport == _selectedSport).toList();
    }
    if (_searchQuery.isNotEmpty) {
      result = result
          .where((c) => c.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              (c.address != null && c.address!.toLowerCase().contains(_searchQuery.toLowerCase())))
          .toList();
    }
    return result;
  }

  Widget _buildSearchBar(ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131824) : Colors.white,
        border: Border(bottom: BorderSide(color: theme.dividerColor, width: 1)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Поиск залов, адресов...',
                prefixIcon: const Icon(Icons.search_rounded, size: 22, color: AppTheme.neonGreen),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _showCityPicker,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1A2232) : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? const Color(0xFF2A374F) : const Color(0xFFE2E8F0),
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.location_on_rounded, size: 16, color: AppTheme.neonGreen),
                  const SizedBox(width: 6),
                  Text(
                    _selectedCity,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSportFilter(ThemeData theme) {
    final sports = [null, ...SportType.values];

    return SizedBox(
      height: 54,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: sports.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (ctx, i) {
          final sport = sports[i];
          final isSelected = _selectedSport == sport;

          return GestureDetector(
            onTap: () => setState(() => _selectedSport = sport),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                gradient: isSelected ? AppTheme.primaryGradient : null,
                color: isSelected
                    ? null
                    : (theme.brightness == Brightness.dark
                        ? const Color(0xFF131824)
                        : Colors.white),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected ? Colors.transparent : theme.dividerColor,
                  width: 1,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppTheme.neonGreen.withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: Text(
                  sport == null ? 'ВСЕ ВИДЫ' : '${sport.emoji} ${sport.label.toUpperCase()}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isSelected
                        ? Colors.black
                        : (theme.brightness == Brightness.dark ? Colors.white70 : Colors.black87),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showCityPicker() {
    final cities = [
      'Москва', 'Санкт-Петербург', 'Казань', 'Екатеринбург',
      'Новосибирск', 'Краснодар', 'Нижний Новгород', 'Уфа',
      'Воронеж', 'Ростов-на-Дону', 'Самара', 'Омск',
    ];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                const Icon(Icons.location_city_rounded, color: AppTheme.neonGreen),
                const SizedBox(width: 10),
                Text('ВЫБЕРИТЕ ГОРОД', style: Theme.of(context).textTheme.headlineSmall),
              ],
            ),
          ),
          const Divider(height: 0),
          ...cities.map(
            (city) => ListTile(
              title: Text(city, style: const TextStyle(fontWeight: FontWeight.w600)),
              trailing: _selectedCity == city
                  ? const Icon(Icons.check_circle_rounded, color: AppTheme.neonGreen)
                  : null,
              onTap: () {
                setState(() => _selectedCity = city);
                Navigator.pop(ctx);
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ─── Modern Energetic Club card ──────────────────────────────────────────
class _ClubCard extends StatelessWidget {
  final Club club;
  final VoidCallback onTap;

  const _ClubCard({required this.club, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: AppTheme.glassBoxDecoration(context: context, radius: 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover image with badge
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              child: SizedBox(
                height: 160,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (club.coverUrl != null && club.coverUrl!.isNotEmpty)
                      Image.network(
                        club.coverUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                          child: Center(
                            child: Text(club.sport.emoji, style: const TextStyle(fontSize: 56)),
                          ),
                        ),
                      )
                    else
                      Container(
                        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                        child: Center(
                          child: Text(club.sport.emoji, style: const TextStyle(fontSize: 56)),
                        ),
                      ),
                    // Gradient overlay
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.1),
                              Colors.black.withValues(alpha: 0.6),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Sport badge
                    Positioned(
                      top: 14,
                      left: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.neonGreen.withValues(alpha: 0.5)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(club.sport.emoji, style: const TextStyle(fontSize: 12)),
                            const SizedBox(width: 6),
                            Text(
                              club.sport.label.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.neonGreen,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Rating badge
                    Positioned(
                      bottom: 14,
                      right: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded, color: AppTheme.electricYellow, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              club.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    club.name,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 14, color: AppTheme.neonGreen),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          club.address ?? club.city,
                          style: theme.textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _InfoChip(
                        icon: Icons.groups_rounded,
                        text: '${club.trainerIds.length} тренеров',
                        color: AppTheme.electricCyan,
                      ),
                      if (club.priceList.isNotEmpty)
                        _InfoChip(
                          icon: Icons.payments_outlined,
                          text: 'от ${club.priceList.first.price.toInt()} ₽',
                          color: AppTheme.flameOrange,
                        ),
                      if (club.address != null && club.address!.isNotEmpty)
                        _InfoChip(
                          icon: Icons.place_outlined,
                          text: club.city,
                          color: AppTheme.neonGreen,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _InfoChip({
    required this.icon,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyCatalog extends StatelessWidget {
  final String city;
  final VoidCallback onResetFilter;

  const _EmptyCatalog({required this.city, required this.onResetFilter});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🏟️', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 16),
            Text('В городе $city клубы пока не добавлены', style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            const Text('Попробуйте сбросить фильтры или выбрать Москву / Санкт-Петербург', textAlign: TextAlign.center),
            const SizedBox(height: 24),
            BrutalistButton(
              label: 'СБРОСИТЬ ФИЛЬТРЫ',
              onPressed: onResetFilter,
              isSecondary: true,
            ),
          ],
        ),
      ),
    );
  }
}
