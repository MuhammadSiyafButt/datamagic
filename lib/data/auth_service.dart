import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:datamagic_lite/data/user_profile.dart';

/// Thin wrapper around Firebase Authentication and user profiles in Firestore.
///
/// - Authentication (email/password) is handled by Firebase Authentication.
/// - Additional profile data (name, email) is stored in `users/{uid}` in
///   Firestore. Passwords are never written to Firestore.
class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  /// The currently signed-in user, or null if nobody is signed in.
  User? get currentUser => _auth.currentUser;

  /// Emits the current user whenever the sign-in state changes.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Collection of user profiles.
  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  /// Register a new account with email/password and store the profile.
  ///
  /// Throws a [FirebaseAuthException] if the email is already in use or the
  /// password is too weak.
  Future<UserCredential> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await _users.doc(credential.user!.uid).set({
      'name': name.trim(),
      'email': email.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return credential;
  }

  /// Sign in with email and password.
  ///
  /// Throws a [FirebaseAuthException] on invalid credentials.
  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// Sign out the current user.
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Read the profile of the currently signed-in user.
  Future<UserProfile?> currentProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final doc = await _users.doc(user.uid).get();
    return doc.exists ? UserProfile.fromDoc(doc) : null;
  }
}
