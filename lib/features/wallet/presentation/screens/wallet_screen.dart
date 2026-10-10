import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/services/wallet_service.dart';
import '../../../../shared/widgets/brutalist_button.dart';
import '../../../../shared/widgets/brutalist_snackbar.dart';

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  final _amountCtrl = TextEditingController(text: '1000');
  final _currencyFormat = NumberFormat.currency(locale: 'ru_RU', symbol: '₽', decimalDigits: 0);

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  void _showTopUpSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF10141E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              left: 20,
              right: 20,
              top: 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'ПОПОЛНЕНИЕ КОШЕЛЬКА',
                      style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Средствами кошелька можно мгновенно оплачивать любые персональные тренировки и абонементы.',
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                ),
                const SizedBox(height: 20),

                // Quick presets
                Row(
                  children: [500, 1000, 2500, 5000].map((preset) {
                    final isSel = _amountCtrl.text == preset.toString();
                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setModalState(() {
                            _amountCtrl.text = preset.toString();
                          });
                        },
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: isSel ? AppTheme.voltLime : const Color(0xFF182030),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSel ? AppTheme.voltLime : const Color(0xFF2B384E),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              '$preset ₽',
                              style: TextStyle(
                                color: isSel ? Colors.black : Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 16),
                TextField(
                  controller: _amountCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                  decoration: InputDecoration(
                    labelText: 'Сумма пополнения',
                    suffixText: '₽',
                    prefixIcon: const Icon(Icons.account_balance_wallet_rounded, color: AppTheme.voltLime),
                    filled: true,
                    fillColor: const Color(0xFF131824),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: Color(0xFF2B384E)),
                    ),
                  ),
                ),

                const SizedBox(height: 24),
                BrutalistButton(
                  label: 'ПОПОЛНИТЬ ЧЕРЕЗ СБП / КАРТУ',
                  icon: Icons.flash_on_rounded,
                  isFullWidth: true,
                  onPressed: () async {
                    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0;
                    if (amount < 100) {
                      BrutalistSnackbar.show(context, 'Минимальная сумма пополнения 100 ₽', isError: true);
                      return;
                    }
                    Navigator.pop(ctx);
                    final success = await ref.read(walletProvider.notifier).topUp(amount, 'СБП Быстрый платёж');
                    if (mounted) {
                      if (success) {
                        BrutalistSnackbar.show(context, 'Кошелёк успешно пополнен на ${_currencyFormat.format(amount)}!', isSuccess: true);
                      } else {
                        BrutalistSnackbar.show(context, 'Ошибка при пополнении', isError: true);
                      }
                    }
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final wallet = ref.watch(walletProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('КОШЕЛЁК И ОПЛАТА'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_card_rounded),
            onPressed: _showTopUpSheet,
          ),
        ],
      ),
      body: wallet.isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.voltLime))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sleek Obsidian Credit Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF141926), Color(0xFF0A0D14)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: AppTheme.voltLime.withValues(alpha: 0.35), width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.voltLime.withValues(alpha: 0.12),
                          blurRadius: 30,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppTheme.voltLime.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(Icons.bolt_rounded, color: AppTheme.voltLime, size: 24),
                                ),
                                const SizedBox(width: 10),
                                const Text(
                                  'FIT PASS WALLET',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.5,
                                    fontSize: 13,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.voltLime,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'АКТИВЕН',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 10,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        const Text(
                          'ДОСТУПНЫЙ БАЛАНС',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              _currencyFormat.format(wallet.balance),
                              style: const TextStyle(
                                fontSize: 38,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: -1,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: _showTopUpSheet,
                                icon: const Icon(Icons.add_rounded, size: 20),
                                label: const Text(
                                  'ПОПОЛНИТЬ',
                                  style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.5),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.voltLime,
                                  foregroundColor: Colors.black,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.05, end: 0),

                  const SizedBox(height: 32),

                  // Transactions Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'ИСТОРИЯ ОПЕРАЦИЙ',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                      Text(
                        '${wallet.transactions.length} записей',
                        style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Transactions List
                  if (wallet.transactions.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(32),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF131824) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: isDark ? const Color(0xFF2A374F) : const Color(0xFFE2E8F0)),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.receipt_long_outlined, size: 48, color: Color(0xFF64748B)),
                          SizedBox(height: 12),
                          Text('История операций пуста', style: TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: wallet.transactions.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final tx = wallet.transactions[i];
                        final isPositive = tx.amount > 0;
                        final isRefund = tx.type == 'refund';

                        Color badgeColor = AppTheme.voltLime;
                        IconData badgeIcon = Icons.arrow_downward_rounded;
                        if (!isPositive) {
                          badgeColor = AppTheme.flameOrange;
                          badgeIcon = Icons.arrow_upward_rounded;
                        } else if (isRefund) {
                          badgeColor = AppTheme.electricCyan;
                          badgeIcon = Icons.replay_rounded;
                        }

                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF131824) : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isDark ? const Color(0xFF253147) : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: badgeColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(badgeIcon, color: badgeColor, size: 22),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tx.description,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      DateFormat('dd MMM yyyy, HH:mm', 'ru').format(tx.timestamp),
                                      style: const TextStyle(
                                        color: Color(0xFF64748B),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${isPositive ? "+" : ""}${_currencyFormat.format(tx.amount)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                  color: isPositive ? AppTheme.voltLime : AppTheme.flameOrange,
                                ),
                              ),
                            ],
                          ),
                        ).animate(delay: Duration(milliseconds: i * 40)).fadeIn().slideX(begin: 0.05, end: 0);
                      },
                    ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }
}
