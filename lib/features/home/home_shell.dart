import 'package:flutter/material.dart';
import '../customers/presentation/customers_screen.dart';
import '../dashboard/presentation/dashboard_screen.dart';
import '../expenses/presentation/expenses_screen.dart';
import '../pos/presentation/pos_screen.dart';
import '../products/presentation/product_list_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  final _pages = const [
    PosScreen(),
    ProductListScreen(),
    CustomersScreen(),
    ExpensesScreen(),
    DashboardScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.point_of_sale), label: 'Caisse'),
          NavigationDestination(icon: Icon(Icons.inventory_2), label: 'Produits'),
          NavigationDestination(icon: Icon(Icons.people), label: 'Clients'),
          NavigationDestination(icon: Icon(Icons.money_off), label: 'Dépenses'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Bilan'),
        ],
      ),
    );
  }
}
