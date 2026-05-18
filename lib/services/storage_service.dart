import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../firebase_options.dart';

// Session state to store current logged-in user
Map<String, dynamic>? currentUser;

// ================= STORAGE & FIREBASE SERVICE =================
class StorageService {
  static bool isFirebaseConnected = false;
  static SharedPreferences? _prefs;

  static Future<void> init() async {
    // 1. Initialize SharedPreferences for local persistence fallback
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (e) {
      debugPrint("SharedPreferences init error: $e");
    }

    // 2. Initialize Firebase with safe fallback
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      isFirebaseConnected = true;
      debugPrint("Firebase Connected successfully!");
    } catch (e) {
      debugPrint("Firebase connection failed or not configured. Offline mode enabled: $e");
      isFirebaseConnected = false;
    }
  }

  // --- LOCAL PERSISTENCE BACKUPS ---
  static List<Map<String, dynamic>> _getLocalUsers() {
    final String? data = _prefs?.getString('pm_users');
    if (data == null) return [];
    return List<Map<String, dynamic>>.from(json.decode(data));
  }

  static Future<void> _saveLocalUsers(List<Map<String, dynamic>> users) async {
    await _prefs?.setString('pm_users', json.encode(users));
  }

  static List<Map<String, dynamic>> _getLocalPasswords() {
    final String? data = _prefs?.getString('pm_passwords');
    if (data == null) return [];
    return List<Map<String, dynamic>>.from(json.decode(data));
  }

  static Future<void> _saveLocalPasswords(List<Map<String, dynamic>> passwords) async {
    await _prefs?.setString('pm_passwords', json.encode(passwords));
  }

  // --- REGISTRATION FLOW WITH DUPLICATION CHECK ---
  static Future<String?> registerUser({
    required String name,
    required String username,
    required String email,
    required String password,
    required String specialCode,
  }) async {
    final lowerUser = username.trim().toLowerCase();
    final lowerEmail = email.trim().toLowerCase();
    final cleanCode = specialCode.trim();

    if (name.trim().isEmpty || lowerUser.isEmpty || lowerEmail.isEmpty || password.isEmpty || cleanCode.isEmpty) {
      return "Semua kolom pendaftaran wajib diisi!";
    }

    if (isFirebaseConnected) {
      try {
        final firestore = FirebaseFirestore.instance;

        // Check Username Duplicate
        final userCheck = await firestore
            .collection('users')
            .where('username', isEqualTo: lowerUser)
            .get();
        if (userCheck.docs.isNotEmpty) return "Username sudah digunakan!";

        // Check Email Duplicate
        final emailCheck = await firestore
            .collection('users')
            .where('email', isEqualTo: lowerEmail)
            .get();
        if (emailCheck.docs.isNotEmpty) return "Email sudah digunakan!";

        // Check Special Code Duplicate
        final codeCheck = await firestore
            .collection('users')
            .where('specialCode', isEqualTo: cleanCode)
            .get();
        if (codeCheck.docs.isNotEmpty) return "Kode khusus sudah digunakan!";

        // Save to Cloud Firestore
        await firestore.collection('users').add({
          'name': name.trim(),
          'username': lowerUser,
          'email': lowerEmail,
          'password': password,
          'specialCode': cleanCode,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return null; // Success
      } catch (e) {
        debugPrint("Firestore Register failed, fallback to local: $e");
      }
    }

    // Local Fallback Check
    final users = _getLocalUsers();
    if (users.any((u) => u['username'] == lowerUser)) return "Username sudah digunakan!";
    if (users.any((u) => u['email'] == lowerEmail)) return "Email sudah digunakan!";
    if (users.any((u) => u['specialCode'] == cleanCode)) return "Kode khusus sudah digunakan!";

    // Save to SharedPreferences
    users.add({
      'name': name.trim(),
      'username': lowerUser,
      'email': lowerEmail,
      'password': password,
      'specialCode': cleanCode,
    });
    await _saveLocalUsers(users);
    return null; // Success
  }

  // --- LOGIN FLOW FOR 3 DISTINCT METHODS ---
  static Future<Map<String, dynamic>?> loginUser({
    required String identifier,
    required String credential,
    required String method, // 'email', 'username', 'code'
  }) async {
    final cleanId = identifier.trim().toLowerCase();
    final cleanCred = credential.trim();

    if (isFirebaseConnected) {
      try {
        final firestore = FirebaseFirestore.instance;
        QuerySnapshot<Map<String, dynamic>> res;

        if (method == 'email') {
          res = await firestore
              .collection('users')
              .where('email', isEqualTo: cleanId)
              .where('password', isEqualTo: cleanCred)
              .limit(1)
              .get();
        } else if (method == 'username') {
          res = await firestore
              .collection('users')
              .where('username', isEqualTo: cleanId)
              .where('password', isEqualTo: cleanCred)
              .limit(1)
              .get();
        } else {
          // Special code only
          res = await firestore
              .collection('users')
              .where('specialCode', isEqualTo: cleanId)
              .limit(1)
              .get();
        }

        if (res.docs.isNotEmpty) {
          final data = res.docs.first.data();
          data['id'] = res.docs.first.id;
          return data;
        }
      } catch (e) {
        debugPrint("Firestore Login failed, fallback to local: $e");
      }
    }

    // Local Fallback Authentication
    final users = _getLocalUsers();
    for (var u in users) {
      if (method == 'email' && u['email'] == cleanId && u['password'] == cleanCred) {
        return u;
      }
      if (method == 'username' && u['username'] == cleanId && u['password'] == cleanCred) {
        return u;
      }
      if (method == 'code' && u['specialCode'] == cleanId) {
        return u;
      }
    }
    return null;
  }

  // --- UPDATE USER PROFILE FLOW ---
  static Future<String?> updateProfile({
    required String oldUsername,
    required String newName,
    required String newUsername,
    required String newSpecialCode,
  }) async {
    final cleanName = newName.trim();
    final cleanUser = newUsername.trim().toLowerCase();
    final cleanCode = newSpecialCode.trim();

    if (cleanName.isEmpty || cleanUser.isEmpty || cleanCode.isEmpty) {
      return "Semua kolom profil wajib diisi!";
    }

    if (isFirebaseConnected) {
      try {
        final firestore = FirebaseFirestore.instance;

        // Query user doc ID
        final userQuery = await firestore
            .collection('users')
            .where('username', isEqualTo: oldUsername)
            .limit(1)
            .get();

        if (userQuery.docs.isNotEmpty) {
          final docId = userQuery.docs.first.id;
          final existingData = userQuery.docs.first.data();

          // Username Duplicate Check
          if (cleanUser != oldUsername) {
            final userDup = await firestore
                .collection('users')
                .where('username', isEqualTo: cleanUser)
                .get();
            if (userDup.docs.isNotEmpty) return "Username sudah digunakan!";
          }

          // Special Code Duplicate Check
          if (cleanCode != existingData['specialCode']) {
            final codeDup = await firestore
                .collection('users')
                .where('specialCode', isEqualTo: cleanCode)
                .get();
            if (codeDup.docs.isNotEmpty) return "Kode khusus sudah digunakan!";
          }

          // Perform Updates in User collection
          await firestore.collection('users').doc(docId).update({
            'name': cleanName,
            'username': cleanUser,
            'specialCode': cleanCode,
          });

          // Perform cascade updates to all saved passwords for this user
          final passwordsQuery = await firestore
              .collection('passwords')
              .where('userRef', isEqualTo: oldUsername)
              .get();

          final batch = firestore.batch();
          for (var doc in passwordsQuery.docs) {
            batch.update(doc.reference, {'userRef': cleanUser});
          }
          await batch.commit();

          return null; // Success
        }
      } catch (e) {
        debugPrint("Firestore update profile failed: $e");
      }
    }

    // Local Fallback Update
    final users = _getLocalUsers();
    final idx = users.indexWhere((u) => u['username'] == oldUsername);
    if (idx != -1) {
      if (cleanUser != oldUsername && users.any((u) => u['username'] == cleanUser)) {
        return "Username sudah digunakan!";
      }
      if (cleanCode != users[idx]['specialCode'] && users.any((u) => u['specialCode'] == cleanCode)) {
        return "Kode khusus sudah digunakan!";
      }

      users[idx]['name'] = cleanName;
      users[idx]['username'] = cleanUser;
      users[idx]['specialCode'] = cleanCode;
      await _saveLocalUsers(users);

      // Local Passwords Cascade Update
      final passwords = _getLocalPasswords();
      for (var p in passwords) {
        if (p['userRef'] == oldUsername) {
          p['userRef'] = cleanUser;
        }
      }
      await _saveLocalPasswords(passwords);
      return null; // Success
    }

    return "Profil pengguna tidak ditemukan!";
  }

  // --- PASSWORD CRUD FLOW ---
  static Future<List<Map<String, dynamic>>> getPasswords(String username) async {
    final lowerUser = username.trim().toLowerCase();

    if (isFirebaseConnected) {
      try {
        final firestore = FirebaseFirestore.instance;
        final res = await firestore
            .collection('passwords')
            .where('userRef', isEqualTo: lowerUser)
            .get();
        return res.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          return data;
        }).toList();
      } catch (e) {
        debugPrint("Firestore fetch passwords failed: $e");
      }
    }

    // Local Fallback
    final list = _getLocalPasswords();
    return list.where((p) => p['userRef'] == lowerUser).toList();
  }

  static Future<void> addPassword({
    required String userRef,
    required String serviceName,
    required String accountUsername,
    required String accountPassword,
  }) async {
    final lowerUser = userRef.trim().toLowerCase();

    if (isFirebaseConnected) {
      try {
        final firestore = FirebaseFirestore.instance;
        await firestore.collection('passwords').add({
          'userRef': lowerUser,
          'serviceName': serviceName.trim(),
          'accountUsername': accountUsername.trim(),
          'accountPassword': accountPassword,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return;
      } catch (e) {
        debugPrint("Firestore add password error, saving locally: $e");
      }
    }

    // Local Fallback
    final list = _getLocalPasswords();
    list.add({
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'userRef': lowerUser,
      'serviceName': serviceName.trim(),
      'accountUsername': accountUsername.trim(),
      'accountPassword': accountPassword,
    });
    await _saveLocalPasswords(list);
  }

  static Future<void> updatePassword({
    required String id,
    required String serviceName,
    required String accountUsername,
    required String accountPassword,
  }) async {
    if (isFirebaseConnected) {
      try {
        final firestore = FirebaseFirestore.instance;
        await firestore.collection('passwords').doc(id).update({
          'serviceName': serviceName.trim(),
          'accountUsername': accountUsername.trim(),
          'accountPassword': accountPassword,
        });
        return;
      } catch (e) {
        debugPrint("Firestore update password error: $e");
      }
    }

    // Local Fallback
    final list = _getLocalPasswords();
    final idx = list.indexWhere((p) => p['id'] == id);
    if (idx != -1) {
      list[idx]['serviceName'] = serviceName.trim();
      list[idx]['accountUsername'] = accountUsername.trim();
      list[idx]['accountPassword'] = accountPassword;
      await _saveLocalPasswords(list);
    }
  }

  static Future<void> deletePassword(String id) async {
    if (isFirebaseConnected) {
      try {
        final firestore = FirebaseFirestore.instance;
        await firestore.collection('passwords').doc(id).delete();
        return;
      } catch (e) {
        debugPrint("Firestore delete password error: $e");
      }
    }

    // Local Fallback
    final list = _getLocalPasswords();
    list.removeWhere((p) => p['id'] == id);
    await _saveLocalPasswords(list);
  }
}
