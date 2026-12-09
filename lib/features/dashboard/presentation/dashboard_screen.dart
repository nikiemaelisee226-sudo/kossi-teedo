import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../auth/presentation/auth_controller.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    if (user == null) return const SizedBox.shrink();

    final todayStart = DateTime.now()
        .copyWith(hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0)
        .toIso8601String();
    final shopRef = FirebaseFirestore.instance.collection('shops').doc(user.shopId);

    return Scaffold(
      appBar: AppBar(title: const Text('Tableau de bord')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: shopRef
            .collection('sales')
            .where('createdAt', isGreaterThanOrEqualTo: todayStart)
            .snapshots(),
        builder: (context, salesSnap) {
          if (!salesSnap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final saleDocs = salesSnap.data!.docs;
          final totalSales = saleDocs.fold<int>(
              0, (s, d) => s + ((d.data()['total'] as num?)?.toInt() ?? 0));

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: shopRef
                .collection('expenses')
                .where('createdAt', isGreaterThanOrEqualTo: todayStart)
                .snapshots(),
            builder: (context, expSnap) {
              final expDocs = expSnap.data?.docs ?? [];
              final totalExpenses = expDocs.fold<int>(
                  0, (s, d) => s + ((d.data()['amount'] as num?)?.toInt() ?? 0));
              final netToday = totalSales - totalExpenses;

              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: shopRef.collection('products').snapshots(),
                builder: (context, prodSnap) {
                  final lowStockCount = (prodSnap.data?.docs ?? []).where((d) {
                    final qty = (d.data()['stockQty'] as num?)?.toInt() ?? 0;
                    final min = (d.data()['minStockAlert'] as num?)?.toInt() ?? 5;
                    return qty <= min;
                  }).length;

                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _StatCard(
                        title: "Chiffre d'affaires du jour",
                        value: formatFcfa(totalSales),
                        icon: Icons.trending_up,
                      ),
                      const SizedBox(height: 12),
                      _StatCard(
                        title: 'Nombre de ventes (aujourd’hui)',
                        value: '${saleDocs.length}',
                        icon: Icons.receipt_long,
                      ),
                      const SizedBox(height: 12),
                      _StatCard(
                        title: 'Dépenses du jour',
                        value: formatFcfa(totalExpenses),
                        icon: Icons.money_off,
                        valueColor: Colors.orange,
                      ),
                      const SizedBox(height: 12),
                      _StatCard(
                        title: 'Solde net du jour',
                        value: formatFcfa(netToday),
                        icon: Icons.account_balance_wallet,
                        valueColor: netToday >= 0 ? Colors.green : Colors.red,
                      ),
                      const SizedBox(height: 12),
                      _StatCard(
                        title: 'Produits en stock faible',
                        value: '$lowStockCount',
                        icon: Icons.warning_amber,
                        valueColor: lowStockCount > 0 ? Colors.red : Colors.green,
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color? valueColor;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, size: 36, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        subtitle: Text(
          value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ),
    );
  }
}
