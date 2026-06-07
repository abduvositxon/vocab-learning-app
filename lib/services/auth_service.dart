import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  
  User? get currentUser => _supabase.auth.currentUser;
  bool get isLoggedIn => currentUser != null;
  
  // Check if current user is admin
  Future<bool> isAdmin() async {
    if (currentUser == null) return false;
    
    try {
      final response = await _supabase
          .from('admins')
          .select('id')
          .eq('user_id', currentUser!.id)
          .maybeSingle();
      
      return response != null;
    } catch (e) {
      debugPrint('Error checking admin status: $e');
      return false;
    }
  }

  // Google Sign In for regular users
  Future<bool> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return false;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final String? idToken = googleAuth.idToken;
      final String? accessToken = googleAuth.accessToken;

      if (idToken == null || accessToken == null) {
        throw Exception('Missing Google Auth Tokens');
      }

      final AuthResponse response = await _supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );

      notifyListeners();
      return response.user != null;
    } catch (e) {
      debugPrint('Google Sign In Error: $e');
      return false;
    }
  }

  // Admin Email/Password Sign In
  Future<bool> signInAsAdmin(String email, String password) async {
    try {
      final AuthResponse response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user != null) {
        // Verify if user is actually an admin
        final isUserAdmin = await isAdmin();
        if (!isUserAdmin) {
          await signOut();
          return false;
        }
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Admin Sign In Error: $e');
      return false;
    }
  }

  // Sign Out
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _supabase.auth.signOut();
      notifyListeners();
    } catch (e) {
      debugPrint('Sign Out Error: $e');
    }
  }

  // Initialize Auth State Listener
  void initAuthListener() {
    _supabase.auth.onAuthStateChange.listen((data) {
      notifyListeners();
    });
  }
}
