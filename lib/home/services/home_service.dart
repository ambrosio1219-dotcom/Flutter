import '../models/home_model.dart';

class HomeService {
  Future<HomeModel> fetchInitialData() async {
    return const HomeModel();
  }

  HomeModel increment(HomeModel model) {
    return model.copyWith(count: model.count + 1);
  }
}
