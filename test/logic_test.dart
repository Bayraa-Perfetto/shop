import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_shop/db/database_helper.dart';
import 'package:grocery_shop/models/models.dart';
import 'package:grocery_shop/theme.dart';

void main() {
  test('ageFrom: төрсөн өдрөөс өмнө нас нэмэгдэхгүй', () {
    final birth = DateTime(2000, 6, 15);
    expect(ageFrom(birth, DateTime(2021, 6, 14)), 20);
    expect(ageFrom(birth, DateTime(2021, 6, 15)), 21);
  });

  test('money: мянгатын таслал', () {
    expect(money(0), '0₮');
    expect(money(3200), '3,200₮');
    expect(money(1234567), '1,234,567₮');
  });

  test('нууц үг: давстай хэш болон хуучин хэш хоёулаа шалгагдана', () {
    final h = makePasswordHash('secret1');
    expect(isLegacyHash(h), false);
    expect(verifyPassword('secret1', h), true);
    expect(verifyPassword('wrong', h), false);
    expect(makePasswordHash('secret1') == h, false); // давс өөр
    final legacy = hashPassword('admin123');
    expect(isLegacyHash(legacy), true);
    expect(verifyPassword('admin123', legacy), true);
  });

  test('CartItem: нийт дүн', () {
    final p = Product(
        id: 1, name: 'Талх', price: 2500, category: 'Хүнс', emoji: '🍞',
        isAdult: false, stock: 5, description: '');
    expect(CartItem(p, 3).total, 7500);
  });
}
