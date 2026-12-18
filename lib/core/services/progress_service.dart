import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/progress.dart';

/// 진행 상황을 기기(웹은 브라우저 저장소)에 읽고 쓴다.
class ProgressService {
  static const _key = 'drum_rhythm_progress_v1';

  Future<Progress> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return const Progress();
      return Progress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const Progress();
    }
  }

  Future<void> save(Progress p) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(p.toJson()));
    } catch (_) {
      // 저장에 실패해도 게임은 계속된다.
    }
  }

  Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {}
  }
}

/// 테스트용: 저장하지 않고 메모리에만 둔다.
class MemoryProgressService extends ProgressService {
  Progress stored = const Progress();
  @override
  Future<Progress> load() async => stored;
  @override
  Future<void> save(Progress p) async => stored = p;
  @override
  Future<void> clear() async => stored = const Progress();
}
