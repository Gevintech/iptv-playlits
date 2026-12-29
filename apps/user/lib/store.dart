import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:repair_core/repair_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

late Store store;

/// Things that live on this phone only: cart, saved items, and which notices
/// were already read. Also mirrors the shop settings set by the admin.
class Store extends ChangeNotifier {
  Store._(this._prefs) {
    final c = _prefs.getString('cart');
    if (c != null) cart.addAll(Map<String, int>.from(jsonDecode(c) as Map));
    saved.addAll(_prefs.getStringList('saved') ?? const []);
    seenNotices = _prefs.getInt('seenNotices') ?? 0;
    welcomed = _prefs.getBool('welcomed') ?? false;
    hadAccount = _prefs.getBool('hadAccount') ?? false;
    _sub = backend.watch(Col.settings).listen((docs) {
      settings = docs.where((d) => d.id == 'app').firstOrNull ?? settings;
      notifyListeners();
    }, onError: (Object _) {});
  }

  static Future<Store> open() async =>
      Store._(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;
  late final StreamSubscription<Object?> _sub;

  /// Product id -> quantity.
  final cart = <String, int>{};

  /// `collection/id`
  final saved = <String>{};
  int seenNotices = 0;

  /// The welcome pages were already shown.
  bool welcomed = false;

  /// Someone logged in on this phone before, so show Log in, not Sign up.
  bool hadAccount = false;
  Doc settings = const Doc('app', {});

  int get cartCount => cart.values.fold(0, (a, b) => a + b);

  String money(num v) => '${settings.s('currency', 'UGX')} ${thousands(v)}';

  void setQty(String id, int qty) {
    if (qty <= 0) {
      cart.remove(id);
    } else {
      cart[id] = qty;
    }
    _prefs.setString('cart', jsonEncode(cart));
    notifyListeners();
  }

  void clearCart() {
    cart.clear();
    _prefs.remove('cart');
    notifyListeners();
  }

  bool isSaved(String col, String id) => saved.contains('$col/$id');

  void toggleSaved(String col, String id) {
    final k = '$col/$id';
    saved.contains(k) ? saved.remove(k) : saved.add(k);
    _prefs.setStringList('saved', saved.toList());
    notifyListeners();
  }

  void finishWelcome() {
    welcomed = true;
    _prefs.setBool('welcomed', true);
    notifyListeners();
  }

  void rememberAccount() {
    hadAccount = true;
    _prefs.setBool('hadAccount', true);
  }

  void markNoticesSeen() {
    seenNotices = nowMs();
    _prefs.setInt('seenNotices', seenNotices);
    notifyListeners();
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
