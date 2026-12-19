import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/product_image.dart';
import 'product_detail_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final items = s.products.where((p) => s.favorites.contains(p.id)).toList();
    return Scaffold(
        appBar: AppBar(title: const Text('Дуртай бараа')),
        body: items.isEmpty
            ? const Center(child: Text('Дуртай бараа байхгүй'))
            : ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, i) {
                  final p = items[i];
                  return Card(
                      child: ListTile(
                          leading: SizedBox(
                              width: 56, child: ProductImage(product: p)),
                          title: Text(p.name),
                          subtitle: Text(money(p.price)),
                          trailing: IconButton(
                              icon:
                                  const Icon(Icons.favorite, color: Colors.red),
                              onPressed: () => s.toggleFavorite(p.id!)),
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      ProductDetailScreen(product: p)))));
                }));
  }
}
