import 'dart:typed_data';

/// Төрсөн огноогоос өнөөдрийн насыг тооцно.
int ageFrom(DateTime birth, [DateTime? now]) {
  final n = now ?? DateTime.now();
  var a = n.year - birth.year;
  if (n.month < birth.month || (n.month == birth.month && n.day < birth.day)) {
    a--;
  }
  return a;
}

class AppUser {
  final int id;
  final String? firebaseUid;
  final String? email;
  final String name;
  final String phone;
  final DateTime birthDate;
  final String role; // 'user' | 'admin'

  AppUser({
    required this.id,
    this.firebaseUid,
    this.email,
    required this.name,
    required this.phone,
    required this.birthDate,
    required this.role,
  });

  bool get isAdmin => role == 'admin';

  int get age => ageFrom(birthDate);

  bool get isAdult21 => age >= 21;

  factory AppUser.fromMap(Map<String, Object?> m) => AppUser(
        id: m['id'] as int,
        firebaseUid: m['firebase_uid'] as String?,
        email: m['email'] as String?,
        name: m['name'] as String,
        phone: m['phone'] as String,
        birthDate: DateTime.parse(m['birth_date'] as String),
        role: m['role'] as String,
      );
}

class Product {
  final int? id;
  final String name;
  final double price;
  final String category;
  final String emoji;
  final String imageUrl;
  final bool isAdult; // 21+ бараа эсэх
  final int stock;
  final String description;

  Product({
    this.id,
    required this.name,
    required this.price,
    required this.category,
    required this.emoji,
    this.imageUrl = '',
    required this.isAdult,
    required this.stock,
    required this.description,
  });

  factory Product.fromMap(Map<String, Object?> m) => Product(
        id: m['id'] as int,
        name: m['name'] as String,
        price: (m['price'] as num).toDouble(),
        category: m['category'] as String,
        emoji: m['emoji'] as String,
        imageUrl: m['image_url'] as String? ?? '',
        isAdult: (m['is_adult'] as int) == 1,
        stock: m['stock'] as int,
        description: m['description'] as String,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'price': price,
        'category': category,
        'emoji': emoji,
        'image_url': imageUrl,
        'is_adult': isAdult ? 1 : 0,
        'stock': stock,
        'description': description,
      };
}

class CartItem {
  final Product product;
  int qty;
  CartItem(this.product, this.qty);
  double get total => product.price * qty;
}

class OrderItem {
  final String name;
  final double price;
  final int qty;
  final bool isAdult;
  OrderItem(this.name, this.price, this.qty, this.isAdult);
}

class OrderModel {
  final int id;
  final int userId;
  final String userName;
  final double total;
  final String status;
  final DateTime createdAt;
  final String address;
  final Uint8List? signature;
  final List<OrderItem> items;

  OrderModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.total,
    required this.status,
    required this.createdAt,
    required this.address,
    required this.signature,
    required this.items,
  });

  bool get hasContract => signature != null;
}

const orderStatuses = [
  'Шинэ',
  'Баталгаажсан',
  'Хүргэлтэнд',
  'Хүргэгдсэн',
  'Цуцлагдсан',
];

const categories = [
  'Бүгд',
  'baraa',
  'Хүнс',
  'Ундаа',
  'Согтууруулах ундаа',
  'Тамхи',
];
