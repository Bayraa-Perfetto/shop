import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/models.dart';

/// Хуучин (давсгүй) SHA-256. Зөвхөн хуучин бүртгэлтэй нийцүүлэхэд ашиглана.
String hashPassword(String p) => sha256.convert(utf8.encode(p)).toString();

/// Давстай нууц үгийн хэш: `s1$<давс>$<sha256(давс + нууц үг)>`.
String makePasswordHash(String password, {String? salt}) {
  final s = salt ?? _newSalt();
  final h = sha256.convert(utf8.encode('$s$password')).toString();
  return 's1\$$s\$$h';
}

String _newSalt() {
  final r = Random.secure();
  return base64UrlEncode(List<int>.generate(16, (_) => r.nextInt(256)));
}

bool isLegacyHash(String stored) => !stored.startsWith('s1\$');

/// Хуучин болон шинэ хэш хоёуланг шалгана.
bool verifyPassword(String password, String stored) {
  if (isLegacyHash(stored)) return hashPassword(password) == stored;
  final parts = stored.split('\$');
  if (parts.length != 3) return false;
  return makePasswordHash(password, salt: parts[1]) == stored;
}

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();
  Database? _db;

  Future<Database> get db async => _db ??= await _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'grocery_shop.db');
    return openDatabase(path, version: 5, onUpgrade: (d, old, next) async {
      if (old < 2) {
        await d.execute(
            "ALTER TABLE products ADD COLUMN image_url TEXT NOT NULL DEFAULT ''");
      }
      if (old < 3) await _preferences(d);
      if (old < 4) await _indexes(d);
      if (old < 5) {
        await d.execute('ALTER TABLE users ADD COLUMN firebase_uid TEXT');
        await d.execute('ALTER TABLE users ADD COLUMN email TEXT');
        await d.execute(
            'CREATE UNIQUE INDEX idx_users_firebase_uid ON users(firebase_uid)');
      }
    }, onConfigure: (d) async {
      await d.execute('PRAGMA foreign_keys = ON');
    }, onCreate: (d, v) async {
      await d.execute('''
        CREATE TABLE users(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          firebase_uid TEXT UNIQUE,
          email TEXT,
          name TEXT NOT NULL,
          phone TEXT NOT NULL UNIQUE,
          password_hash TEXT NOT NULL,
          birth_date TEXT NOT NULL,
          role TEXT NOT NULL DEFAULT 'user'
        )''');
      await d.execute('''
        CREATE TABLE products(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          price REAL NOT NULL,
          category TEXT NOT NULL,
          emoji TEXT NOT NULL,
          image_url TEXT NOT NULL DEFAULT '',
          is_adult INTEGER NOT NULL DEFAULT 0,
          stock INTEGER NOT NULL DEFAULT 0,
          description TEXT NOT NULL DEFAULT ''
        )''');
      await d.execute('''
        CREATE TABLE orders(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id INTEGER NOT NULL,
          total REAL NOT NULL,
          status TEXT NOT NULL,
          created_at TEXT NOT NULL,
          address TEXT NOT NULL,
          signature BLOB,
          FOREIGN KEY(user_id) REFERENCES users(id)
        )''');
      await d.execute('''
        CREATE TABLE order_items(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          order_id INTEGER NOT NULL,
          product_id INTEGER NOT NULL,
          name TEXT NOT NULL,
          price REAL NOT NULL,
          qty INTEGER NOT NULL,
          is_adult INTEGER NOT NULL DEFAULT 0,
          FOREIGN KEY(order_id) REFERENCES orders(id)
        )''');
      await _preferences(d);
      await _indexes(d);
      await _seed(d);
    });
  }

  Future<void> _preferences(Database d) async {
    await d.execute(
        'CREATE TABLE IF NOT EXISTS favorites(user_id INTEGER, product_id INTEGER, PRIMARY KEY(user_id, product_id))');
    await d.execute(
        'CREATE TABLE IF NOT EXISTS addresses(user_id INTEGER, address TEXT, PRIMARY KEY(user_id, address))');
  }

  Future<void> _indexes(Database d) async {
    await d.execute(
        'CREATE INDEX IF NOT EXISTS idx_orders_user ON orders(user_id)');
    await d.execute(
        'CREATE INDEX IF NOT EXISTS idx_items_order ON order_items(order_id)');
  }

  // ---------- Дуртай бараа, хаяг ----------
  Future<Set<int>> favorites(int uid) async {
    final rows = await (await db)
        .query('favorites', where: 'user_id = ?', whereArgs: [uid]);
    return rows.map((r) => r['product_id'] as int).toSet();
  }

  Future<void> favorite(int uid, int pid, bool add) async {
    final d = await db;
    if (add) {
      await d.insert('favorites', {'user_id': uid, 'product_id': pid},
          conflictAlgorithm: ConflictAlgorithm.ignore);
    } else {
      await d.delete('favorites',
          where: 'user_id = ? AND product_id = ?', whereArgs: [uid, pid]);
    }
  }

  Future<List<String>> addresses(int uid) async {
    final rows = await (await db)
        .query('addresses', where: 'user_id = ?', whereArgs: [uid]);
    return rows.map((r) => r['address'] as String).toList();
  }

  Future<void> saveAddress(int uid, String address) async {
    await (await db).insert('addresses', {'user_id': uid, 'address': address},
        conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> deleteAddress(int uid, String address) async {
    await (await db).delete('addresses',
        where: 'user_id = ? AND address = ?', whereArgs: [uid, address]);
  }

  Future<void> _seed(Database d) async {
    await d.insert('users', {
      'name': 'Админ',
      'phone': '99999999',
      'password_hash': makePasswordHash('admin123'),
      'birth_date': '1990-01-01',
      'role': 'admin',
    });
    final items = <Product>[
      Product(
          name: 'Сүү 1л',
          price: 3200,
          category: 'Хүнс',
          emoji: '🥛',
          isAdult: false,
          stock: 50,
          description: 'Шинэхэн үхрийн сүү'),
      Product(
          name: 'Талх',
          price: 2500,
          category: 'Хүнс',
          emoji: '🍞',
          isAdult: false,
          stock: 40,
          description: 'Өдөр бүр шинэхэн талх'),
      Product(
          name: 'Өндөг 10ш',
          price: 6500,
          category: 'Хүнс',
          emoji: '🥚',
          isAdult: false,
          stock: 30,
          description: 'Тахианы өндөг'),
      Product(
          name: 'Алим 1кг',
          price: 7800,
          category: 'Хүнс',
          emoji: '🍎',
          isAdult: false,
          stock: 25,
          description: 'Улаан алим'),
      Product(
          name: 'Кока кола 1.5л',
          price: 3800,
          category: 'Ундаа',
          emoji: '🥤',
          isAdult: false,
          stock: 60,
          description: 'Хийжүүлсэн ундаа'),
      Product(
          name: 'Жүүс 1л',
          price: 4500,
          category: 'Ундаа',
          emoji: '🧃',
          isAdult: false,
          stock: 35,
          description: 'Жимсний жүүс'),
      Product(
          name: 'Архи 0.5л',
          price: 18000,
          category: 'Согтууруулах ундаа',
          emoji: '🍶',
          isAdult: true,
          stock: 20,
          description: '21+ нас. Гэрээ шаардлагатай.'),
      Product(
          name: 'Шар айраг 0.5л',
          price: 4200,
          category: 'Согтууруулах ундаа',
          emoji: '🍺',
          isAdult: true,
          stock: 80,
          description: '21+ нас. Гэрээ шаардлагатай.'),
      Product(
          name: 'Дарс 0.75л',
          price: 35000,
          category: 'Согтууруулах ундаа',
          emoji: '🍷',
          isAdult: true,
          stock: 15,
          description: '21+ нас. Гэрээ шаардлагатай.'),
      Product(
          name: 'Тамхи',
          price: 6000,
          category: 'Тамхи',
          emoji: '🚬',
          isAdult: true,
          stock: 100,
          description: '21+ нас. Гэрээ шаардлагатай.'),
      Product(
          name: 'nomi',
          price: 4500,
          category: 'baraa',
          emoji: '🧃',
          isAdult: false,
          stock: 12,
          description: 'medkue '),
    ];
    for (final p in items) {
      await d.insert('products', p.toMap());
    }
  }

  // ---------- Хэрэглэгч ----------
  Future<AppUser?> login(String phone, String password) async {
    final d = await db;
    final r = await d.query('users', where: 'phone = ?', whereArgs: [phone]);
    if (r.isEmpty || r.first['firebase_uid'] != null) return null;
    final stored = r.first['password_hash'] as String;
    if (!verifyPassword(password, stored)) return null;
    // Хуучин давсгүй хэшийг нэвтрэх үед шинэчилнэ.
    if (isLegacyHash(stored)) {
      await d.update('users', {'password_hash': makePasswordHash(password)},
          where: 'id = ?', whereArgs: [r.first['id']]);
    }
    return AppUser.fromMap(r.first);
  }

  /// Амжилттай бол null, алдаа гарвал алдааны мессеж буцаана.
  Future<String?> register(
      String name, String phone, String password, DateTime birth) async {
    final d = await db;
    final exists =
        await d.query('users', where: 'phone = ?', whereArgs: [phone]);
    if (exists.isNotEmpty) return 'Энэ утасны дугаар бүртгэлтэй байна';
    await d.insert('users', {
      'name': name,
      'phone': phone,
      'password_hash': makePasswordHash(password),
      'birth_date': birth.toIso8601String().substring(0, 10),
      'role': 'user',
    });
    return null;
  }

  // Firebase identity is mapped to a separate local integer ID.
  Future<AppUser> cacheFirebaseUser(String uid, String email, String name,
      String phone, String birth, String role) async {
    final d = await db;
    return d.transaction((txn) async {
      final rows =
          await txn.query('users', where: 'firebase_uid = ?', whereArgs: [uid]);
      final values = <String, Object?>{
        'firebase_uid': uid,
        'email': email,
        'name': name,
        'phone': phone,
        'birth_date': birth,
        'role': role,
      };
      if (rows.isEmpty) {
        // Never silently link an existing local account by phone number.
        values['password_hash'] = makePasswordHash(_newSalt());
        await txn.insert('users', values);
      } else {
        await txn.update('users', values,
            where: 'firebase_uid = ?', whereArgs: [uid]);
      }
      final result =
          await txn.query('users', where: 'firebase_uid = ?', whereArgs: [uid]);
      return AppUser.fromMap(result.single);
    });
  }

  // ---------- Бараа ----------
  Future<List<Product>> products() async {
    final d = await db;
    final r = await d.query('products', orderBy: 'id');
    return r.map(Product.fromMap).toList();
  }

  Future<void> saveProduct(Product p) async {
    final d = await db;
    if (p.id == null) {
      await d.insert('products', p.toMap());
    } else {
      await d.update('products', p.toMap(), where: 'id = ?', whereArgs: [p.id]);
    }
  }

  Future<void> deleteProduct(int id) async {
    final d = await db;
    await d.transaction((txn) async {
      await txn.delete('favorites', where: 'product_id = ?', whereArgs: [id]);
      await txn.delete('products', where: 'id = ?', whereArgs: [id]);
    });
  }

  // ---------- Захиалга ----------
  Future<int> createOrder({
    required int userId,
    required List<CartItem> items,
    required String address,
    Uint8List? signature,
  }) async {
    final d = await db;
    return d.transaction((txn) async {
      if (items.isEmpty || address.trim().isEmpty) {
        throw StateError('Сагс эсвэл хаяг хоосон байна');
      }
      final users =
          await txn.query('users', where: 'id = ?', whereArgs: [userId]);
      if (users.isEmpty) throw StateError('Хэрэглэгч олдсонгүй');
      final user = AppUser.fromMap(users.first);
      final verified = <CartItem>[];
      for (final item in items) {
        final rows = await txn
            .query('products', where: 'id = ?', whereArgs: [item.product.id]);
        if (rows.isEmpty) throw StateError('Бараа олдсонгүй');
        final p = Product.fromMap(rows.first);
        if (item.qty <= 0 || item.qty > p.stock) {
          throw StateError('«${p.name}» — нөөц хүрэлцэхгүй байна');
        }
        if (p.price != item.product.price ||
            p.isAdult != item.product.isAdult) {
          throw StateError(
              '«${p.name}» барааны мэдээлэл өөрчлөгдсөн. Сагсаа шинэчиллээ, дахин шалгана уу');
        }
        if (p.isAdult &&
            (!user.isAdult21 || signature == null || signature.isEmpty)) {
          throw StateError('21+ нас болон гэрээ шаардлагатай');
        }
        verified.add(CartItem(p, item.qty));
      }
      final total = verified.fold<double>(0, (s, e) => s + e.total);
      final id = await txn.insert('orders', {
        'user_id': userId,
        'total': total,
        'status': 'Шинэ',
        'created_at': DateTime.now().toIso8601String(),
        'address': address,
        'signature': signature,
      });
      for (final i in verified) {
        await txn.insert('order_items', {
          'order_id': id,
          'product_id': i.product.id,
          'name': i.product.name,
          'price': i.product.price,
          'qty': i.qty,
          'is_adult': i.product.isAdult ? 1 : 0,
        });
        await txn.rawUpdate(
            'UPDATE products SET stock = stock - ? WHERE id = ?',
            [i.qty, i.product.id]);
      }
      return id;
    });
  }

  /// userId өгвөл тухайн хэрэглэгчийн, өгөхгүй бол бүх захиалга.
  /// Захиалгын бараануудыг нэг query-гээр авна (N+1 биш).
  Future<List<OrderModel>> orders({int? userId}) async {
    final d = await db;
    final args = userId != null ? [userId] : <Object?>[];
    final rows = await d.rawQuery('''
      SELECT o.*, u.name AS user_name FROM orders o
      JOIN users u ON u.id = o.user_id
      ${userId != null ? 'WHERE o.user_id = ?' : ''}
      ORDER BY o.id DESC''', args);
    final itemRows = await d.rawQuery('''
      SELECT oi.* FROM order_items oi
      JOIN orders o ON o.id = oi.order_id
      ${userId != null ? 'WHERE o.user_id = ?' : ''}
      ORDER BY oi.id''', args);
    final byOrder = <int, List<OrderItem>>{};
    for (final e in itemRows) {
      byOrder.putIfAbsent(e['order_id'] as int, () => []).add(OrderItem(
            e['name'] as String,
            (e['price'] as num).toDouble(),
            e['qty'] as int,
            (e['is_adult'] as int) == 1,
          ));
    }
    return rows
        .map((r) => OrderModel(
              id: r['id'] as int,
              userId: r['user_id'] as int,
              userName: r['user_name'] as String,
              total: (r['total'] as num).toDouble(),
              status: r['status'] as String,
              createdAt: DateTime.parse(r['created_at'] as String),
              address: r['address'] as String,
              signature: r['signature'] as Uint8List?,
              items: byOrder[r['id'] as int] ?? const [],
            ))
        .toList();
  }

  /// Төлөв солино. Цуцлахад нөөцийг буцааж нэмнэ, цуцлалтыг буцаахад дахин хасна.
  Future<void> updateOrderStatus(int id, String status) async {
    final d = await db;
    await d.transaction((txn) => _applyStatus(txn, id, status));
  }

  /// Хэрэглэгч зөвхөн өөрийн «Шинэ» захиалгыг цуцалж болно.
  Future<void> cancelOrder(int id, int userId) async {
    final d = await db;
    await d.transaction((txn) async {
      final rows = await txn.query('orders',
          where: 'id = ? AND user_id = ?', whereArgs: [id, userId]);
      if (rows.isEmpty) throw StateError('Захиалга олдсонгүй');
      if (rows.first['status'] != 'Шинэ') {
        throw StateError('Зөвхөн «Шинэ» төлөвтэй захиалгыг цуцалж болно');
      }
      await _applyStatus(txn, id, 'Цуцлагдсан');
    });
  }

  Future<void> _applyStatus(Transaction txn, int id, String status) async {
    final rows = await txn.query('orders',
        columns: ['status'], where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return;
    final old = rows.first['status'] as String;
    if (old == status) return;
    const cancelled = 'Цуцлагдсан';
    final items =
        await txn.query('order_items', where: 'order_id = ?', whereArgs: [id]);
    if (status == cancelled && old != cancelled) {
      for (final i in items) {
        await txn.rawUpdate(
            'UPDATE products SET stock = stock + ? WHERE id = ?',
            [i['qty'], i['product_id']]);
      }
    } else if (old == cancelled && status != cancelled) {
      for (final i in items) {
        final p = await txn.query('products',
            columns: ['stock'], where: 'id = ?', whereArgs: [i['product_id']]);
        if (p.isEmpty || (p.first['stock'] as int) < (i['qty'] as int)) {
          throw StateError(
              '«${i['name']}» нөөц хүрэлцэхгүй тул цуцлалтыг буцааж чадсангүй');
        }
      }
      for (final i in items) {
        await txn.rawUpdate(
            'UPDATE products SET stock = stock - ? WHERE id = ?',
            [i['qty'], i['product_id']]);
      }
    }
    await txn.update('orders', {'status': status},
        where: 'id = ?', whereArgs: [id]);
  }
}
