import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../reports/receipt_service.dart';
import '../data/sale_repository.dart';
import '../domain/entities/cart_item.dart';
import 'cart_controller.dart';

class CheckoutSheet extends ConsumerStatefulWidget {
  const CheckoutSheet({super.key});

  @override
  ConsumerState<CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends ConsumerState<CheckoutSheet> {
  final _discountCtrl = TextEditingController();
  final _receivedCtrl = TextEditingController();
  String? _selectedCustomerId;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final cart = ref.read(cartProvider);
    if (cart.discount > 0) {
      _discountCtrl.text = cart.discount.toString();
    }
    _receivedCtrl.text = cart.total.toString();
  }

  @override
  void dispose() {
    _discountCtrl.dispose();
    _receivedCtrl.dispose();
    super.dispose();
  }

  String _methodLabel(PaymentMethod m) {
    switch (m) {
      case PaymentMethod.cash:
        return 'Espèces';
      case PaymentMethod.orangeMoney:
        return 'Orange Money';
      case PaymentMethod.moovMoney:
        return 'Moov Money';
      case PaymentMethod.credit:
        return 'Crédit';
    }
  }

  Future<void> _submitSale() async {
    final user = ref.read(authStateProvider).valueOrNull;
    final cart = ref.read(cartProvider);
    if (user == null || cart.items.isEmpty) return;

    final total = cart.total;
    final amountReceived = cart.paymentMethod == PaymentMethod.cash
        ? (int.tryParse(_receivedCtrl.text.trim()) ?? 0)
        : (cart.paymentMethod == PaymentMethod.credit ? 0 : total);

    if (cart.paymentMethod == PaymentMethod.cash && amountReceived < total) {
      setState(() => _error = 'Montant reçu insuffisant.');
      return;
    }
    if (cart.paymentMethod == PaymentMethod.credit && _selectedCustomerId == null) {
      setState(() => _error = 'Sélectionnez un client pour une vente à crédit.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final itemsSnapshot = List<CartItem>.from(cart.items);
    final changeGiven = cart.paymentMethod == PaymentMethod.cash
        ? (amountReceived - total).clamp(0, amountReceived)
        : 0;

    try {
      final saleId = await SaleRepository(FirebaseFirestore.instance).completeSale(
        shopId: user.shopId,
        cashierId: user.uid,
        items: itemsSnapshot,
        subtotal: cart.subtotal,
        discount: cart.discount,
        total: total,
        paymentMethod: cart.paymentMethod,
        amountReceived: amountReceived,
        customerId: _selectedCustomerId,
      );

      ref.read(cartProvider.notifier).clear();
      if (!mounted) return;
      final nav = Navigator.of(context);
      nav.pop();

      await showDialog<void>(
        context: nav.context,
        builder: (dCtx) => _ReceiptDialog(
          shopName: 'Kossi Tèedo',
          saleId: saleId,
          items: itemsSnapshot,
          total: total,
          amountReceived: amountReceived,
          changeGiven: changeGiven,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = 'Erreur lors de la validation: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final user = ref.watch(authStateProvider).valueOrNull;

    if (cart.items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Le panier est vide.'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer'),
            ),
          ],
        ),
      );
    }

    final received = int.tryParse(_receivedCtrl.text.trim()) ?? 0;
    final change = (received - cart.total).clamp(0, received);

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Panier & Encaissement',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            ...cart.items.map((item) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(item.product.name,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                      '${formatFcfa(item.product.sellPrice)} × ${item.qty} = ${formatFcfa(item.total)}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () => ref
                            .read(cartProvider.notifier)
                            .updateQty(item.product.id, item.qty - 1),
                      ),
                      Text('${item.qty}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: item.qty < item.product.stockQty
                            ? () => ref
                                .read(cartProvider.notifier)
                                .updateQty(item.product.id, item.qty + 1)
                            : null,
                      ),
                    ],
                  ),
                )),
            const Divider(),
            TextField(
              controller: _discountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Remise (FCFA)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (v) {
                final d = int.tryParse(v.trim()) ?? 0;
                ref.read(cartProvider.notifier).setDiscount(d.clamp(0, cart.subtotal));
              },
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PaymentMethod.values.map((m) {
                return ChoiceChip(
                  label: Text(_methodLabel(m)),
                  selected: cart.paymentMethod == m,
                  onSelected: (_) =>
                      ref.read(cartProvider.notifier).setPaymentMethod(m),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            if (cart.paymentMethod == PaymentMethod.cash) ...[
              TextField(
                controller: _receivedCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Montant reçu (FCFA)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Text('Monnaie à rendre : ${formatFcfa(change)}',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
            if (cart.paymentMethod == PaymentMethod.credit && user != null) ...[
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('shops')
                    .doc(user.shopId)
                    .collection('customers')
                    .orderBy('name')
                    .snapshots(),
                builder: (context, snap) {
                  final docs = snap.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return const Text(
                      'Aucun client enregistré. Ajoutez-en un dans l’onglet Clients.',
                      style: TextStyle(color: Colors.orange),
                    );
                  }
                  return DropdownButtonFormField<String>(
                    value: _selectedCustomerId,
                    decoration: const InputDecoration(
                      labelText: 'Client',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: docs
                        .map((d) => DropdownMenuItem(
                              value: d.id,
                              child: Text(d.data()['name'] as String? ?? ''),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedCustomerId = v),
                  );
                },
              ),
            ],
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('TOTAL À PAYER',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text(formatFcfa(cart.total),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    )),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: _submitting ? null : _submitSale,
              icon: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_circle),
              label: Text(_submitting ? 'VALIDATION...' : 'VALIDER LA VENTE'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReceiptDialog extends StatefulWidget {
  final String shopName;
  final String saleId;
  final List<CartItem> items;
  final int total;
  final int amountReceived;
  final int changeGiven;

  const _ReceiptDialog({
    required this.shopName,
    required this.saleId,
    required this.items,
    required this.total,
    required this.amountReceived,
    required this.changeGiven,
  });

  @override
  State<_ReceiptDialog> createState() => _ReceiptDialogState();
}

class _ReceiptDialogState extends State<_ReceiptDialog> {
  bool _busy = false;

  Future<void> _handleReceipt(Future<void> Function(File file) action) async {
    setState(() => _busy = true);
    try {
      final file = await ReceiptService.generate58mmPdf(
        shopName: widget.shopName,
        saleId: widget.saleId,
        items: widget.items,
        total: widget.total,
        amountReceived: widget.amountReceived,
        changeGiven: widget.changeGiven,
      );
      await action(file);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.check_circle, color: Colors.green),
          SizedBox(width: 8),
          Text('Vente enregistrée'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Total : ${formatFcfa(widget.total)}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          if (widget.changeGiven > 0)
            Text('Monnaie rendue : ${formatFcfa(widget.changeGiven)}'),
          const SizedBox(height: 8),
          Text('Reçu #${widget.saleId}',
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => _handleReceipt((f) => ReceiptService.shareOnWhatsApp(f)),
          child: const Text('Partager'),
        ),
        FilledButton.icon(
          onPressed: _busy ? null : () => _handleReceipt((f) => ReceiptService.printReceipt(f)),
          icon: const Icon(Icons.print),
          label: const Text('Imprimer'),
        ),
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Fermer'),
        ),
      ],
    );
  }
}
