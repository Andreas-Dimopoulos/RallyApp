import 'package:flutter/foundation.dart';
import '../../data/models/stage_model.dart';
import '../../data/repositories/stats_repository.dart';
import '../../data/repositories/user_repository.dart';
import 'auth_provider.dart';

class StatsProvider extends ChangeNotifier {
  final StatsRepository _repo;
  final UserRepository _userRepo;
  final AuthProvider _authProvider;

  StatsProvider({
    StatsRepository? repo,
    UserRepository? userRepo,
    required AuthProvider authProvider,
  })  : _repo = repo ?? StatsRepository(),
        _userRepo = userRepo ?? UserRepository(),
        _authProvider = authProvider;

  List<StageModel>              _stages               = [];
  Map<String, dynamic>          _globalStats          = {};
  List<Map<String, dynamic>>    _stageAccuracy        = [];
  List<Map<String, dynamic>>    _hardestQuestions     = [];
  List<Map<String, dynamic>>    _bestTimesPerStage    = [];
  List<Map<String, dynamic>>    _topicWrongCounts     = [];
  List<Map<String, dynamic>>    _sessionTimeSeries    = [];
  List<Map<String, dynamic>>    _wrongAnswersPerStage = [];
  bool _loading = false;

  List<StageModel>           get stages               => _stages;
  Map<String, dynamic>       get globalStats          => _globalStats;
  List<Map<String, dynamic>> get stageAccuracy        => _stageAccuracy;
  List<Map<String, dynamic>> get hardestQuestions     => _hardestQuestions;
  List<Map<String, dynamic>> get bestTimesPerStage    => _bestTimesPerStage;
  List<Map<String, dynamic>> get topicWrongCounts     => _topicWrongCounts;
  List<Map<String, dynamic>> get sessionTimeSeries    => _sessionTimeSeries;
  List<Map<String, dynamic>> get wrongAnswersPerStage => _wrongAnswersPerStage;
  bool                       get loading              => _loading;

  Future<void> load() async {
    if (!_authProvider.isLoggedIn) return;
    final userId = _authProvider.currentUserId;

    _loading = true;
    notifyListeners();

    final results = await Future.wait([
      _userRepo.getAllStagesWithProgress(userId), // 0
      _repo.globalStats(userId),                  // 1
      _repo.stageAccuracy(userId),                // 2
      _repo.hardestQuestions(),                   // 3
      _repo.bestTimesPerStage(userId),            // 4
      _repo.topicWrongCounts(userId),             // 5
      _repo.sessionTimeSeries(userId),            // 6
      _repo.wrongAnswersPerStage(userId),         // 7
    ]);

    _stages               = results[0] as List<StageModel>;
    _globalStats          = results[1] as Map<String, dynamic>;
    _stageAccuracy        = results[2] as List<Map<String, dynamic>>;
    _hardestQuestions     = results[3] as List<Map<String, dynamic>>;
    _bestTimesPerStage    = results[4] as List<Map<String, dynamic>>;
    _topicWrongCounts     = results[5] as List<Map<String, dynamic>>;
    _sessionTimeSeries    = results[6] as List<Map<String, dynamic>>;
    _wrongAnswersPerStage = results[7] as List<Map<String, dynamic>>;

    _loading = false;
    notifyListeners();
  }

  Future<void> refresh() => load();
}
