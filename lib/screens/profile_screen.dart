import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final u = s.user!;
    return Scaffold(
      appBar: AppBar(title: const Text('Профайл')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const CircleAvatar(
            radius: 44,
            backgroundColor: kPrimary,
            child: Icon(Icons.person, size: 48, color: Colors.white),
          ),
          const SizedBox(height: 12),
          Center(
              child: Text(u.name,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold))),
          Center(child: Text(u.isAdmin ? 'Админ' : 'Хэрэглэгч')),
          const SizedBox(height: 20),
          Card(
            child: Column(children: [
              ListTile(
                  leading: const Icon(Icons.phone),
                  title: const Text('Утас'),
                  subtitle: Text(u.phone)),
              ListTile(
                  leading: const Icon(Icons.cake),
                  title: const Text('Төрсөн огноо'),
                  subtitle: Text(
                      '${u.birthDate.toIso8601String().substring(0, 10)} (${u.age} нас)')),
              ListTile(
                leading: Icon(u.isAdult21 ? Icons.check_circle : Icons.block,
                    color: u.isAdult21 ? kPrimary : Colors.red),
                title: const Text('21+ бараа авах эрх'),
                subtitle: Text(u.isAdult21 ? 'Авах боломжтой' : 'Боломжгүй'),
              ),
            ]),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: s.logout,
            icon: const Icon(Icons.logout),
            label: const Text('Гарах'),
          ),
        ],
      ),
    );
  }
}
