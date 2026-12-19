import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'product_detail_screen.dart';
import 'smart_screen.dart';
import '../widgets/product_image.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final list = s.filtered;
    return Scaffold(
      appBar: AppBar(title: Text('Сайн уу, ${s.user!.name}'), actions: [
        IconButton(
            tooltip: 'Ухаалаг худалдан авалт',
            icon: const Icon(Icons.auto_awesome),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SmartScreen())))
      ]),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
                gradient:
                    const LinearGradient(colors: [kPrimary, Color(0xFF145C48)]),
                borderRadius: BorderRadius.circular(22)),
            child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Өдөр тутмын хэрэгцээ',
                      style: TextStyle(color: Colors.white70)),
                  Text('Шинэхэн хүнс • Хялбар захиалга',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold)),
                ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              onChanged: s.setQuery,
              decoration: const InputDecoration(
                hintText: 'Бараа хайх...',
                prefixIcon: Icon(Icons.search),
                contentPadding: EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: categories
                  .map((c) => Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 6),
                        child: ChoiceChip(
                          label: Text(c),
                          selected: s.category == c,
                          onSelected: (_) => s.setCategory(c),
                        ),
                      ))
                  .toList(),
            ),
          ),
          if (s.query.isEmpty &&
              s.category == 'Бүгд' &&
              s.recommended.isNotEmpty)
            SizedBox(
                height: 48,
                child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      const Center(child: Text('Санал болгох: ')),
                      ...s.recommended.map((p) => Padding(
                          padding: const EdgeInsets.all(4),
                          child: ActionChip(
                              label: Text(p.name),
                              onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          ProductDetailScreen(product: p))))))
                    ])),
          Expanded(
            child: list.isEmpty
                ? const Center(child: Text('Бараа олдсонгүй'))
                : GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 260,
                      mainAxisExtent: 250,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: list.length,
                    itemBuilder: (_, i) => _ProductCard(p: list[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product p;
  const _ProductCard({required this.p});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => ProductDetailScreen(product: p))),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (p.isAdult) const AdultBadge() else const SizedBox(),
                  IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Дуртай бараа',
                      onPressed: () => s.toggleFavorite(p.id!),
                      icon: Icon(
                          s.favorites.contains(p.id)
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: Colors.red)),
                ],
              ),
              Expanded(
                child: ProductImage(product: p),
              ),
              Text(p.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(p.stock > 0 ? 'Нөөц: ${p.stock}ш' : 'Дууссан',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: p.stock > 0 ? null : Colors.red)),
              const SizedBox(height: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(money(p.price),
                      style: const TextStyle(
                          color: kPrimary, fontWeight: FontWeight.bold)),
                  InkWell(
                    onTap: p.stock == 0
                        ? null
                        : () {
                            final err = s.addToCart(p);
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(SnackBar(
                                content:
                                    Text(err ?? '${p.name} сагсанд нэмэгдлээ'),
                                duration: const Duration(seconds: 1),
                              ));
                          },
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: p.stock == 0 ? Colors.grey : kPrimary,
                      child:
                          const Icon(Icons.add, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
