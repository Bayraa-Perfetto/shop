import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  bool _hide = true;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    bool ok = false;
    try {
      ok = await context.read<AppState>().login(_phone.text, _pass.text);
    } catch (_) {
      if (mounted) setState(() => _error = 'Өгөгдлийн сангийн алдаа гарлаа');
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!ok && _error == null) _error = 'Нэвтрэх мэдээлэл буруу байна';
    });
  }

  @override
  Widget build(BuildContext context) {
    final online = context.watch<AppState>().onlineAuth;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🛒', style: TextStyle(fontSize: 72)),
                const SizedBox(height: 8),
                const Text('Хүнсний дэлгүүр',
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: kPrimary)),
                const Text('Онлайн худалдаа · 21+ гэрээт баталгаажуулалт',
                    style: TextStyle(color: Colors.grey)),
                const SizedBox(height: 32),
                TextField(
                  controller: _phone,
                  keyboardType:
                      online ? TextInputType.emailAddress : TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  inputFormatters: online
                      ? []
                      : [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(8),
                        ],
                  decoration: InputDecoration(
                      labelText: online ? 'Email' : 'Утасны дугаар',
                      prefixIcon: Icon(online ? Icons.email : Icons.phone)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _pass,
                  obscureText: _hide,
                  onSubmitted: (_) => _login(),
                  decoration: InputDecoration(
                    labelText: 'Нууц үг',
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      tooltip: _hide ? 'Харуулах' : 'Нуух',
                      icon:
                          Icon(_hide ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => _hide = !_hide),
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _busy ? null : _login,
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Нэвтрэх'),
                ),
                TextButton(
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const RegisterScreen())),
                  child: const Text('Бүртгүүлэх'),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _email = TextEditingController();
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  DateTime? _birth;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _name.dispose();
    _phone.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _birth ?? DateTime(2000, 1, 1),
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
      helpText: 'Төрсөн огноо',
    );
    if (d != null) setState(() => _birth = d);
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    if (_birth == null) {
      setState(() => _error = 'Төрсөн огноогоо сонгоно уу');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    String? err;
    try {
      err = await context.read<AppState>().register(
          _name.text, _phone.text, _pass.text, _birth!,
          email: _email.text);
    } catch (_) {
      err = 'Бүртгэхэд алдаа гарлаа. Дахин оролдоно уу';
    }
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Амжилттай бүртгэгдлээ')));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final online = context.watch<AppState>().onlineAuth;
    return Scaffold(
      appBar: AppBar(title: const Text('Бүртгүүлэх')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Нэр'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Нэр оруулна уу' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(8),
              ],
              decoration: const InputDecoration(labelText: 'Утасны дугаар'),
              validator: (v) => RegExp(r'^[0-9]{8}$').hasMatch(v?.trim() ?? '')
                  ? null
                  : '8 оронтой дугаар оруулна уу',
            ),
            const SizedBox(height: 12),
            if (online) ...[
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (v) =>
                    (v == null || !v.contains('@')) ? 'Email оруулна уу' : null,
              ),
              const SizedBox(height: 12),
            ],
            TextFormField(
              controller: _pass,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Нууц үг'),
              validator: (v) => (v == null || v.length < 6)
                  ? 'Хамгийн багадаа 6 тэмдэгт'
                  : null,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.cake),
              label: Text(_birth == null
                  ? 'Төрсөн огноо сонгох'
                  : _birth!.toIso8601String().substring(0, 10)),
            ),
            if (_birth != null && ageFrom(_birth!) < 21)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                    '21 нас хүрээгүй тул 21+ бараа (согтууруулах ундаа, тамхи) захиалах боломжгүй.',
                    style: TextStyle(color: kAccent, fontSize: 12)),
              ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Бүртгүүлэх'),
            ),
          ],
        ),
      ),
    );
  }
}
