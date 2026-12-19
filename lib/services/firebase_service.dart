import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../db/database_helper.dart';
import '../models/models.dart';

class FirebaseService {
  static bool get enabled => Platform.isAndroid;
  FirebaseAuth get _auth => FirebaseAuth.instance;
  CollectionReference<Map<String, dynamic>> get _users =>
      FirebaseFirestore.instance.collection('users');

  Future<void> register(String email, String password, String name,
      String phone, DateTime birth) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user!;
    try {
      await _users.doc(user.uid).set({
        'email': user.email!,
        'name': name.trim(),
        'phone': phone.trim(),
        'birth_date': birth.toIso8601String().substring(0, 10),
      });
    } catch (_) {
      try {
        await user.delete();
      } catch (_) {/* account cleanup may require retry */}
      rethrow;
    } finally {
      await _auth.signOut();
    }
  }

  Future<AppUser> login(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return _profile(credential.user!);
  }

  Future<AppUser?> restore() async {
    final user = _auth.currentUser;
    return user == null ? null : await _profile(user);
  }

  Future<AppUser> _profile(User user) async {
    try {
      final profile = (await _users.doc(user.uid).get()).data();
      if (profile == null) throw StateError('Хэрэглэгчийн мэдээлэл олдсонгүй');
      final admin = (await FirebaseFirestore.instance.collection('admins').doc(user.uid).get()).exists;
      return await DatabaseHelper.instance.cacheFirebaseUser(
        user.uid,
        user.email!,
        profile['name'] as String,
        profile['phone'] as String,
        profile['birth_date'] as String,
        admin ? 'admin' : 'user',
      );
    } catch (_) {
      await _auth.signOut();
      rethrow;
    }
  }

  Future<void> logout() => _auth.signOut();
}
