import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import 'backend.dart';
import 'firebase_config.dart';

class FirebaseBackend implements Backend {
  FirebaseBackend._() {
    _onAuth(_auth.currentUser);
    _auth.authStateChanges().listen((u) {
      if (u?.uid != _user.value?.uid) _onAuth(u);
    });
  }

  static Future<FirebaseBackend> open() async {
    await Firebase.initializeApp(options: FirebaseConfig.options);
    // Keep a copy on the phone so lists still open without internet.
    FirebaseFirestore.instance.settings =
        const Settings(persistenceEnabled: true);
    return FirebaseBackend._();
  }

  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;
  final _user = ValueNotifier<AppUser?>(null);
  StreamSubscription<Object?>? _profile;

  static const _slow = Duration(seconds: 15);

  void _onAuth(User? u) {
    _profile?.cancel();
    if (u == null) {
      _user.value = null;
      return;
    }
    _user.value = AppUser(uid: u.uid, email: u.email ?? '');
    _profile = _db.collection(Col.users).doc(u.uid).snapshots().listen((snap) {
      final d = Doc(u.uid, snap.data() ?? const {});
      _user.value = AppUser(
          uid: u.uid,
          email: u.email ?? '',
          name: d.s('name'),
          phone: d.s('phone'),
          blocked: d.b('blocked'));
    }, onError: (Object _) {});
  }

  @override
  bool get isDemo => false;

  @override
  ValueListenable<AppUser?> get user => _user;

  @override
  Stream<List<Doc>> watch(String col, {String? field, Object? equals}) {
    Query<Map<String, dynamic>> q = _db.collection(col);
    if (field != null) q = q.where(field, isEqualTo: equals);
    return q
        .snapshots()
        .map((s) => [for (final d in s.docs) Doc(d.id, d.data())]);
  }

  /// Firestore queues writes while offline and only finishes them once the
  /// server answers, so a plain await would spin for ever without internet.
  Future<void> _write(Future<void> f) async {
    try {
      await f.timeout(_slow);
    } on TimeoutException {
      throw const FriendlyError(
          'Your internet is slow or off. We saved this and will send it '
          'when you are back online. Do not send it again.');
    } on FirebaseException catch (e) {
      throw FriendlyError(e.code == 'permission-denied'
          ? 'You are not allowed to do this.'
          : 'Something went wrong. Please try again.');
    }
  }

  @override
  Future<String> add(String col, Map<String, dynamic> data) async {
    final ref = _db.collection(col).doc();
    await _write(ref.set(data));
    return ref.id;
  }

  @override
  Future<void> set(String col, String id, Map<String, dynamic> data) =>
      _write(_db.collection(col).doc(id).set(data, SetOptions(merge: true)));

  @override
  Future<void> delete(String col, String id) =>
      _write(_db.collection(col).doc(id).delete());

  @override
  Future<String> upload(Uint8List bytes, String name) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw const FriendlyError('Please log in first.');
    final safe = name.replaceAll(RegExp(r'[^\w.\-]'), '_');
    final lower = safe.toLowerCase();
    final type = lower.endsWith('.pdf')
        ? 'application/pdf'
        : lower.endsWith('.png')
            ? 'image/png'
            : lower.endsWith('.webp')
                ? 'image/webp'
                : 'image/jpeg';
    try {
      final ref =
          FirebaseStorage.instance.ref('uploads/$uid/${nowMs()}_$safe');
      await ref.putData(bytes, SettableMetadata(contentType: type));
      return await ref.getDownloadURL();
    } on FirebaseException {
      throw const FriendlyError(
          'The file could not be uploaded. Check your internet and try again.');
    }
  }

  Future<T> _authCall<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on FirebaseAuthException catch (e) {
      throw FriendlyError(switch (e.code) {
        'invalid-email' => 'That email address is not correct.',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' =>
          'Wrong email or password.',
        'email-already-in-use' =>
          'This email already has an account. Log in instead.',
        'weak-password' => 'Use a longer password (6 letters or more).',
        'network-request-failed' => 'No internet. Please try again.',
        'too-many-requests' => 'Too many tries. Wait a little and try again.',
        _ => 'Something went wrong. Please try again.',
      });
    }
  }

  @override
  Future<void> signIn(String email, String password) => _authCall(() => _auth
      .signInWithEmailAndPassword(email: email.trim(), password: password));

  @override
  Future<void> signUp(
          {required String name,
          required String phone,
          required String email,
          required String password}) =>
      _authCall(() async {
        final c = await _auth.createUserWithEmailAndPassword(
            email: email.trim(), password: password);
        await set(Col.users, c.user!.uid, {
          'name': name,
          'phone': phone,
          'email': email.trim(),
          'createdAt': nowMs(),
        });
      });

  @override
  Future<void> resetPassword(String email) =>
      _authCall(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> deleteAccount(String password) => _authCall(() async {
        final u = _auth.currentUser;
        if (u == null) return;
        // Firebase only deletes accounts that proved their password recently.
        await u.reauthenticateWithCredential(EmailAuthProvider.credential(
            email: u.email ?? '', password: password));
        final mine = await _db
            .collection(Col.listings)
            .where('ownerId', isEqualTo: u.uid)
            .get();
        for (final d in mine.docs) {
          await delete(Col.listings, d.id);
        }
        await delete(Col.technicians, u.uid);
        await delete(Col.users, u.uid);
        await u.delete();
      });

  @override
  Future<bool> isAdmin() async {
    final u = _auth.currentUser;
    if (u == null) return false;
    try {
      return (await _db.collection('admins').doc(u.uid).get().timeout(_slow))
          .exists;
    } on TimeoutException {
      throw const FriendlyError('No internet. Please try again.');
    } on FirebaseException {
      throw const FriendlyError('Could not check your account. Try again.');
    }
  }
}
