import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backend.dart';
import 'demo_data.dart';

/// Keeps everything on this phone. Used until Firebase is connected.
class DemoBackend implements Backend {
  DemoBackend._(this._prefs, this._data);

  static const _key = 'demo_db_v1';
  static const _userKey = 'demo_user_v1';

  static Future<DemoBackend> open() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    final data = <String, Map<String, Map<String, dynamic>>>{};
    final source = saved == null
        ? demoData()
        : (jsonDecode(saved) as Map<String, dynamic>);
    source.forEach((col, docs) {
      data[col] = {
        for (final e in (docs as Map).entries)
          '${e.key}': Map<String, dynamic>.from(e.value as Map),
      };
    });
    final b = DemoBackend._(prefs, data);
    final u = prefs.getString(_userKey);
    if (u != null) b._user.value = b._userOf(u);
    return b;
  }

  final SharedPreferences _prefs;
  final Map<String, Map<String, Map<String, dynamic>>> _data;
  final _changes = StreamController<String>.broadcast();
  final _user = ValueNotifier<AppUser?>(null);
  int _seq = 0;

  @override
  bool get isDemo => true;

  @override
  ValueListenable<AppUser?> get user => _user;

  Map<String, Map<String, dynamic>> _col(String c) => _data[c] ??= {};

  @override
  Stream<List<Doc>> watch(String col, {String? field, Object? equals}) {
    List<Doc> read() => [
          for (final e in _col(col).entries)
            if (field == null || e.value[field] == equals)
              Doc(e.key, Map.of(e.value)),
        ];
    late StreamController<List<Doc>> out;
    StreamSubscription<String>? sub;
    out = StreamController(
      onListen: () {
        out.add(read());
        sub = _changes.stream.where((c) => c == col).listen((_) {
          out.add(read());
        });
      },
      onCancel: () {
        sub?.cancel();
      },
    );
    return out.stream;
  }

  Future<void> _save(String col) async {
    _changes.add(col);
    await _prefs.setString(_key, jsonEncode(_data));
  }

  @override
  Future<String> add(String col, Map<String, dynamic> data) async {
    final id = 'd${nowMs()}_${_seq++}';
    _col(col)[id] = Map.of(data);
    await _save(col);
    return id;
  }

  @override
  Future<void> set(String col, String id, Map<String, dynamic> data) async {
    _col(col)[id] = {...?_col(col)[id], ...data};
    if (col == Col.users && _user.value?.uid == id) _user.value = _userOf(id);
    await _save(col);
  }

  @override
  Future<void> delete(String col, String id) async {
    _col(col).remove(id);
    await _save(col);
  }

  @override
  Future<String> upload(Uint8List bytes, String name) async {
    if (bytes.length > 3 * 1024 * 1024) {
      throw const FriendlyError(
          'Demo mode can only keep files up to 3 MB. Paste a link instead.');
    }
    return 'data:application/octet-stream;base64,${base64Encode(bytes)}';
  }

  AppUser? _userOf(String uid) {
    final d = _col(Col.users)[uid];
    if (d == null) return null;
    final doc = Doc(uid, d);
    return AppUser(
        uid: uid,
        email: doc.s('email'),
        name: doc.s('name'),
        phone: doc.s('phone'),
        blocked: doc.b('blocked'));
  }

  String _uid(String email) => 'u_${email.trim().toLowerCase()}';

  @override
  Future<void> signIn(String email, String password) async {
    final uid = _uid(email);
    if (_col(Col.users)[uid] == null) {
      await set(Col.users, uid, {
        'email': email.trim(),
        'name': email.split('@').first,
        'phone': '',
        'createdAt': nowMs(),
      });
    }
    await _prefs.setString(_userKey, uid);
    _user.value = _userOf(uid);
  }

  @override
  Future<void> signUp(
      {required String name,
      required String phone,
      required String email,
      required String password}) async {
    await set(Col.users, _uid(email), {
      'email': email.trim(),
      'name': name,
      'phone': phone,
      'createdAt': nowMs(),
    });
    await signIn(email, password);
  }

  @override
  Future<void> resetPassword(String email) async {}

  @override
  Future<void> signOut() async {
    await _prefs.remove(_userKey);
    _user.value = null;
  }

  @override
  Future<void> deleteAccount(String password) async {
    final uid = _user.value?.uid;
    if (uid == null) return;
    _col(Col.listings).removeWhere((_, d) => d['ownerId'] == uid);
    await _save(Col.listings);
    await delete(Col.technicians, uid);
    await delete(Col.users, uid);
    await signOut();
  }

  @override
  Future<bool> isAdmin() async => _user.value != null;
}
