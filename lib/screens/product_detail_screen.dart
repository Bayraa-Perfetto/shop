import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/product_image.dart';

class ProductDetailScreen extends StatelessWidget {
  final Product product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = s.productById(product.id) ?? product;
    final fav = s.favorites.contains(p.id);
    return Scaffold(
      appBar: AppBar(title: Text(p.name), actions: [
        if (p.id != null)
          IconButton(
            tooltip: 'Дуртай бараа',
            onPressed: () => s.toggleFavorite(p.id!),
            icon: Icon(fav ? Icons.favorite : Icons.favorite_border),
          ),
      ]),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            alignment: Alignment.center,
            child: ProductImage(product: p, large: true),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: Text(p.name,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold)),
            ),
            if (p.isAdult) const AdultBadge(),
          ]),
          const SizedBox(height: 4),
          Text(money(p.price),
              style: const TextStyle(
                  fontSize: 24, color: kPrimary, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('Ангилал: ${p.category}'),
          Text('Нөөц: ${p.stock}ш'),
          const SizedBox(height: 12),
          Text('Бүтээгдэхүүний тухай',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(p.description.isEmpty ? 'Тайлбар оруулаагүй' : p.description),
          const SizedBox(height: 12),
          Chip(
              avatar: Icon(p.stock > 0
                  ? Icons.check_circle
                  : Icons.remove_circle_outline),
              label: Text(p.stock > 0 ? 'Бэлэн байгаа' : 'Дууссан')),
          if (p.isAdult) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Анхааруулга: Энэ бараа зөвхөн 21 ба түүнээс дээш насныханд. '
                'Захиалга баталгаажуулахдаа онлайн гэрээнд гарын үсэг зурна.',
                style: TextStyle(color: kAccent),
              ),
            ),
          ],
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: p.stock == 0
                ? null
                : () {
                    final err = s.addToCart(p);
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(
                          content: Text(err ?? '${p.name} сагсанд нэмэгдлээ')));
                  },
            icon: const Icon(Icons.add_shopping_cart),
            label: const Text('Сагсанд нэмэх'),
          ),
        ],
      ),
    );
  }
}
