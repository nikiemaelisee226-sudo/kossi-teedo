import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/entities/product.dart';

class ProductRepository {
  final FirebaseFirestore _db;
  ProductRepository(this._db);

  CollectionReference<Map<String, dynamic>> _col(String shopId) =>
      _db.collection('shops').doc(shopId).collection('products');

  Stream<List<Product>> watchProducts(String shopId) {
    return _col(shopId).orderBy('name').limit(50).snapshots().map(
          (snap) => snap.docs.map((d) => Product.fromMap(d.id, d.data())).toList(),
        );
  }

  Future<void> saveProduct(String shopId, Product product) async {
    if (product.id.isEmpty) {
      await _col(shopId).add(product.toMap());
    } else {
      await _col(shopId).doc(product.id).set(product.toMap(), SetOptions(merge: true));
    }
  }

  Future<void> deleteProduct(String shopId, String productId) =>
      _col(shopId).doc(productId).delete();
}
