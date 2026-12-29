import 'package:flutter/foundation.dart';

/// Collection names shared by both apps, the demo data and firestore.rules.
abstract final class Col {
  static const settings = 'settings';
  static const banners = 'banners';
  static const brands = 'brands';
  static const models = 'models';
  static const folders = 'folders';
  static const files = 'files';
  static const parts = 'parts';
  static const compat = 'compat';
  static const ics = 'ics';
  static const products = 'products';
  static const services = 'services';
  static const listings = 'listings';
  static const technicians = 'technicians';
  static const orders = 'orders';
  static const requests = 'requests';
  static const notices = 'notices';
  static const users = 'users';
}

/// One database record. Getters are forgiving so that a half-filled record
/// typed in by an admin can never crash the users app.
class Doc {
  const Doc(this.id, this.data);

  final String id;
  final Map<String, dynamic> data;

  String s(String key, [String fallback = '']) {
    final v = data[key];
    return v == null ? fallback : v.toString();
  }

  num n(String key, [num fallback = 0]) {
    final v = data[key];
    return v is num ? v : num.tryParse('$v') ?? fallback;
  }

  bool b(String key, [bool fallback = false]) {
    final v = data[key];
    return v is bool ? v : fallback;
  }

  List<String> list(String key) {
    final v = data[key];
    return v is List ? v.map((e) => '$e').toList() : const [];
  }

  List<Map<String, dynamic>> maps(String key) {
    final v = data[key];
    return v is List
        ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
        : const [];
  }

  DateTime get created =>
      DateTime.fromMillisecondsSinceEpoch(n('createdAt').toInt());
}

int nowMs() => DateTime.now().millisecondsSinceEpoch;

int byOrder(Doc a, Doc b) {
  final c = a.n('order', 9999).compareTo(b.n('order', 9999));
  return c != 0 ? c : a.s('name').compareTo(b.s('name'));
}

int byNewest(Doc a, Doc b) => b.n('createdAt').compareTo(a.n('createdAt'));

class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    this.name = '',
    this.phone = '',
    this.blocked = false,
  });

  final String uid;
  final String email;
  final String name;
  final String phone;
  final bool blocked;
}

/// An error whose message can be shown to the user as it is.
class FriendlyError implements Exception {
  const FriendlyError(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract class Backend {
  bool get isDemo;

  ValueListenable<AppUser?> get user;

  Stream<List<Doc>> watch(String col, {String? field, Object? equals});

  Future<String> add(String col, Map<String, dynamic> data);

  /// Creates or merges into the record [id].
  Future<void> set(String col, String id, Map<String, dynamic> data);

  Future<void> delete(String col, String id);

  /// Stores a file and returns the address to save on a record.
  Future<String> upload(Uint8List bytes, String name);

  Future<void> signIn(String email, String password);
  Future<void> signUp(
      {required String name,
      required String phone,
      required String email,
      required String password});
  Future<void> resetPassword(String email);
  Future<void> signOut();
  Future<void> deleteAccount(String password);
  Future<bool> isAdmin();
}

/// Set once by [startBackend] before the first frame.
late Backend backend;
