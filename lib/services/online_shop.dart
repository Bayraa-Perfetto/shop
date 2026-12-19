import 'dart:math';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/models.dart';

class OnlineShop {
  final db = FirebaseFirestore.instance;
  String get uid => FirebaseAuth.instance.currentUser!.uid;
  CollectionReference<Map<String,dynamic>> get products => db.collection('products');
  CollectionReference<Map<String,dynamic>> get orders => db.collection('orders');
  int newId() => DateTime.now().millisecondsSinceEpoch * 1000 + Random.secure().nextInt(1000);
  Stream<List<Product>> catalog() => products.snapshots().map((s) => s.docs.map((d) => Product.fromMap(d.data())).toList());
  Stream<List<OrderModel>> history(AppUser u, {bool all = false}) => (all ? orders : orders.where('uid', isEqualTo: uid)).snapshots().map((s) {
    final result = s.docs.map((d) {
      final m = d.data();
      return OrderModel(id: m['id'] as int, userId: u.id, userName: m['name'] as String, total: (m['total'] as num).toDouble(), status: m['status'] as String, createdAt: (m['created'] as Timestamp?)?.toDate() ?? DateTime.now(), address: m['address'] as String, signature: (m['signature'] as Blob?)?.bytes, items: (m['items'] as List).map((v) => OrderItem(v['name'] as String,(v['price'] as num).toDouble(),v['qty'] as int,v['adult'] as bool)).toList());
    }).toList();
    result.sort((a,b) => b.createdAt.compareTo(a.createdAt));
    return result;
  });
  Future<void> save(Product p) async {
    final id = p.id ?? newId();
    await products.doc('$id').set({...p.toMap(), 'id': id});
  }
  Future<void> remove(int id) => products.doc('$id').delete();
  Future<void> submit(AppUser u, List<CartItem> cart, String address, Uint8List? signature) async {
    if (cart.isEmpty || cart.length > 30) throw StateError('Сагс 1–30 төрлийн бараатай байна');
    if (signature != null && signature.length > 200000) throw StateError('Гарын үсгийн хэмжээ хэтэрсэн');
    final id = newId();
    await orders.doc('$id').set({'id':id,'uid':uid,'name':u.name,'address':address,'created':FieldValue.serverTimestamp(),'status':'Шинэ','total':cart.fold<double>(0,(s,i)=>s+i.total),'signature':signature == null ? null : Blob(signature),'items':cart.map((i)=>{'id':i.product.id,'name':i.product.name,'price':i.product.price,'qty':i.qty,'adult':i.product.isAdult}).toList()});
  }
  Future<void> status(int id, String next) async {
    final ref = orders.doc('$id');
    await db.runTransaction((tx) async {
      final m = (await tx.get(ref)).data()!;
      final old = m['status'];
      if (old == next) return;
      if (old == 'Шинэ' && next == 'Баталгаажсан') {
        final items = <Map<String,dynamic>>[];
        final updates = <DocumentReference<Map<String,dynamic>>,int>{};
        double total = 0;
        final profile = (await tx.get(db.collection('users').doc(m['uid'] as String))).data()!;
        for (final raw in m['items'] as List) {
          final r = products.doc('${raw['id']}');
          final p = Product.fromMap((await tx.get(r)).data()!);
          final qty = raw['qty'] as int;
          if (qty <= 0 || updates.containsKey(r) || qty > p.stock) throw StateError('Нөөц эсвэл тоо буруу');
          if (p.isAdult && (ageFrom(DateTime.parse(profile['birth_date'] as String)) < 21 || m['signature'] == null)) throw StateError('21+ шаардлага хангаагүй');
          if (p.price != raw['price']) throw StateError('Үнэ өөрчлөгдсөн. Захиалгыг цуцалж дахин үүсгэнэ.');
          updates[r] = p.stock-qty;
          total += p.price*qty;
          items.add({'id':p.id,'name':p.name,'price':p.price,'qty':qty,'adult':p.isAdult});
        }
        for (final e in updates.entries) {tx.update(e.key, {'stock':e.value});}
        tx.update(ref, {'status':next,'total':total,'items':items});
      } else if ((old == 'Шинэ' && next == 'Цуцлагдсан') || (old == 'Баталгаажсан' && next == 'Хүргэлтэнд') || (old == 'Хүргэлтэнд' && next == 'Хүргэгдсэн')) {
        tx.update(ref, {'status':next});
      } else {throw StateError('Захиалгын төлөвийн дараалал буруу');}
    });
  }
  Future<void> cancel(int id) => orders.doc('$id').update({'status':'Цуцлагдсан'});
}
