import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../shared/services/club_service.dart';
import '../../../../shared/services/user_service.dart';
import '../../../../shared/models/club.dart';
import '../../../../shared/widgets/brutalist_button.dart';
import '../../../../shared/widgets/brutalist_text_field.dart';
import '../../../../shared/widgets/brutalist_snackbar.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/services/image_upload_service.dart';
import '../../../../shared/widgets/app_image.dart';

class ClubEditScreen extends ConsumerStatefulWidget {
  final String? clubId;

  const ClubEditScreen({super.key, this.clubId});

  @override
  ConsumerState<ClubEditScreen> createState() => _ClubEditScreenState();
}

class _ClubEditScreenState extends ConsumerState<ClubEditScreen> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  SportType _sport = SportType.fitness;
  bool _saving = false;
  bool _loaded = false;
  String? _logoUrl;
  String? _coverUrl;

  bool get isNew => widget.clubId == null;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _cityCtrl.dispose();
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (!isNew) {
      final clubAsync = ref.watch(clubProvider(widget.clubId!));
      return clubAsync.when(
        data: (club) {
          if (club != null && !_loaded) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _nameCtrl.text = club.name;
              _descCtrl.text = club.description;
              _cityCtrl.text = club.city;
              _addressCtrl.text = club.address ?? '';
              _phoneCtrl.text = club.phone ?? '';
              _sport = club.sport;
              _logoUrl = club.logoUrl;
              _coverUrl = club.coverUrl;
              setState(() => _loaded = true);
            });
          }
          return _buildScaffold(theme, club);
        },
        loading: () => const Scaffold(body: Center(child: CircularProgressIndicator(color: AppTheme.neonGreen))),
        error: (e, _) => Scaffold(body: Center(child: Text('$e'))),
      );
    }

    return _buildScaffold(theme, null);
  }

  Widget _buildScaffold(ThemeData theme, Club? existingClub) {
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(isNew ? 'НОВЫЙ КЛУБ' : 'РЕДАКТИРОВАНИЕ'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover image picker
            _buildCoverPicker(theme),
            const SizedBox(height: 24),

            // Basic info
            Text('ОСНОВНАЯ ИНФОРМАЦИЯ', style: theme.textTheme.labelLarge),
            const SizedBox(height: 12),

            BrutalistTextField(controller: _nameCtrl, label: 'НАЗВАНИЕ КЛУБА', hint: 'Например: Apex Arena'),
            const SizedBox(height: 12),
            BrutalistTextField(controller: _descCtrl, maxLines: 3, label: 'ОПИСАНИЕ КЛУБА', hint: 'Оснащение, атмосфера, преимущества...'),
            const SizedBox(height: 12),
            BrutalistTextField(controller: _cityCtrl, label: 'ГОРОД', hint: 'Москва'),
            const SizedBox(height: 12),
            BrutalistTextField(controller: _addressCtrl, label: 'АДРЕС', hint: 'ул. Спортивная, 10'),
            const SizedBox(height: 12),
            BrutalistTextField(controller: _phoneCtrl, keyboardType: TextInputType.phone, label: 'ТЕЛЕФОН КЛУБА'),

            const SizedBox(height: 24),

            // Sport type selection
            Text('ОСНОВНОЙ ВИД СПОРТА', style: theme.textTheme.labelLarge),
            const SizedBox(height: 12),

            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.25,
              children: SportType.values.map((sport) {
                final isSelected = _sport == sport;
                return GestureDetector(
                  onTap: () => setState(() => _sport = sport),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.neonGreen.withValues(alpha: 0.2)
                          : (isDark ? const Color(0xFF131824) : Colors.white),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? AppTheme.neonGreen
                            : (isDark ? const Color(0xFF2A374F) : const Color(0xFFE2E8F0)),
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(sport.emoji, style: const TextStyle(fontSize: 26)),
                        const SizedBox(height: 6),
                        Text(
                          sport.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isSelected ? AppTheme.neonGreen : null,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 32),

            BrutalistButton(
              label: isNew ? 'СОЗДАТЬ СПОРТИВНЫЙ КЛУБ' : 'СОХРАНИТЬ ИЗМЕНЕНИЯ',
              icon: Icons.check_circle_outline_rounded,
              onPressed: () => _save(existingClub),
              isLoading: _saving,
              isFullWidth: true,
            ).animate(delay: 200.ms).fadeIn(),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildCoverPicker(ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: _showPhotoSourceDialog,
      child: Container(
        width: double.infinity,
        height: 180,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF131824) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? const Color(0xFF2A374F) : const Color(0xFFE2E8F0),
            width: 1.5,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: _coverUrl != null
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    AppImage(url: _coverUrl!, fit: BoxFit.cover),
                    Container(
                      color: Colors.black.withValues(alpha: 0.35),
                      child: const Center(
                        child: CircleAvatar(
                          backgroundColor: Colors.black54,
                          child: Icon(Icons.edit_rounded, color: Colors.white, size: 24),
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.neonGreen.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.add_photo_alternate_rounded, size: 36, color: AppTheme.neonGreen),
                    ),
                    const SizedBox(height: 10),
                    Text('ДОБАВИТЬ ФОТО КЛУБА', style: theme.textTheme.labelMedium),
                    const SizedBox(height: 4),
                    const Text('Камера или галерея', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
        ),
      ),
    );
  }

  void _showPhotoSourceDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ФОТО ОБЛОЖКИ КЛУБА',
                style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppTheme.neonGreen,
                  child: Icon(Icons.camera_alt_rounded, color: Colors.black),
                ),
                title: const Text('Сделать фото с камеры', style: TextStyle(fontWeight: FontWeight.bold)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickCover(ImageSource.camera);
                },
              ),
              const Divider(),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppTheme.electricCyan,
                  child: Icon(Icons.photo_library_rounded, color: Colors.black),
                ),
                title: const Text('Выбрать из галереи', style: TextStyle(fontWeight: FontWeight.bold)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickCover(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickCover(ImageSource source) async {
    try {
      final user = ref.read(currentAppUserProvider).value;
      if (user == null) return;

      final uploaded = await ref.read(imageUploadServiceProvider).pickAndProcessImage(
        source: source,
        storagePath: 'clubs/${widget.clubId ?? user.uid}_cover.jpg',
      );

      if (uploaded != null) {
        setState(() => _coverUrl = uploaded);
        if (mounted) BrutalistSnackbar.show(context, 'Фото обложки установлено!', isSuccess: true);
      }
    } catch (e) {
      if (mounted) BrutalistSnackbar.show(context, 'Ошибка: $e', isError: true);
    }
  }

  Future<void> _save(Club? existing) async {
    if (_nameCtrl.text.trim().isEmpty) {
      BrutalistSnackbar.show(context, 'Введите название клуба', isError: true);
      return;
    }

    setState(() => _saving = true);
    try {
      final user = ref.read(currentAppUserProvider).value;
      if (user == null) throw Exception('Не авторизован');

      final club = Club(
        id: widget.clubId ?? '',
        name: _nameCtrl.text.trim(),
        sport: _sport,
        city: _cityCtrl.text.trim().isNotEmpty ? _cityCtrl.text.trim() : 'Москва',
        description: _descCtrl.text.trim(),
        adminId: user.uid,
        logoUrl: _logoUrl,
        coverUrl: _coverUrl ?? 'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?q=80&w=1200&auto=format&fit=crop',
        address: _addressCtrl.text.trim().isEmpty ? null : _addressCtrl.text.trim(),
        phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
        trainerIds: existing?.trainerIds ?? [],
        priceList: existing?.priceList ?? [],
        createdAt: existing?.createdAt ?? DateTime.now(),
      );

      if (isNew) {
        await ref.read(clubServiceProvider).createClub(club);
      } else {
        await ref.read(clubServiceProvider).updateClub(widget.clubId!, club.toFirestore());
      }

      if (mounted) {
        BrutalistSnackbar.show(context, isNew ? 'Клуб создан!' : 'Изменения сохранены!', isSuccess: true);
        context.pop();
      }
    } catch (e) {
      if (mounted) BrutalistSnackbar.show(context, 'Ошибка: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
