import 'dart:typed_data';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';
import 'contract_screen.dart';
import 'map_picker_screen.dart';
import 'package:latlong2/latlong.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _form = GlobalKey<FormState>();
  final _address = TextEditingController();
  final _district = TextEditingController();
  final _khoroo = TextEditingController();
  final _phone = TextEditingController();
  final _note = TextEditingController();
  LatLng? _location;
  Future<void> _pickLocation() async {
    final point = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(initial: _location),
      ),
    );

    if (!mounted || point == null) return;

    setState(() {
      _location = point;
      _busy = true;
    });

    try {
      final places = await geo.Geocoding().placemarkFromCoordinates(
        point.latitude,
        point.longitude,
      );
      if (!mounted) return;

      if (places.isEmpty) {
        throw StateError('Хаяг олдсонгүй');
      }

      final place = places.first;
      debugPrint('Name: ${place.name}');
      debugPrint('Street: ${place.street}');
      debugPrint('Locality: ${place.locality}');
      debugPrint('SubLocality: ${place.subLocality}');
      debugPrint('AdministrativeArea: ${place.administrativeArea}');
      debugPrint('SubAdministrativeArea: ${place.subAdministrativeArea}');
      debugPrint('Thoroughfare: ${place.thoroughfare}');
      debugPrint('SubThoroughfare: ${place.subThoroughfare}');

      setState(() {
        _district.text = place.subAdministrativeArea ?? '';
        _khoroo.text = place.subLocality ?? '';

        _address.text = [
          place.thoroughfare,
          place.subThoroughfare,
          place.street,
        ]
            .whereType<String>()
            .map((v) => v.trim())
            .where((v) => v.isNotEmpty)
            .toSet()
            .join(', ');
      });

      final incomplete = [
        _district.text,
        _khoroo.text,
        _address.text,
      ].any((v) => v.trim().isEmpty);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            incomplete
                ? 'Олдсон хаягийг бөглөлөө. Дутуу мэдээллийг гараар оруулна уу.'
                : 'Хүргэлтийн хаяг автоматаар бөглөгдлөө',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      debugPrint('Geocoding error: $e');

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Хаяг тодорхойлох боломжгүй. Хаягаа гараар бөглөнө үү.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  String _city = 'Улаанбаатар';
  String? _required(String? v) =>
      v == null || v.trim().isEmpty ? 'Заавал бөглөнө үү' : null;
  String get _fullAddress =>
      '$_city, ${_district.text.trim()}, ${_khoroo.text.trim()}, ${_address.text.trim()} | Утас: ${_phone.text.trim()}${_note.text.trim().isEmpty ? '' : ' | Нэмэлт: ${_note.text.trim()}'}';

  String? _saved;
  bool _demo = false;
  bool _busy = false;
  @override
  void dispose() {
    for (final c in [_address, _district, _khoroo, _phone, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _checkout() async {
    if (_busy) return;
    final s = context.read<AppState>();
    if (_saved == null && !(_form.currentState?.validate() ?? false)) return;
    final address = _saved ??
        '$_fullAddress${_location == null ? '' : ' | GPS: ${_location!.latitude.toStringAsFixed(6)}, ${_location!.longitude.toStringAsFixed(6)}'}';
    if (_demo) {
      final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
                  title: const Text('QPay DEMO'),
                  content: Text(
                      'Туршилтын төлбөр: ${money(s.cartTotal)}. Бодит мөнгө шилжихгүй.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Буцах')),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Туршилтаар батлах'))
                  ]));
      if (ok != true || !mounted) return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      Uint8List? signature;
      if (s.cartHasAdult) {
        // 21+ бараатай бол гэрээ заавал байна
        signature = await Navigator.push<Uint8List>(
          context,
          MaterialPageRoute(builder: (_) => const ContractScreen()),
        );
        if (signature == null) return; // гэрээнээс татгалзсан
      }
      if (!mounted) return;
      await s.placeOrder(address, signature);
      if (!mounted) return;
      setState(() {
        _saved = null;
        _location = null;
      });
      for (final c in [_address, _district, _khoroo, _phone, _note]) {
        c.clear();
      }
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Захиалга амжилттай бүртгэгдлээ')));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e is StateError
                ? e.message.toString()
                : 'Захиалга хийхэд алдаа гарлаа')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final items = s.cart.values.toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Сагс')),
      body: items.isEmpty
          ? const Center(child: Text('Сагс хоосон байна'))
          : AbsorbPointer(
              absorbing: _busy,
              child: Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: items.length,
                      itemBuilder: (_, i) {
                        final it = items[i];
                        return Card(
                          child: ListTile(
                            leading: Text(it.product.emoji,
                                style: const TextStyle(fontSize: 32)),
                            title: Row(children: [
                              Flexible(child: Text(it.product.name)),
                              if (it.product.isAdult) ...[
                                const SizedBox(width: 6),
                                const AdultBadge(),
                              ],
                            ]),
                            subtitle: Text(it.qty >= it.product.stock
                                ? '${money(it.total)} · нөөцийн дээд хэмжээ'
                                : money(it.total)),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline),
                                  onPressed: _busy
                                      ? null
                                      : () => s.changeQty(it.product.id!, -1),
                                ),
                                Text('${it.qty}'),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline),
                                  onPressed: _busy || it.qty >= it.product.stock
                                      ? null
                                      : () => s.changeQty(it.product.id!, 1),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Flexible(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        color: Colors.white,
                        child: SafeArea(
                          top: false,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                  child: SingleChildScrollView(
                                      child: Form(
                                          key: _form,
                                          child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                const Text(
                                                    'Хүргэлтийн мэдээлэл',
                                                    style: TextStyle(
                                                        fontSize: 18,
                                                        fontWeight:
                                                            FontWeight.bold)),
                                                const SizedBox(height: 10),
                                                if (s.addresses.isNotEmpty)
                                                  DropdownButtonFormField<
                                                          String>(
                                                      initialValue: _saved,
                                                      isExpanded: true,
                                                      decoration:
                                                          const InputDecoration(
                                                              labelText:
                                                                  'Хадгалсан хаяг'),
                                                      items: [
                                                        const DropdownMenuItem<
                                                                String>(
                                                            value: null,
                                                            child: Text(
                                                                'Шинэ хаяг')),
                                                        ...s.addresses.map((a) =>
                                                            DropdownMenuItem(
                                                                value: a,
                                                                child: Text(a,
                                                                    overflow:
                                                                        TextOverflow
                                                                            .ellipsis)))
                                                      ],
                                                      onChanged: (v) =>
                                                          setState(() =>
                                                              _saved = v)),
                                                if (_saved == null) ...[
                                                  DropdownButtonFormField<
                                                          String>(
                                                      initialValue: _city,
                                                      decoration:
                                                          const InputDecoration(
                                                              labelText:
                                                                  'Хот / аймаг'),
                                                      items: [
                                                        'Улаанбаатар',
                                                        'Дархан-Уул',
                                                        'Орхон',
                                                        'Бусад аймаг'
                                                      ]
                                                          .map((v) =>
                                                              DropdownMenuItem(
                                                                  value: v,
                                                                  child:
                                                                      Text(v)))
                                                          .toList(),
                                                      onChanged: (v) =>
                                                          setState(() =>
                                                              _city = v!)),
                                                  const SizedBox(height: 8),
                                                  TextFormField(
                                                      controller: _district,
                                                      validator: _required,
                                                      decoration:
                                                          const InputDecoration(
                                                              labelText:
                                                                  'Дүүрэг / сум (бусад бол аймаг, сум)')),
                                                  const SizedBox(height: 8),
                                                  TextFormField(
                                                      controller: _khoroo,
                                                      validator: _required,
                                                      decoration:
                                                          const InputDecoration(
                                                              labelText:
                                                                  'Хороо / баг')),
                                                  const SizedBox(height: 8),
                                                  TextFormField(
                                                      controller: _address,
                                                      validator: _required,
                                                      maxLines: 2,
                                                      decoration: const InputDecoration(
                                                          labelText:
                                                              'Гудамж, байр, тоот',
                                                          prefixIcon: Icon(Icons
                                                              .location_on_outlined))),
                                                  const SizedBox(height: 8),
                                                  OutlinedButton.icon(
                                                      onPressed: _pickLocation,
                                                      icon: const Icon(
                                                          Icons.map_outlined),
                                                      label: Text(_location ==
                                                              null
                                                          ? 'Газрын зураг дээр хаяг сонгох'
                                                          : 'Байршил өөрчлөх')),
                                                  if (_location != null)
                                                    ListTile(
                                                        dense: true,
                                                        title: Text(
                                                            '${_location!.latitude.toStringAsFixed(6)}, ${_location!.longitude.toStringAsFixed(6)}'),
                                                        trailing: IconButton(
                                                            onPressed: () =>
                                                                setState(() =>
                                                                    _location =
                                                                        null),
                                                            icon: const Icon(
                                                                Icons.close))),
                                                  TextFormField(
                                                      controller: _phone,
                                                      keyboardType:
                                                          TextInputType.phone,
                                                      validator: (v) => RegExp(
                                                                  r'^[0-9]{8}$')
                                                              .hasMatch(
                                                                  v?.trim() ??
                                                                      '')
                                                          ? null
                                                          : '8 оронтой утас оруулна уу',
                                                      decoration:
                                                          const InputDecoration(
                                                              labelText:
                                                                  'Хүлээн авагчийн утас')),
                                                  const SizedBox(height: 8),
                                                  TextFormField(
                                                      controller: _note,
                                                      decoration:
                                                          const InputDecoration(
                                                              labelText:
                                                                  'Орц, давхар, нэмэлт тайлбар (заавал биш)')),
                                                ],
                                                SwitchListTile(
                                                    title: const Text(
                                                        'QPay Demo (бодит төлбөр биш)'),
                                                    value: _demo,
                                                    onChanged: (v) => setState(
                                                        () => _demo = v)),
                                              ])))),
                              if (s.cartHasAdult)
                                const Padding(
                                  padding: EdgeInsets.only(top: 8),
                                  child: Text(
                                    '21+ бараатай тул онлайн гэрээнд гарын үсэг зурна.',
                                    style:
                                        TextStyle(color: kAccent, fontSize: 12),
                                  ),
                                ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Нийт:',
                                      style: TextStyle(fontSize: 16)),
                                  Text(money(s.cartTotal),
                                      style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: kPrimary)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ElevatedButton(
                                onPressed: _busy ? null : _checkout,
                                child: Text(s.cartHasAdult
                                    ? 'Гэрээ байгуулж захиалах'
                                    : 'Захиалах'),
                              ),
                            ],
                          ),
                        ),
                      )),
                ],
              )),
    );
  }
}
