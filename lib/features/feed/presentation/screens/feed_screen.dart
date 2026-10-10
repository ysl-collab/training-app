import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/services/image_upload_service.dart';
import '../../../../shared/services/user_service.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/brutalist_button.dart';
import '../../../../shared/widgets/brutalist_snackbar.dart';
import '../../models/post.dart';
import '../../services/feed_service.dart';

class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedCategory = 'all';
  String _searchQuery = '';
  final _searchController = TextEditingController();

  final List<({String key, String label, IconData icon})> _categories = const [
    (key: 'all', label: 'ВСЕ', icon: Icons.all_inclusive_rounded),
    (key: 'workout', label: 'ТРЕНИРОВКИ', icon: Icons.fitness_center_rounded),
    (key: 'nutrition', label: 'ПИТАНИЕ', icon: Icons.restaurant_rounded),
    (key: 'motivation', label: 'МОТИВАЦИЯ', icon: Icons.local_fire_department_rounded),
    (key: 'question', label: 'ВОПРОСЫ', icon: Icons.help_outline_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _openCreatePostSheet() {
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    String selectedCat = 'workout';
    String? attachedImageUrl;
    bool isUploadingImage = false;
    bool isPublishing = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isDarkSheet = Theme.of(ctx).brightness == Brightness.dark;
          return Container(
            decoration: BoxDecoration(
              color: isDarkSheet ? const Color(0xFF1C1C1E) : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              left: 20,
              right: 20,
              top: 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'НОВАЯ ПУБЛИКАЦИЯ',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          letterSpacing: -0.3,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // API Moderation explanation banner
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDarkSheet
                          ? Colors.white.withValues(alpha: 0.06)
                          : Colors.black.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDarkSheet ? Colors.white12 : Colors.black12,
                      ),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.shield_outlined, size: 20, color: Color(0xFF8E8E93)),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Публикация отправляется на модерацию (статус PENDING). Она появится в общей ленте сразу после проверки администратором.',
                            style: TextStyle(fontSize: 12, height: 1.35, color: Color(0xFF8E8E93)),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Category Selector
                  const Text(
                    'КАТЕГОРИЯ',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.5),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final cat in _categories.where((c) => c.key != 'all'))
                        ChoiceChip(
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(cat.icon, size: 14),
                              const SizedBox(width: 6),
                              Text(cat.label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                            ],
                          ),
                          selected: selectedCat == cat.key,
                          onSelected: (val) {
                            if (val) setSheetState(() => selectedCat = cat.key);
                          },
                          selectedColor: isDarkSheet ? Colors.white : Colors.black,
                          labelStyle: TextStyle(
                            color: selectedCat == cat.key
                                ? (isDarkSheet ? Colors.black : Colors.white)
                                : (isDarkSheet ? Colors.white : Colors.black),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Title TextField
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Заголовок записи',
                      hintText: 'Например: Новый рекорд в становой тяге',
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Body TextField
                  TextField(
                    controller: contentCtrl,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Текст публикации',
                      hintText: 'Расскажите подробнее о вашей тренировке или вопросе...',
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Attached image preview if any
                  if (attachedImageUrl != null)
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: AppImage(
                            url: attachedImageUrl,
                            width: double.infinity,
                            height: 160,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: () => setSheetState(() => attachedImageUrl = null),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: Colors.black87,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close_rounded, color: Colors.white, size: 16),
                            ),
                          ),
                        ),
                      ],
                    ),

                  const SizedBox(height: 14),

                  // Attach Image Button
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: isUploadingImage
                            ? null
                            : () async {
                                setSheetState(() => isUploadingImage = true);
                                final uploaded = await ref
                                    .read(imageUploadServiceProvider)
                                    .pickAndProcessImage(
                                      source: ImageSource.gallery,
                                      storagePath: 'feed/${DateTime.now().millisecondsSinceEpoch}.jpg',
                                    );
                                setSheetState(() {
                                  isUploadingImage = false;
                                  if (uploaded != null) {
                                    attachedImageUrl = uploaded;
                                  }
                                });
                              },
                        icon: isUploadingImage
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.add_photo_alternate_rounded, size: 18),
                        label: Text(
                          attachedImageUrl == null ? 'ПРИКРЕПИТЬ ФОТО' : 'ИЗМЕНИТЬ ФОТО',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
                        ),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Submit Button
                  BrutalistButton(
                    label: 'ОТПРАВИТЬ НА МОДЕРАЦИЮ',
                    icon: Icons.send_rounded,
                    isLoading: isPublishing,
                    isFullWidth: true,
                    onPressed: () async {
                      final title = titleCtrl.text.trim();
                      final text = contentCtrl.text.trim();
                      if (text.isEmpty) {
                        BrutalistSnackbar.show(context, 'Введите текст записи', isError: true);
                        return;
                      }

                      setSheetState(() => isPublishing = true);

                      final result = await ref.read(feedServiceProvider).createPost(
                            title: title.isNotEmpty ? title : (text.split('\n').first),
                            content: text,
                            category: selectedCat,
                            imageUrl: attachedImageUrl,
                          );

                      setSheetState(() => isPublishing = false);

                      if (mounted) {
                        if (!result.isApproved) {
                          // Profanity / content rule violation
                          showDialog(
                            context: context,
                            builder: (c) => AlertDialog(
                              title: const Row(
                                children: [
                                  Icon(Icons.warning_amber_rounded, color: AppTheme.flameOrange),
                                  SizedBox(width: 8),
                                  Text('ОШИБКА МОДЕРАЦИИ'),
                                ],
                              ),
                              content: Text(
                                result.rejectionReason ?? 'Запись нарушает правила сообщества.',
                                style: const TextStyle(fontSize: 14),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(c),
                                  child: const Text('ИСПРАВИТЬ'),
                                ),
                              ],
                            ),
                          );
                        } else {
                          Navigator.pop(ctx);
                          _refreshAll();

                          // Show clear modal dialog explaining PENDING status
                          showDialog(
                            context: context,
                            builder: (c) => AlertDialog(
                              title: const Row(
                                children: [
                                  Icon(Icons.hourglass_top_rounded, color: Colors.amber),
                                  SizedBox(width: 10),
                                  Text('ОТПРАВЛЕНО НА МОДЕРАЦИЮ', style: TextStyle(fontSize: 15)),
                                ],
                              ),
                              content: const Text(
                                'Ваш пост успешно отправлен на модерацию (статус: PENDING).\n\nОн НЕ будет показан в общей ленте до тех пор, пока администратор не подтвердит публикацию.\n\nВы можете отслеживать статус своей записи во вкладке «МОИ ЗАПИСИ».',
                                style: TextStyle(fontSize: 13, height: 1.4),
                              ),
                              actions: [
                                ElevatedButton(
                                  onPressed: () {
                                    Navigator.pop(c);
                                    _tabController.animateTo(1); // Switch to "My Posts" tab
                                  },
                                  child: const Text('ПЕРЕЙТИ В «МОИ ЗАПИСИ»'),
                                ),
                              ],
                            ),
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _refreshAll() {
    ref.invalidate(publicFeedPostsProvider((_selectedCategory, _searchQuery)));
    final user = ref.read(currentAppUserProvider).value;
    if (user != null) {
      ref.invalidate(myPostsProvider(user.uid));
    }
    ref.invalidate(pendingModerationPostsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final currentUser = ref.watch(currentAppUserProvider).value;
    final isAdmin = currentUser?.role == UserRole.admin;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: const Text(
          'СООБЩЕСТВО & ЛЕНТА',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, letterSpacing: -0.2),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Обновить',
            onPressed: _refreshAll,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: isDark ? Colors.white : Colors.black,
          indicatorWeight: 2.5,
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelColor: theme.colorScheme.onSurface,
          unselectedLabelColor: theme.colorScheme.outline,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          tabs: [
            const Tab(text: 'ОБЩАЯ ЛЕНТА'),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('МОИ ЗАПИСИ'),
                  const SizedBox(width: 6),
                  Consumer(
                    builder: (context, ref, _) {
                      final uid = currentUser?.uid ?? 'current';
                      final myAsync = ref.watch(myPostsProvider(uid));
                      return myAsync.when(
                        data: (posts) {
                          final pendingCount = posts.where((p) => p.isPending).length;
                          if (pendingCount == 0) return const SizedBox.shrink();
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade700,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$pendingCount',
                              style: const TextStyle(fontSize: 10, color: Colors.black, fontWeight: FontWeight.w800),
                            ),
                          );
                        },
                        loading: () => const SizedBox.shrink(),
                        error: (_, __) => const SizedBox.shrink(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // TAB 1: Public approved community feed
          _buildPublicFeedTab(theme, isDark, currentUser, isAdmin),
          // TAB 2: My posts (including pending moderation status tracking)
          _buildMyPostsTab(theme, isDark, currentUser),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: isDark ? Colors.white : Colors.black,
        foregroundColor: isDark ? Colors.black : Colors.white,
        icon: const Icon(Icons.edit_note_rounded),
        label: const Text('НАПИСАТЬ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
        onPressed: _openCreatePostSheet,
      ),
    );
  }

  // ─── TAB 1: Public Approved Community Feed ──────────────────────────────────
  Widget _buildPublicFeedTab(ThemeData theme, bool isDark, dynamic currentUser, bool isAdmin) {
    final postsAsync = ref.watch(publicFeedPostsProvider((_selectedCategory, _searchQuery)));

    return RefreshIndicator(
      onRefresh: () async => _refreshAll(),
      child: Column(
        children: [
          // Search & Filter header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Column(
              children: [
                // Search bar
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Поиск публикаций...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
                const SizedBox(height: 10),

                // Category chips
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final cat = _categories[i];
                      final isSelected = _selectedCategory == cat.key;
                      return ChoiceChip(
                        label: Text(
                          cat.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? (isDark ? Colors.black : Colors.white)
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: isDark ? Colors.white : Colors.black,
                        backgroundColor: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.black.withValues(alpha: 0.05),
                        onSelected: (val) {
                          if (val) setState(() => _selectedCategory = cat.key);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Posts List
          Expanded(
            child: postsAsync.when(
              data: (posts) {
                if (posts.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.forum_outlined, size: 56, color: theme.colorScheme.outline),
                          const SizedBox(height: 16),
                          const Text(
                            'В ленте пока нет опубликованных записей',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _searchQuery.isNotEmpty
                                ? 'По вашему запросу ничего не найдено'
                                : 'Все новые записи перед отображением в общей ленте проходят проверку модерации.',
                            style: TextStyle(fontSize: 12, color: theme.colorScheme.outline),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          BrutalistButton(
                            label: 'НАПИСАТЬ ЗАПИСЬ',
                            icon: Icons.edit_note_rounded,
                            onPressed: _openCreatePostSheet,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: posts.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, i) => _buildPostCard(
                    context,
                    theme,
                    isDark,
                    posts[i],
                    currentUser,
                    isAdmin,
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
              error: (e, _) => Center(child: Text('Ошибка: $e')),
            ),
          ),
        ],
      ),
    );
  }

  // ─── TAB 2: My Posts (Pending moderation & approved) ─────────────────────────
  Widget _buildMyPostsTab(ThemeData theme, bool isDark, dynamic currentUser) {
    final uid = currentUser?.uid ?? 'current';
    final myPostsAsync = ref.watch(myPostsProvider(uid));

    return RefreshIndicator(
      onRefresh: () async => _refreshAll(),
      child: myPostsAsync.when(
        data: (posts) {
          if (posts.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.edit_document, size: 56, color: theme.colorScheme.outline),
                    const SizedBox(height: 16),
                    const Text(
                      'У вас пока нет публикаций',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Создайте первую запись! После проверки модератором она появится в общей ленте сообщества.',
                      style: TextStyle(fontSize: 12, color: theme.colorScheme.outline),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    BrutalistButton(
                      label: 'СОЗДАТЬ ПУБЛИКАЦИЮ',
                      icon: Icons.add_rounded,
                      onPressed: _openCreatePostSheet,
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: posts.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, i) => _buildMyPostCard(
              context,
              theme,
              isDark,
              posts[i],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        error: (e, _) => Center(child: Text('Ошибка: $e')),
      ),
    );
  }

  // ─── Public Post Card ───────────────────────────────────────────────────────
  Widget _buildPostCard(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    FeedPost post,
    dynamic currentUser,
    bool isAdmin,
  ) {
    final isLiked = currentUser != null && post.likedByUids.contains(currentUser.uid);
    final canDelete = currentUser != null &&
        (currentUser.uid == post.authorId || isAdmin);

    Color roleColor = isDark ? Colors.white : Colors.black;
    String roleTitle = 'АТЛЕТ';
    if (post.authorRole == 'trainer') {
      roleColor = const Color(0xFF60A5FA);
      roleTitle = 'ТРЕНЕР';
    } else if (post.authorRole == 'admin') {
      roleColor = const Color(0xFFF87171);
      roleTitle = 'АДМИНИСТРАТОР';
    }

    return Container(
      decoration: AppTheme.glassBoxDecoration(context: context, radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Author Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                AppAvatar(
                  photoUrl: post.authorPhotoUrl,
                  name: post.authorName,
                  radius: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              post.authorName,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: roleColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              roleTitle,
                              style: TextStyle(
                                color: roleColor,
                                fontWeight: FontWeight.w800,
                                fontSize: 9,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(
                            _formatPostDate(post.createdAt),
                            style: TextStyle(color: theme.textTheme.bodySmall?.color, fontSize: 11),
                          ),
                          const SizedBox(width: 8),
                          Text('•', style: TextStyle(color: theme.textTheme.bodySmall?.color, fontSize: 11)),
                          const SizedBox(width: 8),
                          Text(
                            _getCategoryLabel(post.category),
                            style: TextStyle(
                              color: isDark ? Colors.white70 : Colors.black87,
                              fontWeight: FontWeight.w600,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                if (canDelete)
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.flameOrange, size: 20),
                    onPressed: () => _confirmDelete(post.id),
                  ),
              ],
            ),
          ),

          // Title if present
          if (post.title.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                post.title,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, letterSpacing: -0.2),
              ),
            ),

          if (post.title.isNotEmpty) const SizedBox(height: 6),

          // Content
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              post.content,
              style: const TextStyle(fontSize: 14, height: 1.45),
            ),
          ),

          // Attached Image
          if (post.imageUrl != null && post.imageUrl!.isNotEmpty) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AppImage(
                url: post.imageUrl,
                width: double.infinity,
                height: 220,
                fit: BoxFit.cover,
              ),
            ),
          ],

          // Footer / Like button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () async {
                    await ref.read(feedServiceProvider).toggleLike(post.id);
                    _refreshAll();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isLiked
                          ? AppTheme.flameOrange.withValues(alpha: 0.15)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          color: isLiked ? AppTheme.flameOrange : const Color(0xFF94A3B8),
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${post.likesCount}',
                          style: TextStyle(
                            color: isLiked ? AppTheme.flameOrange : const Color(0xFF94A3B8),
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── My Post Card (Tracks PENDING moderation status) ───────────────────────
  Widget _buildMyPostCard(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    FeedPost post,
  ) {
    final isPending = post.isPending;
    final isRejected = post.isRejected;

    Color badgeBg = isPending
        ? Colors.amber.withValues(alpha: 0.15)
        : (isRejected ? Colors.red.withValues(alpha: 0.15) : Colors.green.withValues(alpha: 0.15));
    Color badgeColor = isPending
        ? Colors.amber.shade700
        : (isRejected ? Colors.redAccent : Colors.green);
    String statusTitle = isPending
        ? '⏳ НА МОДЕРАЦИИ'
        : (isRejected ? '❌ ОТКЛОНЕНО' : '✅ ОПУБЛИКОВАНО');

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isPending
              ? Colors.amber.withValues(alpha: 0.5)
              : (isRejected ? Colors.red.withValues(alpha: 0.4) : (isDark ? Colors.white12 : Colors.black12)),
          width: isPending ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status Banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                Text(
                  statusTitle,
                  style: TextStyle(
                    color: badgeColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    letterSpacing: 0.5,
                  ),
                ),
                const Spacer(),
                Text(
                  _formatPostDate(post.createdAt),
                  style: TextStyle(fontSize: 11, color: theme.textTheme.bodySmall?.color),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isPending) ...[
                  Text(
                    'Запись отправлена на модерацию и проходит предварительную проверку администратором перед показом в общей ленте сообщества.',
                    style: TextStyle(fontSize: 12, color: theme.colorScheme.outline, height: 1.35),
                  ),
                  const SizedBox(height: 10),
                ],

                if (isRejected && post.rejectionReason != null) ...[
                  Text(
                    'Причина отклонения: ${post.rejectionReason}',
                    style: const TextStyle(fontSize: 12, color: Colors.redAccent, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                ],

                if (post.title.isNotEmpty)
                  Text(
                    post.title,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                if (post.title.isNotEmpty) const SizedBox(height: 6),

                Text(
                  post.content,
                  style: const TextStyle(fontSize: 14, height: 1.4),
                ),

                if (post.imageUrl != null && post.imageUrl!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: AppImage(
                      url: post.imageUrl,
                      width: double.infinity,
                      height: 160,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Категория: ${_getCategoryLabel(post.category)}',
                      style: TextStyle(fontSize: 11, color: theme.textTheme.bodySmall?.color, fontWeight: FontWeight.w600),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.delete_outline_rounded, size: 16, color: Colors.redAccent),
                      label: const Text('Удалить', style: TextStyle(color: Colors.redAccent, fontSize: 12)),
                      onPressed: () => _confirmDelete(post.id),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(String postId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('УДАЛИТЬ ЗАПИСЬ?'),
        content: const Text('Это действие нельзя отменить.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('ОТМЕНА')),
          ElevatedButton(
            onPressed: () => Navigator.pop(c, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.flameOrange),
            child: const Text('УДАЛИТЬ'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref.read(feedServiceProvider).deletePost(postId);
      _refreshAll();
      if (mounted) BrutalistSnackbar.show(context, 'Запись удалена');
    }
  }

  String _getCategoryLabel(String key) {
    switch (key.toLowerCase()) {
      case 'workout':
        return 'Тренировки';
      case 'nutrition':
        return 'Питание';
      case 'motivation':
        return 'Мотивация';
      case 'question':
        return 'Вопросы';
      default:
        return 'Разное';
    }
  }

  String _formatPostDate(DateTime dt) {
    try {
      return DateFormat('dd MMM в HH:mm', 'ru').format(dt);
    } catch (_) {
      return '${dt.day}.${dt.month} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
    }
  }
}
