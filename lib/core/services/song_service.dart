import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/song.dart';

/// 곡 목록과 채보를 앱 안의 파일에서 읽는다.
class SongService {
  SongService({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  List<Song>? _songs;
  final _charts = <String, Chart>{};

  /// 테스트에서 바꿔 끼울 수 있게.
  static SongService instance = SongService();

  Future<List<Song>> songs() async {
    final cached = _songs;
    if (cached != null) return cached;
    final raw = await _bundle.loadString('assets/songs/songs.json');
    final list = (jsonDecode(raw) as List).map((e) => Song.fromJson((e as Map).cast<String, dynamic>())).toList();
    return _songs = list;
  }

  Future<Chart> chart(Song song) async {
    final cached = _charts[song.id];
    if (cached != null) return cached;
    final raw = await _bundle.loadString(song.chartAsset);
    return _charts[song.id] = Chart.fromJson((jsonDecode(raw) as Map).cast<String, dynamic>());
  }
}
