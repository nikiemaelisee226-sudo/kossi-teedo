import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../auth/presentation/auth_controller.dart';

class CustomersScreen extends ConsumerWidget {
  const CustomersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    if (user == null) return const SizedBox.shrink();

    final col = FirebaseFirestore.instance
        .collection('shops')
        .doc(user.shopId)
        .collection('customers');

    return Scaffold(
      appBar: AppBar(title: const Text('Clients & Crédits')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addCustomer(context, col),
        child: const Icon(Icons.person_add),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: col.orderBy('name').limit(50).snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snap.data!.docs;
          if (docs.isEmpty) return const Center(child: Text('Aucun client.'));

          return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final d = docs[i].data();
              final debt = (d['totalDebt'] as num?)?.toInt() ?? 0;
              return ListTile(
                title: Text(d['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(d['phone'] ?? ''),
                trailing: Text(
                  formatFcfa(debt),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: debt > 0 ? Colors.red : Colors.green,
                  ),
                ),
                onTap: debt > 0 ? () => _payDebt(context, docs[i].reference, debt) : null,
              );
            },
          );
        },
      ),
    );
  }

  void _addCustomer(BuildContext context, CollectionReference<Map<String, dynamic>> col) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nouveau client'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nom')),
            TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Téléphone')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(
            onPressed: () async {
              await col.add({
                'name': nameCtrl.text.trim(),
                'phone': phoneCtrl.text.trim(),
                'totalDebt': 0,
                'updatedAt': DateTime.now().toIso8601String(),
              });
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
  }

  void _payDebt(BuildContext context, DocumentReference<Map<String, dynamic>> ref, int currentDebt) {
    final amountCtrl = TextEditingController(text: currentDebt.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remboursement crédit'),
        content: TextField(
          controller: amountCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Montant reçu (FCFA)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(
            onPressed: () async {
              final paid = int.tryParse(amountCtrl.text) ?? 0;
              if (paid > 0) {
                await ref.update({
                  'totalDebt': FieldValue.increment(-paid),
                  'updatedAt': DateTime.now().toIso8601String(),
                });
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Valider'),
          ),
        ],
      ),
    );
  }
}
