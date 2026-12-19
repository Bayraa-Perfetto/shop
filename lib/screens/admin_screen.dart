import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'orders_screen.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Админ'),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [
              Tab(text: 'Тайлан'),
              Tab(text: 'Бараа'),
              Tab(text: 'Захиалга'),
              Tab(text: 'nemelt'),
            ],
          ),
        ),
        body: const TabBarView(
            children: [_Dashboard(), _ProductsTab(), _OrdersTab()]),
      ),
    );
  }
}

class _ProductsTab extends StatelessWidget {
  const _ProductsTab();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      body: s.onlineAuth && s.products.isEmpty
          ? Center(
              child: ElevatedButton(
                  onPressed: () async {
                    try {
                      await s.seedOnlineCatalog();
                    } catch (e) {
                      if (context.mounted)
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(e.toString())));
                    }
                  },
                  child: const Text('Локал жишээ бараа оруулах')))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: s.products.length,
              itemBuilder: (_, i) {
                final p = s.products[i];
                return Card(
                  child: ListTile(
                    leading:
                        Text(p.emoji, style: const TextStyle(fontSize: 30)),
                    title: Row(children: [
                      Flexible(child: Text(p.name)),
                      if (p.isAdult) ...[
                        const SizedBox(width: 6),
                        const AdultBadge()
                      ],
                    ]),
                    subtitle: Text(
                      '${money(p.price)} · нөөц ${p.stock}${p.stock <= 5 ? ' ⚠' : ''}',
                      style: TextStyle(color: p.stock <= 5 ? Colors.red : null),
                    ),
                    onTap: () => _edit(context, p),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('Устгах уу?'),
                            content: Text(p.name),
                            actions: [
                              TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Үгүй')),
                              TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Тийм')),
                            ],
                          ),
                        );
                        if (ok == true && context.mounted) {
                          context.read<AppState>().deleteProduct(p.id!);
                        }
                      },
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        onPressed: () => _edit(context, null),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _edit(BuildContext context, Product? p) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ProductForm(product: p),
    );
  }
}

class _ProductForm extends StatefulWidget {
  final Product? product;
  const _ProductForm({this.product});
  @override
  State<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<_ProductForm> {
  late final _name = TextEditingController(text: widget.product?.name);
  late final _price =
      TextEditingController(text: widget.product?.price.round().toString());
  late final _stock =
      TextEditingController(text: widget.product?.stock.toString());
  late final _emoji =
      TextEditingController(text: widget.product?.emoji ?? '📦');
  late final _image = TextEditingController(text: widget.product?.imageUrl);
  late final _desc = TextEditingController(text: widget.product?.description);
  late String _cat = widget.product?.category ?? 'Хүнс';
  late bool _adult = widget.product?.isAdult ?? false;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _price, _stock, _emoji, _desc, _image]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final url = Uri.tryParse(_image.text.trim());
    if (_image.text.trim().isNotEmpty &&
        (url == null || url.scheme != 'https' || url.host.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('HTTPS зурагны холбоос оруулна уу')));
      return;
    }
    final price = double.tryParse(_price.text.trim().replaceAll(',', ''));
    final stock = int.tryParse(_stock.text.trim());
    if (_name.text.trim().isEmpty ||
        price == null ||
        !price.isFinite ||
        price <= 0 ||
        stock == null ||
        stock < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Мэдээллээ зөв бөглөнө үү')));
      return;
    }
    setState(() => _saving = true);
    try {
      await context.read<AppState>().saveProduct(Product(
            id: widget.product?.id,
            name: _name.text.trim(),
            price: price,
            category: _cat,
            emoji: _emoji.text.trim().isEmpty ? '📦' : _emoji.text.trim(),
            isAdult: _adult,
            stock: stock,
            description: _desc.text.trim(),
            imageUrl: _image.text.trim(),
          ));
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Хадгалахад алдаа гарлаа')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.product == null ? 'Бараа нэмэх' : 'Бараа засах',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Нэр')),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                  child: TextField(
                      controller: _price,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Үнэ'))),
              const SizedBox(width: 8),
              Expanded(
                  child: TextField(
                      controller: _stock,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Нөөц'))),
              const SizedBox(width: 8),
              SizedBox(
                  width: 70,
                  child: TextField(
                      controller: _emoji,
                      decoration: const InputDecoration(labelText: 'Эмоджи'))),
            ]),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _cat,
              decoration: const InputDecoration(labelText: 'Ангилал'),
              items: categories
                  .where((c) => c != 'Бүгд')
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _cat = v!),
            ),
            const SizedBox(height: 8),
            TextField(
                controller: _desc,
                decoration: const InputDecoration(labelText: 'Тайлбар')),
            const SizedBox(height: 8),
            TextField(
                controller: _image,
                keyboardType: TextInputType.url,
                decoration:
                    const InputDecoration(labelText: 'Зургийн HTTPS холбоос')),
            SwitchListTile(
              title: const Text('21+ бараа (гэрээ шаардлагатай)'),
              value: _adult,
              onChanged: (v) => setState(() => _adult = v),
            ),
            ElevatedButton(
                onPressed: _saving ? null : _save,
                child: const Text('Хадгалах')),
          ],
        ),
      ),
    );
  }
}

class _OrdersTab extends StatelessWidget {
  const _OrdersTab();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (s.allOrders.isEmpty) {
      return const Center(child: Text('Захиалга байхгүй байна'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: s.allOrders.length,
      itemBuilder: (_, i) {
        final o = s.allOrders[i];
        return OrderTile(
          order: o,
          trailingActions: InputDecorator(
            decoration: const InputDecoration(labelText: 'Төлөв'),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: o.status,
                isDense: true,
                isExpanded: true,
                items: orderStatuses
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (v) async {
                  if (v == null || v == o.status) return;
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    await s.setOrderStatus(o.id, v);
                  } catch (e) {
                    messenger.showSnackBar(SnackBar(
                        content: Text(e is StateError
                            ? e.message.toString()
                            : 'Төлөв солиход алдаа гарлаа')));
                  }
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard();
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final delivered = s.allOrders.where((o) => o.status == 'Хүргэгдсэн');
    final revenue = delivered.fold<double>(0, (sum, o) => sum + o.total);
    final days =
        List.generate(7, (i) => DateTime.now().subtract(Duration(days: 6 - i)));
    final totals = days
        .map((d) => delivered
            .where((o) =>
                o.createdAt.year == d.year &&
                o.createdAt.month == d.month &&
                o.createdAt.day == d.day)
            .fold<double>(0, (sum, o) => sum + o.total))
        .toList();
    final max = totals.fold<double>(1, (a, b) => a > b ? a : b);
    final low = s.products.where((p) => p.stock <= 5).toList();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Card(
          child: ListTile(
              title: const Text('Хүргэгдсэн захиалгын дүн'),
              subtitle: Text(money(revenue)),
              leading: const Icon(Icons.payments))),
      Card(
          child: ListTile(
              title: const Text('Нийт захиалга'),
              subtitle: Text('${s.allOrders.length}'))),
      Card(
          child: ListTile(
              title: const Text('Шинэ (шийдээгүй) захиалга'),
              subtitle: Text(
                  '${s.allOrders.where((o) => o.status == 'Шинэ').length}'),
              leading: const Icon(Icons.new_releases_outlined))),
      Card(
          child: ListTile(
              title: const Text('Нөөц багатай бараа (5 буюу түүнээс бага)'),
              subtitle: Text(low.isEmpty
                  ? 'Байхгүй'
                  : low.map((p) => '${p.name} (${p.stock})').join(', ')),
              leading: Icon(Icons.warning_amber,
                  color: low.isEmpty ? null : Colors.red))),
      const Padding(
          padding: EdgeInsets.all(12),
          child: Text('Сүүлийн 7 өдрийн борлуулалт')),
      for (var i = 0; i < 7; i++)
        Padding(
            padding: const EdgeInsets.all(8),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${days[i].month}/${days[i].day} • ${money(totals[i])}'),
              LinearProgressIndicator(value: totals[i] / max)
            ])),
    ]);
  }
}
