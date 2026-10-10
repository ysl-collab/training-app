import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../shared/services/user_service.dart';
import '../../../../shared/models/trainer.dart';
import '../../../../shared/widgets/brutalist_snackbar.dart';

class TrainerPricelistScreen extends ConsumerStatefulWidget {
  const TrainerPricelistScreen({super.key});

  @override
  ConsumerState<TrainerPricelistScreen> createState() => _TrainerPricelistScreenState();
}

class _TrainerPricelistScreenState extends ConsumerState<TrainerPricelistScreen> {
  List<PriceItem> _items = [];
  bool _saving = false;
  bool _loaded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final uid = ref.watch(currentAppUserProvider).value?.uid ?? '';
    final trainerAsync = ref.watch(trainerByUidProvider(uid));

    return trainerAsync.when(
      data: (trainer) {
        if (trainer != null && !_loaded) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            setState(() {
              _items = List.from(trainer.priceList);
              _loaded = true;
            });
          });
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('ПРАЙС-ЛИСТ'),
            actions: [
              TextButton(
                onPressed: _saving ? null : () => _save(trainer?.uid ?? ''),
                child: _saving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('СОХРАНИТЬ'),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: _addItem,
            child: const Icon(Icons.add),
          ),
          body: _items.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('💰', style: TextStyle(fontSize: 56)),
                      const SizedBox(height: 16),
                      Text('Прайс-лист пуст', style: theme.textTheme.headlineSmall),
                      const SizedBox(height: 8),
                      Text('Нажмите + чтобы добавить услугу', style: theme.textTheme.bodyMedium),
                    ],
                  ),
                )
              : ReorderableListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _items.length,
                  onReorder: (oldIndex, newIndex) {
                    setState(() {
                      if (newIndex > oldIndex) newIndex--;
                      final item = _items.removeAt(oldIndex);
                      _items.insert(newIndex, item);
                    });
                  },
                  itemBuilder: (ctx, i) => _PriceItemCard(
                    key: ValueKey(_items[i].id),
                    item: _items[i],
                    onEdit: () => _editItem(i),
                    onDelete: () => setState(() => _items.removeAt(i)),
                  ).animate(delay: Duration(milliseconds: i * 60)).fadeIn(),
                ),
        );
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('$e'))),
    );
  }

  void _addItem() => _showItemDialog();
  void _editItem(int index) => _showItemDialog(item: _items[index], index: index);

  void _showItemDialog({PriceItem? item, int? index}) {
    final nameCtrl = TextEditingController(text: item?.name ?? '');
    final priceCtrl = TextEditingController(text: item?.price.toString() ?? '');
    final durationCtrl = TextEditingController(text: item?.durationMinutes.toString() ?? '60');
    final descCtrl = TextEditingController(text: item?.description ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item == null ? 'НОВАЯ УСЛУГА' : 'РЕДАКТИРОВАНИЕ',
                  style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 16),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'НАЗВАНИЕ УСЛУГИ')),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ЦЕНА (₽)'))),
                const SizedBox(width: 12),
                Expanded(child: TextField(controller: durationCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ДЛИТ. (мин)'))),
              ]),
              const SizedBox(height: 12),
              TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'ОПИСАНИЕ (НЕОБЯЗАТЕЛЬНО)')),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (nameCtrl.text.trim().isEmpty) return;
                    final newItem = PriceItem(
                      id: item?.id ?? const Uuid().v4(),
                      name: nameCtrl.text.trim(),
                      price: double.tryParse(priceCtrl.text) ?? 0,
                      durationMinutes: int.tryParse(durationCtrl.text) ?? 60,
                      description: descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
                    );
                    Navigator.pop(ctx);
                    setState(() {
                      if (index != null) {
                        _items[index] = newItem;
                      } else {
                        _items.add(newItem);
                      }
                    });
                  },
                  child: Text(item == null ? 'ДОБАВИТЬ' : 'СОХРАНИТЬ'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save(String uid) async {
    if (uid.isEmpty) return;
    setState(() => _saving = true);
    try {
      await ref.read(trainerServiceProvider).updatePriceList(
        uid,
        _items.map((e) => e.toMap()).toList(),
      );
      if (mounted) BrutalistSnackbar.show(context, 'Прайс-лист сохранён!', isSuccess: true);
    } catch (e) {
      if (mounted) BrutalistSnackbar.show(context, 'Ошибка: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _PriceItemCard extends StatelessWidget {
  final PriceItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _PriceItemCard({super.key, required this.item, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.primary, width: 2),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 4,
          height: 48,
          color: theme.colorScheme.primary,
        ),
        title: Text(item.name, style: theme.textTheme.titleSmall),
        subtitle: Text('${item.durationMinutes} минут${item.description != null ? ' · ${item.description}' : ''}', style: theme.textTheme.bodySmall),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${item.price.toInt()} ₽', style: theme.textTheme.headlineSmall),
            const SizedBox(width: 8),
            GestureDetector(onTap: onEdit, child: const Icon(Icons.edit_outlined, size: 20)),
            const SizedBox(width: 4),
            GestureDetector(
              onTap: onDelete,
              child: const Icon(Icons.delete_outline, size: 20, color: Color(0xFFFF3B00)),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.drag_handle_outlined, size: 20),
          ],
        ),
      ),
    );
  }
}
