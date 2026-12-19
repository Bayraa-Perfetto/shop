import 'dart:async';
import '../services/online_shop.dart';
import 'package:flutter/foundation.dart';

import '../db/database_helper.dart';
import '../models/models.dart';
import '../services/firebase_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AppState extends ChangeNotifier {
  final _firebase = FirebaseService();
  bool get onlineAuth => FirebaseService.enabled;
  final _db = DatabaseHelper.instance;

  OnlineShop? _shop;
  final _subscriptions = <StreamSubscription<dynamic>>[];
  String? onlineError;
  void _watch(AppUser u) {
    _shop = OnlineShop();
    void error(Object e) { onlineError = e.toString(); notifyListeners(); }
    _subscriptions.add(_shop!.catalog().listen((v) { products = v; _syncCart(); notifyListeners(); }, onError: error));
    _subscriptions.add(_shop!.history(u).listen((v) { myOrders = v; notifyListeners(); }, onError: error));
    if (u.isAdmin) _subscriptions.add(_shop!.history(u, all: true).listen((v) { allOrders = v; notifyListeners(); }, onError: error));
  }
  Future<void> restore() async {
    if (!onlineAuth) return;
    try { final u = await _firebase.restore(); if (u != null) await _activate(u); } catch (_) { await _firebase.logout(); }
  }
  AppUser? user;
  List<Product> products = [];
  List<OrderModel> myOrders = [];
  List<OrderModel> allOrders = [];
  final Map<int, CartItem> cart = {};

  Set<int> favorites = {};
  List<String> addresses = [];
  Future<void> toggleFavorite(int id) async {
    final uid = user!.id;
    await _db.favorite(uid, id, !favorites.contains(id));
    if (user?.id != uid) return;
    favorites = await _db.favorites(uid);
    notifyListeners();
  }

  List<Product> get recommended {
    final scores = <String, int>{};
    for (final o in myOrders) {
      for (final i in o.items) {
        scores[i.name] = (scores[i.name] ?? 0) + i.qty;
      }
    }
    final list = products.where((p) => !p.isAdult && p.stock > 0).toList();
    list.sort((a, b) => (scores[b.name] ?? 0).compareTo(scores[a.name] ?? 0));
    return list.take(4).toList();
  }

  String category = 'Бүгд';
  String query = '';

  // ---------- Нэвтрэлт ----------
  Future<bool> login(String phone, String password) async {
    final u = onlineAuth
        ? await _firebase.login(phone.trim(), password)
        : await _db.login(phone.trim(), password);
    if (u == null) return false;
    await _activate(u);
    return true;
  }

  Future<void> _activate(AppUser u) async {
    products = onlineAuth ? [] : await _db.products();
    myOrders = onlineAuth ? [] : await _db.orders(userId: u.id);
    allOrders = !onlineAuth && u.isAdmin ? await _db.orders() : [];
    favorites = await _db.favorites(u.id);
    addresses = await _db.addresses(u.id);
    user = u;
    if (onlineAuth) _watch(u);
    notifyListeners();
  }

  Future<String?> register(
      String name, String phone, String password, DateTime birth,
      {String? email}) async {
    if (onlineAuth) {
      try {
        await _firebase.register(email ?? '', password, name, phone, birth);
        return null;
      } on FirebaseAuthException catch (e) {
        return e.code == 'email-already-in-use'
            ? 'Email бүртгэлтэй байна'
            : 'Firebase бүртгэлийн алдаа: ${e.code}';
      }
    }
    return _db.register(name.trim(), phone.trim(), password, birth);
  }

  Future<void> logout() async {
    for (final sub in _subscriptions) { await sub.cancel(); }
    _subscriptions.clear();
    _shop = null;
    if (onlineAuth) await _firebase.logout();
    user = null;
    favorites.clear();
    addresses.clear();
    cart.clear();
    category = 'Бүгд';
    query = '';
    myOrders = [];
    allOrders = [];
    notifyListeners();
  }

  Future<void> loadAll() async {
    if (onlineAuth) return;
    products = await _db.products();
    if (user != null) {
      myOrders = await _db.orders(userId: user!.id);
      if (user!.isAdmin) allOrders = await _db.orders();
    }
    _syncCart();
    notifyListeners();
  }

  /// Сагсыг одоогийн барааны мэдээллээр шинэчилнэ: устсан бараа, нөөц, үнэ, 21+ эрх.
  void _syncCart() {
    final fresh = <int, CartItem>{};
    for (final e in cart.entries) {
      final matches = products.where((p) => p.id == e.key);
      if (matches.isEmpty) continue;
      final p = matches.first;
      if (p.stock <= 0) continue;
      if (p.isAdult && !(user?.isAdult21 ?? false)) continue;
      fresh[e.key] = CartItem(p, e.value.qty > p.stock ? p.stock : e.value.qty);
    }
    cart
      ..clear()
      ..addAll(fresh);
  }

  Product? productById(int? id) {
    for (final p in products) {
      if (p.id == id) return p;
    }
    return null;
  }

  // ---------- Бараа шүүх ----------
  List<Product> get filtered => products.where((p) {
        final okCat = category == 'Бүгд' || p.category == category;
        final okQ =
            query.isEmpty || p.name.toLowerCase().contains(query.toLowerCase());
        return okCat && okQ;
      }).toList();

  void setCategory(String c) {
    category = c;
    notifyListeners();
  }

  void setQuery(String q) {
    query = q.trim();
    notifyListeners();
  }

  // ---------- Сагс ----------
  int get cartCount => cart.values.fold(0, (s, e) => s + e.qty);
  double get cartTotal => cart.values.fold(0, (s, e) => s + e.total);
  bool get cartHasAdult => cart.values.any((e) => e.product.isAdult);

  /// Амжилттай бол null, үгүй бол алдааны мессеж.
  String? addToCart(Product p) {
    if (p.isAdult && !(user?.isAdult21 ?? false)) {
      return 'Энэ бараа 21+ нас. Таны нас шаардлага хангахгүй байна.';
    }
    final cur = cart[p.id]?.qty ?? 0;
    if (cur + 1 > p.stock) return 'Нөөц хүрэлцэхгүй байна';
    if (cart.containsKey(p.id)) {
      cart[p.id]!.qty++;
    } else {
      cart[p.id!] = CartItem(p, 1);
    }
    notifyListeners();
    return null;
  }

  void changeQty(int productId, int delta) {
    final item = cart[productId];
    if (item == null) return;
    final n = item.qty + delta;
    if (n <= 0) {
      cart.remove(productId);
    } else if (n <= item.product.stock) {
      item.qty = n;
    }
    notifyListeners();
  }

  void removeFromCart(int productId) {
    cart.remove(productId);
    notifyListeners();
  }

  // ---------- Захиалга ----------
  Future<void> placeOrder(String address, Uint8List? signature) async {
    if (onlineAuth) {
      await _shop!.submit(user!, cart.values.toList(), address, signature);
      cart.clear();
      await _db.saveAddress(user!.id, address);
      addresses = await _db.addresses(user!.id);
      notifyListeners();
      return;
    }
    try {
      await _db.createOrder(
        userId: user!.id,
        items: cart.values.toList(),
        address: address,
        signature: signature,
      );
    } on StateError {
      await loadAll(); // сагсыг шинэ нөөц, үнэтэй тааруулна
      rethrow;
    }
    cart.clear();
    await _db.saveAddress(user!.id, address);
    addresses = await _db.addresses(user!.id);
    await loadAll();
  }

  // ---------- Админ ----------
  Future<void> seedOnlineCatalog() async {
    if (!onlineAuth || user?.isAdmin != true) throw StateError('Админ эрх шаардлагатай');
    if ((await _shop!.products.limit(1).get()).docs.isNotEmpty) throw StateError('Онлайн каталог хоосон биш');
    for (final p in await _db.products()) { await _shop!.save(p); }
  }
  Future<void> saveProduct(Product p) async {
    if (onlineAuth) { await _shop!.save(p); return; }
    await _db.saveProduct(p);
    await loadAll();
  }

  Future<void> deleteProduct(int id) async {
    if (onlineAuth) { await _shop!.remove(id); return; }
    await _db.deleteProduct(id);
    cart.remove(id);
    await loadAll();
  }

  Future<void> setOrderStatus(int id, String status) async {
    if (onlineAuth) { await _shop!.status(id, status); return; }
    try {
      await _db.updateOrderStatus(id, status);
    } finally {
      await loadAll();
    }
  }

  /// Хэрэглэгч өөрийн «Шинэ» захиалгыг цуцална (нөөц буцаж нэмэгдэнэ).
  Future<void> cancelMyOrder(int id) async {
    if (onlineAuth) { await _shop!.cancel(id); return; }
    try {
      await _db.cancelOrder(id, user!.id);
    } finally {
      await loadAll();
    }
  }
}
