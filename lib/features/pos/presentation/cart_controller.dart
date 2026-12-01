import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../products/domain/entities/product.dart';
import '../domain/entities/cart_item.dart';

enum PaymentMethod { cash, orangeMoney, moovMoney, credit }

class CartState {
  final List<CartItem> items;
  final int discount;
  final PaymentMethod paymentMethod;

  const CartState({
    this.items = const [],
    this.discount = 0,
    this.paymentMethod = PaymentMethod.cash,
  });

  int get subtotal => items.fold(0, (sum, item) => sum + item.total);
  int get total => (subtotal - discount).clamp(0, subtotal);

  CartState copyWith({
    List<CartItem>? items,
    int? discount,
    PaymentMethod? paymentMethod,
  }) =>
      CartState(
        items: items ?? this.items,
        discount: discount ?? this.discount,
        paymentMethod: paymentMethod ?? this.paymentMethod,
      );
}

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier() : super(const CartState());

  void addProduct(Product product) {
    final idx = state.items.indexWhere((i) => i.product.id == product.id);
    if (idx >= 0) {
      final updated = [...state.items];
      updated[idx] = updated[idx].copyWith(qty: updated[idx].qty + 1);
      state = state.copyWith(items: updated);
    } else {
      state = state.copyWith(items: [...state.items, CartItem(product: product, qty: 1)]);
    }
  }

  void updateQty(String productId, int qty) {
    if (qty <= 0) {
      state = state.copyWith(
        items: state.items.where((i) => i.product.id != productId).toList(),
      );
    } else {
      state = state.copyWith(
        items: state.items
            .map((i) => i.product.id == productId ? i.copyWith(qty: qty) : i)
            .toList(),
      );
    }
  }

  void setDiscount(int discount) => state = state.copyWith(discount: discount);
  void setPaymentMethod(PaymentMethod method) =>
      state = state.copyWith(paymentMethod: method);
  void clear() => state = const CartState();
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>(
  (ref) => CartNotifier(),
);
