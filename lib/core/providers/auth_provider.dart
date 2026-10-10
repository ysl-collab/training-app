import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/user_model.dart';
import 'api_providers.dart';

// ─── Firebase instances (kept for backwards compatibility/optional features) ─
final firebaseAuthProvider = Provider<FirebaseAuth>(
  (ref) => FirebaseAuth.instance,
);

final firestoreProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseFirestore.instance,
);

// ─── API Auth state provider (connected to Laravel backend session) ─────────
final authStateProvider = Provider<AsyncValue<UserModel?>>((ref) {
  return ref.watch(currentUserNotifierProvider);
});

// ─── Current user (Laravel API User) ───────────────────────────────────────
final currentUserProvider = Provider<UserModel?>((ref) {
  return ref.watch(currentUserNotifierProvider).value;
});

