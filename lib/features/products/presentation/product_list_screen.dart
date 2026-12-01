import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/product_repository.dart';
import '../domain/entities/product.dart';

class ProductListScreen extends ConsumerWidget {
  const ProductListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    if (user == null) return const SizedBox.shrink();

    final repo = ProductRepository(FirebaseFirestore.instance);

    return Scaffold(
      appBar: AppBar(title: const Text('Produits')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context, repo, user.shopId, null),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
      body: StreamBuilder<List<Product>>(
        stream: repo.watchProducts(user.shopId),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final products = snap.data!;
          if (products.isEmpty) {
            return const Center(child: Text('Aucun produit enregistré.'));
          }

          return ListView.separated(
            itemCount: products.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final p = products[i];
              final lowStock = p.stockQty <= p.minStockAlert;
              return ListTile(
                title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${p.category} • Stock: ${p.stockQty}'),
                trailing: Text(
                  formatFcfa(p.sellPrice),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: lowStock ? Colors.red : null,
                  ),
                ),
                onTap: () => _openForm(context, repo, user.shopId, p),
                onLongPress: () => repo.deleteProduct(user.shopId, p.id),
              );
            },
          );
        },
      ),
    );
  }

  void _openForm(BuildContext context, ProductRepository repo, String shopId, Product? existing) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final catCtrl = TextEditingController(text: existing?.category ?? 'Général');
    final barcodeCtrl = TextEditingController(text: existing?.barcode ?? '');
    final buyCtrl = TextEditingController(text: existing?.buyPrice.toString() ?? '0');
    final sellCtrl = TextEditingController(text: existing?.sellPrice.toString() ?? '0');
    final stockCtrl = TextEditingController(text: existing?.stockQty.toString() ?? '0');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(existing == null ? 'Nouveau produit' : 'Modifier produit',
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 12),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nom')),
              TextField(controller: catCtrl, decoration: const InputDecoration(labelText: 'Catégorie')),
              TextField(controller: barcodeCtrl, decoration: const InputDecoration(labelText: 'Code-barres')),
              TextField(controller: buyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Prix d'achat (FCFA)")),
              TextField(controller: sellCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Prix de vente (FCFA)')),
              TextField(controller: stockCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Quantité en stock')),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                onPressed: () async {
                  final product = Product(
                    id: existing?.id ?? '',
                    name: nameCtrl.text.trim(),
                    category: catCtrl.text.trim(),
                    barcode: barcodeCtrl.text.trim(),
                    buyPrice: int.tryParse(buyCtrl.text) ?? 0,
                    sellPrice: int.tryParse(sellCtrl.text) ?? 0,
                    stockQty: int.tryParse(stockCtrl.text) ?? 0,
                  );
                  await repo.saveProduct(shopId, product);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('ENREGISTRER'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
