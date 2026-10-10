import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'user_service.dart';

class WalletTransaction {
  final String id;
  final String userId;
  final double amount;
  final String type; // 'top_up', 'payment', 'refund'
  final String description;
  final DateTime timestamp;
  final String? bookingId;

  const WalletTransaction({
    required this.id,
    required this.userId,
    required this.amount,
    required this.type,
    required this.description,
    required this.timestamp,
    this.bookingId,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'userId': userId,
        'amount': amount,
        'type': type,
        'description': description,
        'timestamp': timestamp.toIso8601String(),
        'bookingId': bookingId,
      };

  factory WalletTransaction.fromMap(Map<String, dynamic> map) =>
      WalletTransaction(
        id: map['id'] ?? '',
        userId: map['userId'] ?? '',
        amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
        type: map['type'] ?? 'top_up',
        description: map['description'] ?? '',
        timestamp: DateTime.tryParse(map['timestamp'] ?? '') ?? DateTime.now(),
        bookingId: map['bookingId'],
      );
}

class WalletState {
  final double balance;
  final List<WalletTransaction> transactions;
  final bool isLoading;

  const WalletState({
    this.balance = 0.0,
    this.transactions = const [],
    this.isLoading = false,
  });

  WalletState copyWith({
    double? balance,
    List<WalletTransaction>? transactions,
    bool? isLoading,
  }) =>
      WalletState(
        balance: balance ?? this.balance,
        transactions: transactions ?? this.transactions,
        isLoading: isLoading ?? this.isLoading,
      );
}

class WalletNotifier extends StateNotifier<WalletState> {
  final Ref _ref;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final _uuid = const Uuid();
  String? _currentUserId;

  WalletNotifier(this._ref) : super(const WalletState(isLoading: true)) {
    _init();
  }

  Future<void> _init() async {
    final user = await _ref.read(currentAppUserProvider.future);
    if (user != null) {
      _currentUserId = user.uid;
      await _loadWallet(user.uid);
    } else {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> _loadWallet(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      double balance = prefs.getDouble('wallet_balance_$uid') ?? 1500.0; // Welcome bonus
      List<WalletTransaction> list = [];

      final cachedList = prefs.getStringList('wallet_txs_$uid');
      if (cachedList != null && cachedList.isNotEmpty) {
        list = cachedList
            .map((str) => WalletTransaction.fromMap(jsonDecode(str)))
            .toList();
      }

      // Try syncing with Firestore
      try {
        final doc = await _firestore.collection('wallets').doc(uid).get();
        if (doc.exists && doc.data() != null) {
          balance = (doc.data()!['balance'] as num?)?.toDouble() ?? balance;
        } else {
          // Initialize in firestore with 1500 welcome credits
          await _firestore.collection('wallets').doc(uid).set({
            'balance': balance,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }

        final txSnap = await _firestore
            .collection('wallets')
            .doc(uid)
            .collection('transactions')
            .orderBy('timestamp', descending: true)
            .limit(30)
            .get();

        if (txSnap.docs.isNotEmpty) {
          list = txSnap.docs
              .map((d) => WalletTransaction.fromMap(d.data()))
              .toList();
        }
      } catch (e) {
        debugPrint('Firestore wallet sync offline: $e');
      }

      if (list.isEmpty) {
        // Welcome bonus transaction
        list = [
          WalletTransaction(
            id: _uuid.v4(),
            userId: uid,
            amount: 1500.0,
            type: 'top_up',
            description: 'Бонус за регистрацию в «МоиТренировки»',
            timestamp: DateTime.now().subtract(const Duration(hours: 1)),
          ),
        ];
      }

      state = WalletState(
        balance: balance,
        transactions: list,
        isLoading: false,
      );

      // Save locally
      await prefs.setDouble('wallet_balance_$uid', balance);
      await prefs.setStringList(
        'wallet_txs_$uid',
        list.map((tx) => jsonEncode(tx.toMap())).toList(),
      );
    } catch (e) {
      debugPrint('Error loading wallet: $e');
      state = state.copyWith(isLoading: false);
    }
  }

  Future<bool> topUp(double amount, String method) async {
    if (_currentUserId == null || amount <= 0) return false;
    final uid = _currentUserId!;
    final newBalance = state.balance + amount;

    final tx = WalletTransaction(
      id: _uuid.v4(),
      userId: uid,
      amount: amount,
      type: 'top_up',
      description: 'Пополнение баланса ($method)',
      timestamp: DateTime.now(),
    );

    final updatedTxs = [tx, ...state.transactions];
    state = state.copyWith(balance: newBalance, transactions: updatedTxs);

    // Save locally
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('wallet_balance_$uid', newBalance);
    await prefs.setStringList(
      'wallet_txs_$uid',
      updatedTxs.map((t) => jsonEncode(t.toMap())).toList(),
    );

    // Sync firestore
    try {
      await _firestore.collection('wallets').doc(uid).set({
        'balance': newBalance,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await _firestore
          .collection('wallets')
          .doc(uid)
          .collection('transactions')
          .doc(tx.id)
          .set(tx.toMap());
    } catch (e) {
      debugPrint('Firestore sync topUp: $e');
    }

    return true;
  }

  Future<bool> pay(double amount, String description, {String? bookingId}) async {
    if (_currentUserId == null) return false;
    final uid = _currentUserId!;

    if (state.balance < amount) {
      return false; // Insufficient funds
    }

    final newBalance = state.balance - amount;
    final tx = WalletTransaction(
      id: _uuid.v4(),
      userId: uid,
      amount: -amount,
      type: 'payment',
      description: description,
      timestamp: DateTime.now(),
      bookingId: bookingId,
    );

    final updatedTxs = [tx, ...state.transactions];
    state = state.copyWith(balance: newBalance, transactions: updatedTxs);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('wallet_balance_$uid', newBalance);
    await prefs.setStringList(
      'wallet_txs_$uid',
      updatedTxs.map((t) => jsonEncode(t.toMap())).toList(),
    );

    try {
      await _firestore.collection('wallets').doc(uid).set({
        'balance': newBalance,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await _firestore
          .collection('wallets')
          .doc(uid)
          .collection('transactions')
          .doc(tx.id)
          .set(tx.toMap());
    } catch (e) {
      debugPrint('Firestore sync pay: $e');
    }

    return true;
  }

  Future<void> refund(double amount, String description, {String? bookingId}) async {
    if (_currentUserId == null || amount <= 0) return;
    final uid = _currentUserId!;
    final newBalance = state.balance + amount;

    final tx = WalletTransaction(
      id: _uuid.v4(),
      userId: uid,
      amount: amount,
      type: 'refund',
      description: description,
      timestamp: DateTime.now(),
      bookingId: bookingId,
    );

    final updatedTxs = [tx, ...state.transactions];
    state = state.copyWith(balance: newBalance, transactions: updatedTxs);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('wallet_balance_$uid', newBalance);
    await prefs.setStringList(
      'wallet_txs_$uid',
      updatedTxs.map((t) => jsonEncode(t.toMap())).toList(),
    );

    try {
      await _firestore.collection('wallets').doc(uid).set({
        'balance': newBalance,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await _firestore
          .collection('wallets')
          .doc(uid)
          .collection('transactions')
          .doc(tx.id)
          .set(tx.toMap());
    } catch (e) {
      debugPrint('Firestore sync refund: $e');
    }
  }
}

final walletProvider =
    StateNotifierProvider<WalletNotifier, WalletState>((ref) {
  return WalletNotifier(ref);
});
