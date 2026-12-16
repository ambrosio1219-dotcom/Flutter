import 'package:flutter/foundation.dart';

import '../../core/controllers/progress_controller.dart';
import '../models/home_model.dart';
import '../services/home_service.dart';

class HomeController extends ChangeNotifier {
  HomeController(this._progress, {HomeService? service}) : _service = service ?? HomeService();

  final ProgressController _progress;
  final HomeService _service;
  HomeModel _state = const HomeModel();

  HomeModel get state => _state;

  void initialize() {
    _progress.addListener(_refresh);
    _refresh();
  }

  void _refresh() {
    _state = _service.summarize(_progress.state);
    notifyListeners();
  }

  @override
  void dispose() {
    _progress.removeListener(_refresh);
    super.dispose();
  }
}
