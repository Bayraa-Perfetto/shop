import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<AppState>().myOrders;
    return Scaffold(
      appBar: AppBar(title: const Text('Миний захиалга')),
      body: orders.isEmpty
          ? const Center(child: Text('Захиалга байхгүй байна'))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: orders.length,
              itemBuilder: (_, i) {
                final o = orders[i];
                return OrderTile(
                  order: o,
                  trailingActions: o.status == 'Шинэ'
                      ? OutlinedButton.icon(
                          onPressed: () => _cancel(context, o),
                          icon: const Icon(Icons.cancel_outlined,
                              color: Colors.red),
                          label: const Text('Захиалга цуцлах',
                              style: TextStyle(color: Colors.red)),
                        )
                      : null,
                );
              },
            ),
    );
  }
}

Future<void> _cancel(BuildContext context, OrderModel o) async {
  final s = context.read<AppState>();
  final messenger = ScaffoldMessenger.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Захиалга #${o.id} цуцлах уу?'),
      content: const Text('Цуцалсан захиалгыг буцаах боломжгүй.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Үгүй')),
        TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Тийм, цуцлах')),
      ],
    ),
  );
  if (ok != true) return;
  try {
    await s.cancelMyOrder(o.id);
    messenger
        .showSnackBar(const SnackBar(content: Text('Захиалга цуцлагдлаа')));
  } catch (e) {
    messenger.showSnackBar(SnackBar(
        content: Text(
            e is StateError ? e.message.toString() : 'Цуцлахад алдаа гарлаа')));
  }
}

class OrderTile extends StatelessWidget {
  final OrderModel order;
  final Widget? trailingActions;
  const OrderTile({super.key, required this.order, this.trailingActions});

  @override
  Widget build(BuildContext context) {
    final o = order;
    return Card(
      child: ExpansionTile(
        shape: const Border(),
        title: Text('Захиалга #${o.id} · ${money(o.total)}'),
        subtitle: Text(
            '${o.createdAt.toIso8601String().substring(0, 16).replaceFirst('T', ' ')} · ${o.status}'),
        leading: Icon(o.hasContract ? Icons.verified : Icons.shopping_bag,
            color: o.hasContract ? kAccent : kPrimary),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Хэрэглэгч: ${o.userName}'),
          Text('Хаяг: ${o.address}'),
          if (o.status != 'Цуцлагдсан') ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(
                value: ((orderStatuses.indexOf(o.status) + 1).clamp(0, 4)) / 4),
            ...orderStatuses.take(4).map((status) => Row(children: [
                  Icon(
                      orderStatuses.indexOf(status) <=
                              orderStatuses.indexOf(o.status)
                          ? Icons.check_circle
                          : Icons.circle_outlined,
                      size: 18),
                  const SizedBox(width: 8),
                  Text(status)
                ])),
          ],
          const SizedBox(height: 8),
          ...o.items.map((it) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(children: [
                  Expanded(child: Text('${it.name} × ${it.qty}')),
                  if (it.isAdult) const AdultBadge(),
                  const SizedBox(width: 8),
                  Text(money(it.price * it.qty)),
                ]),
              )),
          if (o.hasContract) ...[
            const SizedBox(height: 12),
            const Text('21+ гэрээний гарын үсэг:',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8)),
              child: Image.memory(o.signature!, height: 90),
            ),
          ],
          if (trailingActions != null) ...[
            const SizedBox(height: 12),
            trailingActions!,
          ],
        ],
      ),
    );
  }
}
