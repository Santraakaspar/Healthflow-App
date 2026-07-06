
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/user_model.dart';
import 'database_helper.dart';

class AuthService extends ChangeNotifier {
  User? _currentUser;
  bool _isLoggedIn = false;

  User? get currentUser => _currentUser;
  bool get isLoggedIn => _isLoggedIn;

  AuthService() {
    _loadUser();
  }

  Future<void> _loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString('currentUser');
    if (userJson != null) {
      _currentUser = User.fromJson(json.decode(userJson));
      _isLoggedIn = true;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    try {
      final user = await DatabaseHelper.instance.login(email, password);
      
      if (user != null) {
        _currentUser = user;
        _isLoggedIn = true;

        // Save to SharedPreferences for session persistence
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('currentUser', json.encode(_currentUser!.toJson()));

        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      print('Login error: $e');
      rethrow; // Propagate error to UI
    }
  }

  Future<bool> signup(Map<String, dynamic> userData, String password) async {
    try {
      // 1. Register in DB
      final success = await DatabaseHelper.instance.registerUser(userData, password);
      
      if (success) {
        // 2. Auto-login after successful registration
        return await login(userData['email'], password);
      }
      return false;
    } catch (e) {
      print('Signup error: $e');
      rethrow; // Propagate error
    }
  }

  Future<bool> biometricLogin(User user) async {
    _currentUser = user;
    _isLoggedIn = true;

    // Save to SharedPreferences for session persistence
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currentUser', json.encode(_currentUser!.toJson()));

    notifyListeners();
    return true;
  }

  Future<void> logout() async {
    _currentUser = null;
    _isLoggedIn = false;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('currentUser');

    notifyListeners();
  }

  Future<bool> updateProfile(Map<String, dynamic> updates) async {
    if (_currentUser == null) return false;

    try {
      // Create updated user object
      final currentJson = _currentUser!.toJson();
      currentJson.addAll(updates);
      final updatedUser = User.fromJson(currentJson);

      // Update in DB
      final success = await DatabaseHelper.instance.updateUser(updatedUser);

      if (success) {
        _currentUser = updatedUser;

        // Update SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('currentUser', json.encode(_currentUser!.toJson()));

        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      print('Update profile error: $e');
      return false;
    }
  }

  Future<bool> changePassword(String currentPassword, String newPassword) async {
    if (_currentUser == null) return false;

    try {
      // Verify current password first (optional, but good practice)
      final user = await DatabaseHelper.instance.login(_currentUser!.email, currentPassword);
      if (user == null) return false;

      // Update password
      return await DatabaseHelper.instance.changePassword(_currentUser!.id, newPassword);
    } catch (e) {
      return false;
    }
  }
}
