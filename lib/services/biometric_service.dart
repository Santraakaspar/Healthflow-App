import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import '../models/user_model.dart';
import 'dart:convert';

class BiometricService {
  final LocalAuthentication _auth = LocalAuthentication();
  static const String _biometricEnabledKey = 'biometric_enabled';
  static const String _biometricUserKey = 'biometric_user';

  // Check if biometric hardware and enrollment are available
  Future<bool> isBiometricAvailable() async {
    try {
      final bool canAuthenticateWithBiometrics = await _auth.canCheckBiometrics;
      final bool canAuthenticate = canAuthenticateWithBiometrics || await _auth.isDeviceSupported();
      return canAuthenticate;
    } on PlatformException catch (e) {
      print('Error checking biometric availability: $e');
      return false;
    }
  }

  // Check if biometrics are currently enabled by the user
  Future<bool> isBiometricEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_biometricEnabledKey) ?? false;
  }

  // Set biometric enabled/disabled preference
  Future<void> setBiometricEnabled(bool enabled, {User? user}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_biometricEnabledKey, enabled);
    if (enabled && user != null) {
      await saveBiometricUser(user);
    } else if (!enabled) {
      await prefs.remove(_biometricUserKey);
    }
  }

  // Save user for biometric login
  Future<void> saveBiometricUser(User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_biometricUserKey, json.encode(user.toJson()));
  }

  // Get saved user for biometric login
  Future<User?> getBiometricUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString(_biometricUserKey);
    if (userJson != null) {
      return User.fromJson(json.decode(userJson));
    }
    return null;
  }

  // Perform authentication
  Future<bool> authenticate({String reason = 'Please authenticate to login'}) async {
    try {
      final bool didAuthenticate = await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false, // Allows fallback to PIN/Passcode if biometrics fail or aren't setup
        ),
      );
      return didAuthenticate;
    } on PlatformException catch (e) {
      print('Error during biometric authentication: $e');
      return false;
    }
  }

  // Get list of available biometrics (Fingerprint, Face, etc.)
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } on PlatformException catch (e) {
      print('Error getting available biometrics: $e');
      return <BiometricType>[];
    }
  }
}
