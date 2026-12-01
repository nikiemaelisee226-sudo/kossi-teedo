enum UserRole { owner, cashier }

class AppUser {
  final String uid;
  final String shopId;
  final String name;
  final String email;
  final UserRole role;

  const AppUser({
    required this.uid,
    required this.shopId,
    required this.name,
    required this.email,
    required this.role,
  });

  factory AppUser.fromMap(Map<String, dynamic> map) => AppUser(
        uid: map['uid'] as String,
        shopId: map['shopId'] as String,
        name: map['name'] as String? ?? '',
        email: map['email'] as String? ?? '',
        role: map['role'] == 'owner' ? UserRole.owner : UserRole.cashier,
      );
}
