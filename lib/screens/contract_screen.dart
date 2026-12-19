import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/signature_pad.dart';

/// 21+ барааны онлайн гэрээ. Гарын үсгийг PNG байтаар буцаана.
class ContractScreen extends StatefulWidget {
  const ContractScreen({super.key});
  @override
  State<ContractScreen> createState() => _ContractScreenState();
}

class _ContractScreenState extends State<ContractScreen> {
  final _sig = SignatureController();
  bool _agree = false;

  @override
  void dispose() {
    _sig.dispose();
    super.dispose();
  }

  Future<void> _sign() async {
    if (!_agree) {
      _msg('Гэрээний нөхцөлийг зөвшөөрнө үү');
      return;
    }
    if (_sig.isEmpty) {
      _msg('Гарын үсгээ зурна уу');
      return;
    }
    final png = await _sig.toPng();
    if (!mounted) return;
    Navigator.pop(context, png);
  }

  void _msg(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final u = s.user!;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final adultItems = s.cart.values
        .where((e) => e.product.isAdult)
        .map((e) => '• ${e.product.name} × ${e.qty}')
        .join('\n');

    return Scaffold(
      appBar: AppBar(title: const Text('21+ худалдах, худалдан авах гэрээ')),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Гэрээний огноо: $today',
                      style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 8),
                  Text(
                    'Худалдан авагч: ${u.name}\n'
                    'Утас: ${u.phone}\n'
                    'Төрсөн огноо: ${u.birthDate.toIso8601String().substring(0, 10)} (${u.age} нас)',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const Divider(height: 24),
                  const Text('Гэрээний зүйл',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  Text(adultItems),
                  const SizedBox(height: 12),
                  const Text('Нөхцөл',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const Text(
                    '1. Худалдан авагч нь 21 буюу түүнээс дээш настайгаа баталж байна.\n'
                    '2. Хүргэлтийн үед биеэр нь иргэний үнэмлэхээр насыг шалгана. '
                    'Шалгалтад тэнцээгүй бол бараа хүлээлгэн өгөхгүй.\n'
                    '3. Бараа нь зөвхөн худалдан авагчийн хувийн хэрэглээнд бөгөөд '
                    'насанд хүрээгүй хүнд дамжуулахгүй.\n'
                    '4. Худалдан авагч өгсөн мэдээлэл худал байвал хариуцлага хүлээнэ.\n'
                    '5. Энэхүү гарын үсэг нь сургалтын апп дахь зөвшөөрлийн бүртгэл юм.',
                  ),
                ],
              ),
            ),
          ),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(16),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _agree,
                    onChanged: (v) => setState(() => _agree = v ?? false),
                    controlAffinity: ListTileControlAffinity.leading,
                    title:
                        const Text('Гэрээний нөхцөлийг уншиж, зөвшөөрч байна'),
                  ),
                  SignaturePad(controller: _sig, height: 140),
                  Row(children: [
                    TextButton.icon(
                      onPressed: _sig.clear,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Арилгах'),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Болих'),
                    ),
                  ]),
                  ElevatedButton(
                    onPressed: u.isAdult21 ? _sign : null,
                    child: const Text('Гарын үсэг зурж баталгаажуулах'),
                  ),
                  if (!u.isAdult21)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text('Таны нас 21-ээс бага байна!',
                          style: TextStyle(color: kAccent)),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
