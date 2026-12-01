import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/entities/cart_item.dart';
import '../presentation/cart_controller.dart';

class SaleRepository {
  final FirebaseFirestore _db;
  SaleRepository(this._db);

  Future<String> completeSale({
    required String shopId,
    required String cashierId,
    required List<CartItem> items,
    required int subtotal,
    required int discount,
    required int total,
    required PaymentMethod paymentMethod,
    required int amountReceived,
    String? customerId,
  }) async {
    final batch = _db.batch();
    final shopRef = _db.collection('shops').doc(shopId);
    final saleRef = shopRef.collection('sales').doc();
    final now = DateTime.now().toIso8601String();

    final changeGiven = paymentMethod == PaymentMethod.cash
        ? (amountReceived - total).clamp(0, amountReceived)
        : 0;

    batch.set(saleRef, {
      'id': saleRef.id,
      'cashierId': cashierId,
      'customerId': customerId,
      'items': items
          .map((i) => {
                'productId': i.product.id,
                'name': i.product.name,
                'qty': i.qty,
                'unitPrice': i.product.sellPrice,
                'total': i.total,
              })
          .toList(),
      'subtotal': subtotal,
      'discount': discount,
      'total': total,
      'paymentMethod': paymentMethod.name,
      'amountReceived': amountReceived,
      'changeGiven': changeGiven,
      'createdAt': now,
    });

    for (final item in items) {
      final prodRef = shopRef.collection('products').doc(item.product.id);
      batch.update(prodRef, {
        'stockQty': FieldValue.increment(-item.qty),
        'updatedAt': now,
      });

      final movRef = shopRef.collection('stock_movements').doc();
      batch.set(movRef, {
        'id': movRef.id,
        'productId': item.product.id,
        'type': 'sale',
        'qtyDelta': -item.qty,
        'userId': cashierId,
        'note': 'Vente ${saleRef.id}',
        'createdAt': now,
      });
    }

    if (paymentMethod == PaymentMethod.credit && customerId != null) {
      final custRef = shopRef.collection('customers').doc(customerId);
      batch.update(custRef, {
        'totalDebt': FieldValue.increment(total),
        'updatedAt': now,
      });
    }

    await batch.commit();
    return saleRef.id;
  }
}
