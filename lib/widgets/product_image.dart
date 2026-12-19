import 'package:flutter/material.dart';
import '../models/models.dart';

class ProductImage extends StatelessWidget {
  final Product product;
  final bool large;
  const ProductImage({super.key, required this.product, this.large = false});
  @override
  Widget build(BuildContext context) {
    final fallback = Center(
        child:
            Text(product.emoji, style: TextStyle(fontSize: large ? 100 : 54)));
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: ColoredBox(
          color: const Color(0xFFEAF5EF),
          child: SizedBox.expand(
            child: product.imageUrl.isEmpty
                ? fallback
                : Image.network(
                    product.imageUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => fallback,
                    loadingBuilder: (_, child, progress) => progress == null
                        ? child
                        : const Center(child: CircularProgressIndicator()),
                  ),
          )),
    );
  }
}
