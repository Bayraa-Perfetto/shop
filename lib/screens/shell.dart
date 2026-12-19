import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import 'admin_screen.dart';
import 'favorites_screen.dart';
import 'cart_screen.dart';
import 'home_screen.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final isAdmin = s.user!.isAdmin;

    final pages = <Widget>[
      const HomeScreen(),
      const FavoritesScreen(),
      const CartScreen(),
      const OrdersScreen(),
      if (isAdmin) const AdminScreen(),
      const ProfileScreen(),
    ];
    final items = <BottomNavigationBarItem>[
      const BottomNavigationBarItem(
          icon: Icon(Icons.favorite_border), label: 'Дуртай'),
      const BottomNavigationBarItem(
          icon: Icon(Icons.storefront), label: 'Дэлгүүр'),
      BottomNavigationBarItem(
        icon: Badge(
          isLabelVisible: s.cartCount > 0,
          label: Text('${s.cartCount}'),
          child: const Icon(Icons.shopping_cart),
        ),
        label: 'Сагс',
      ),
      const BottomNavigationBarItem(
          icon: Icon(Icons.receipt_long), label: 'Захиалга'),
      if (isAdmin)
        const BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long), label: 'nemelt'),
      if (isAdmin)
        const BottomNavigationBarItem(
            icon: Icon(Icons.admin_panel_settings), label: 'Админ'),
      const BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Профайл'),
    ];
    if (_i >= pages.length) _i = 0;

    return Scaffold(
      body: Column(children: [
        if (s.onlineError != null)
          SafeArea(
              child: Text(s.onlineError!,
                  style: const TextStyle(color: Colors.red))),
        Expanded(child: IndexedStack(index: _i, children: pages))
      ]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _i,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        onTap: (v) => setState(() => _i = v),
        items: items,
      ),
    );
  }
}
