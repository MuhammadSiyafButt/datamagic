import 'package:cloud_firestore/cloud_firestore.dart';

/// Profile information for a registered user, stored in Firestore under
/// `users/{uid}`.
///
/// Passwords are never stored here - Firebase Authentication manages
/// credentials securely. Only the display name and email are kept in Firestore.
class UserProfile {
  final String id;
  final String name;
  final String email;
  final DateTime createdAt;

  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.createdAt,
  });

  /// Serialise this profile for Firestore.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'createdAt': createdAt,
    };
  }

  /// Deserialise from a Firestore document map.
  factory UserProfile.fromMap(String id, Map<String, dynamic> data) {
    return UserProfile(
      id: id,
      name: data['name'] as String? ?? '',
      email: data['email'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Deserialise from a Firestore DocumentSnapshot.
  factory UserProfile.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    return UserProfile.fromMap(doc.id, doc.data() ?? {});
  }
}
