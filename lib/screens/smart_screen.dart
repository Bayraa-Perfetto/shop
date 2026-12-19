import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../models/models.dart';
import '../theme.dart';

class SmartScreen extends StatefulWidget {
  const SmartScreen({super.key});
  @override
  State<SmartScreen> createState() => _SmartScreenState();
}

class _SmartScreenState extends State<SmartScreen> {
  final budget = TextEditingController(text: '100000');
  int people = 3, days = 7;
  Map<int, int> plan = {};
  String message = '';
  @override
  void dispose() {
    budget.dispose();
    super.dispose();
  }

  void generate(AppState s) {
    final limit = double.tryParse(budget.text.trim());
    if (limit == null || !limit.isFinite || limit <= 0) {
      setState(() {
        plan = {};
        message = 'Төсвөө зөв оруулна уу.';
      });
      return;
    }
    final candidates = s.products
        .where((p) =>
            p.id != null &&
            !p.isAdult &&
            p.category == 'Хүнс' &&
            p.price > 0 &&
            p.price.isFinite &&
            p.stock > (s.cart[p.id]?.qty ?? 0))
        .toList();
    candidates.sort((a, b) => a.price.compareTo(b.price));
    final result = <int, int>{};
    var remaining = limit;
    for (var round = 0; round < people * days; round++) {
      var changed = false;
      for (final p in candidates) {
        final count = result[p.id] ?? 0;
        if (p.price <= remaining &&
            count + (s.cart[p.id]?.qty ?? 0) < p.stock) {
          result[p.id!] = count + 1;
          remaining -= p.price;
          changed = true;
        }
      }
      if (!changed) break;
    }
    setState(() {
      plan = result;
      message = result.isEmpty
          ? 'Төсөвт тохирох хүнс олдсонгүй.'
          : 'Төсөвт багтсан санал. Хоол тэжээлийн бүрэн төлөвлөгөө биш.';
    });
  }

  void addPlan(AppState s) {
    final limit = double.tryParse(budget.text.trim());
    double total = 0;
    for (final e in plan.entries) {
      final p = s.productById(e.key);
      if (p == null ||
          p.isAdult ||
          p.stock < e.value + (s.cart[e.key]?.qty ?? 0)) {
        setState(() => message = 'Нөөц өөрчлөгдсөн. Дахин тооцоолно уу.');
        return;
      }
      total += p.price * e.value;
    }
    if (limit == null || !limit.isFinite || total > limit) {
      setState(
          () => message = 'Төсөв эсвэл үнэ өөрчлөгдсөн. Дахин тооцоолно уу.');
      return;
    }
    for (final e in plan.entries) {
      for (var i = 0; i < e.value; i++) {
        s.addToCart(s.productById(e.key)!);
      }
    }
    setState(() {
      plan = {};
      message = 'Санал болгосон хүнс сагсанд нэмэгдлээ.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final total = plan.entries.fold<double>(
        0, (sum, e) => sum + (s.productById(e.key)?.price ?? 0) * e.value);
    return Scaffold(
        appBar: AppBar(title: const Text('Ухаалаг худалдан авалт')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text('Төсөвт тохирсон хүнсний сагс',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          TextField(
              controller: budget,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Төсөв (₮)'),
              onChanged: (_) => setState(() => plan = {})),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
              initialValue: people,
              decoration: const InputDecoration(labelText: 'Хүний тоо'),
              items: List.generate(
                  8,
                  (i) => DropdownMenuItem(
                      value: i + 1, child: Text('${i + 1} хүн'))),
              onChanged: (v) => setState(() {
                    people = v!;
                    plan = {};
                  })),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
              initialValue: days,
              decoration: const InputDecoration(labelText: 'Хугацаа'),
              items: [1, 3, 7, 14]
                  .map((v) =>
                      DropdownMenuItem(value: v, child: Text('$v хоног')))
                  .toList(),
              onChanged: (v) => setState(() {
                    days = v!;
                    plan = {};
                  })),
          const SizedBox(height: 12),
          ElevatedButton(
              onPressed: () => generate(s),
              child: const Text('Сагс санал болгох')),
          Text(message),
          for (final e in plan.entries)
            if (s.productById(e.key) != null)
              ListTile(
                  title: Text(s.productById(e.key)!.name),
                  subtitle: Text('${e.value} ш'),
                  trailing: Text(money(s.productById(e.key)!.price * e.value))),
          if (plan.isNotEmpty) ...[
            Text('Нийт: ${money(total)}',
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ElevatedButton(
                onPressed: () => addPlan(s),
                child: const Text('Бүгдийг сагсанд нэмэх'))
          ],
          const Divider(height: 32),
          const Text('Хоолны санаа',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          recipe(s, 'Өндөгтэй талх', ['Өндөг', 'Талх']),
          recipe(s, 'Сүүтэй өглөөний цай', ['Сүү', 'Талх', 'Алим']),
        ]));
  }

  Widget recipe(AppState s, String title, List<String> ingredients) {
    final found = <Product>[];
    for (final name in ingredients) {
      final matches = s.products.where((p) =>
          !p.isAdult &&
          p.name.startsWith(name) &&
          p.stock > (s.cart[p.id]?.qty ?? 0));
      if (matches.isNotEmpty) found.add(matches.first);
    }
    return Card(
        child: ListTile(
            title: Text(title),
            subtitle: Text(ingredients.join(' • ')),
            trailing: IconButton(
                tooltip: 'Орцыг сагсанд нэмэх',
                icon: const Icon(Icons.add_shopping_cart),
                onPressed: found.length != ingredients.length
                    ? null
                    : () {
                        for (final p in found) {
                          s.addToCart(p);
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Орц сагсанд нэмэгдлээ')));
                      })));
  }
}
