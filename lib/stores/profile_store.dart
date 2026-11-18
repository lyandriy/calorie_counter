import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';

class ProfileStore extends ChangeNotifier {
  static const String _storageKey = 'user_profile';

  UserProfile _profile = const UserProfile();
  UserProfile get profile => _profile;

  void update(UserProfile profile) {
    _profile = profile;
    notifyListeners();
    _save();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_storageKey);
    if (text == null) return;

    _profile = UserProfile.fromJson(jsonDecode(text) as Map<String, dynamic>);
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_profile.toJson()));
  }
}

final profileStore = ProfileStore();