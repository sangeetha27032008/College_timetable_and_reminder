import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // =====================================
  // REGISTER NEW STUDENT
  // =====================================

  Future<String?> registerStudent({
    required String name,
    required String registerNumber,
    required String email,
    required String password,
  }) async {
    try {
      // Create Firebase account
      final UserCredential credential =
      await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final User? user = credential.user;

      if (user == null) {
        return 'Registration failed. Please try again.';
      }

      // Save student details in Firestore
      await _firestore.collection('users').doc(user.uid).set({
        'name': name.trim(),
        'registerNumber': registerNumber.trim(),
        'email': email.trim(),
        'role': 'student',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Do not sign out.
      // Newly registered student can directly open StudentDashboard.

      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        return 'Account already exists. Please login.';
      }

      if (e.code == 'invalid-email') {
        return 'Please enter a valid email address.';
      }

      if (e.code == 'weak-password') {
        return 'Password must contain at least 6 characters.';
      }

      return e.message ?? 'Registration failed. Please try again.';
    } catch (e) {
      return 'Registration failed. Please try again.';
    }
  }

  // =====================================
  // LOGIN USER
  // =====================================

  Future<String?> loginUser({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential credential =
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      if (credential.user == null) {
        return 'Login failed. Please try again.';
      }

      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        return 'Account not found. Please register.';
      }

      if (e.code == 'wrong-password' ||
          e.code == 'invalid-credential') {
        return 'Invalid email or password.';
      }

      if (e.code == 'invalid-email') {
        return 'Please enter a valid email address.';
      }

      if (e.code == 'too-many-requests') {
        return 'Too many attempts. Please try again later.';
      }

      return e.message ?? 'Login failed. Please try again.';
    } catch (e) {
      return 'Login failed. Please try again.';
    }
  }

  // =====================================
  // GET CURRENT USER ROLE
  // =====================================

  Future<String> getUserRole() async {
    final User? user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    final DocumentSnapshot document =
    await _firestore.collection('users').doc(user.uid).get();

    if (!document.exists) {
      throw Exception('User profile not found.');
    }

    final data = document.data() as Map<String, dynamic>;

    final String? role = data['role'] as String?;

    if (role == null || role.isEmpty) {
      throw Exception('User role not found.');
    }

    return role.toLowerCase();
  }

  // =====================================
  // LOGOUT USER
  // =====================================

  Future<void> logout() async {
    await _auth.signOut();
  }
}