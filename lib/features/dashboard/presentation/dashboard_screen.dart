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

    final todayStart = DateTime.now().copyWith(hour: 0, minute: 0, second: 0).toIso8601String();

    return Scaffold(
      appBar: AppBar(title: const Text('Tableau de bord')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('shops')
            .doc(user.shopId)
            .collection('sales')
            .where('createdAt', isGreaterThanOrEqualTo: todayStart)
            .snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snap.data!.docs;
          final totalToday =
              docs.fold<int>(0, (s, d) => s + ((d.data()['total'] as num?)?.toInt() ?? 0));

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _StatCard(
                  title: "Chiffre d'affaires du jour",
                  value: formatFcfa(totalToday),
                  icon: Icons.trending_up),
              const SizedBox(height: 12),
              _StatCard(
                  title: 'Nombre de ventes (aujourd’hui)',
                  value: '${docs.length}',
                  icon: Icons.receipt_long),
            ],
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

  const _StatCard({required this.title, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, size: 36, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        subtitle: Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
