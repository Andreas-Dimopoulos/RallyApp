import 'package:flutter/foundation.dart';
import '../../core/constants/game_constants.dart';
import '../../data/models/question.dart';
import '../../data/models/session_model.dart';
import '../../data/models/player_answer.dart';
import '../../data/models/stage_model.dart';
import '../../data/repositories/question_repository.dart';
import '../../data/repositories/session_repository.dart';
import '../../data/repositories/user_repository.dart';
import '../../utils/adaptive_learning.dart';
import 'auth_provider.dart';

enum RacePhase { idle, briefing, racing, penalty, results }

class GameProvider extends ChangeNotifier {
  final QuestionRepository _questionRepo;
  final SessionRepository _sessionRepo;
  final UserRepository _userRepo;
  final AuthProvider _authProvider;

  GameProvider({
    QuestionRepository? questionRepo,
    SessionRepository? sessionRepo,
    UserRepository? userRepo,
    required AuthProvider authProvider,
  })  : _questionRepo = questionRepo ?? QuestionRepository(),
        _sessionRepo = sessionRepo ?? SessionRepository(),
        _userRepo = userRepo ?? UserRepository(),
        _authProvider = authProvider;

  // ── State ──────────────────────────────────────────────────────
  RacePhase _phase = RacePhase.idle;
  StageModel? _currentStage;
  List<Question> _raceQuestions = [];
  int _questionIndex = 0;
  int _wrongAnswers = 0;
  int _hintsUsed = 0;
  bool _hintRevealed = false;
  final List<PlayerAnswer> _answers = [];
  final Stopwatch _questionTimer = Stopwatch();
  bool _championshipUnlocked = false;

  // Race display time (real elapsed + penalties), set by RaceScreen before nav
  int _raceDisplaySeconds = 0;
  int get raceDisplaySeconds => _raceDisplaySeconds;
  void recordDisplayTime(int s) { _raceDisplaySeconds = s; }

  // ── Getters ────────────────────────────────────────────────────
  RacePhase get phase => _phase;
  StageModel? get currentStage => _currentStage;
  int get wrongAnswers => _wrongAnswers;
  int get hintsUsed => _hintsUsed;
  bool get hintRevealed => _hintRevealed;
  int get questionIndex => _questionIndex;
  int get totalQuestions => _raceQuestions.length;
  bool get raceFinished => _questionIndex >= _raceQuestions.length;
  bool get isDnf => _wrongAnswers >= GameConstants.maxWrongsBeforeDnf;
  bool get championshipUnlocked => _championshipUnlocked;
  List<PlayerAnswer> get answers => List.unmodifiable(_answers);

  Question? get currentQuestion =>
      _questionIndex < _raceQuestions.length
          ? _raceQuestions[_questionIndex]
          : null;

  String get currentResult {
    if (_wrongAnswers <= GameConstants.goldMaxWrongs)   return GameConstants.resultGold;
    if (_wrongAnswers <= GameConstants.silverMaxWrongs) return GameConstants.resultSilver;
    if (_wrongAnswers <= GameConstants.bronzeMaxWrongs) return GameConstants.resultBronze;
    return GameConstants.resultDnf;
  }

  // ── Race lifecycle ─────────────────────────────────────────────

  Future<void> loadStage(StageModel stage) async {
    _currentStage = stage;
    _phase = RacePhase.briefing;
    notifyListeners();
  }

  Future<void> startRace() async {
    if (_currentStage == null) return;

    final userId = _authProvider.currentUserId;
    final pool = await _questionRepo.getByStage(_currentStage!.id);
    final pastSessions =
        await _sessionRepo.getSessionsByStage(userId, _currentStage!.id);
    final passRate = AdaptiveLearning.computePassRate(
        pastSessions.map((s) => s.result).toList());
    final topicRates =
        await _questionRepo.topicErrorRates(_currentStage!.id);

    _raceQuestions = AdaptiveLearning.selectQuestions(
      pool: pool,
      topicErrorRates: topicRates,
      playerPassRate: passRate,
    );

    _questionIndex = 0;
    _wrongAnswers = 0;
    _hintsUsed = 0;
    _hintRevealed = false;
    _answers.clear();

    _phase = RacePhase.racing;
    _questionTimer.reset();
    _questionTimer.start();
    notifyListeners();
  }

  void revealHint() {
    if (_hintRevealed) return;
    _hintRevealed = true;
    _hintsUsed++;
    notifyListeners();
  }

  Future<void> submitAnswer(String selectedOption) async {
    final q = currentQuestion;
    if (q == null || _phase != RacePhase.racing) return;

    _questionTimer.stop();
    final timeTaken = _questionTimer.elapsed.inMilliseconds / 1000.0;
    final isCorrect = selectedOption == q.correctOption;

    _answers.add(PlayerAnswer(
      userId: _authProvider.currentUserId,
      questionId: q.id,
      chosenOption: selectedOption,
      isCorrect: isCorrect,
      timeTakenSeconds: timeTaken,
      hintUsed: _hintRevealed,
    ));
    await _questionRepo.recordAnswer(q.id, isCorrect: isCorrect);

    if (!isCorrect) {
      _wrongAnswers++;
      if (isDnf) {
        await _finaliseSession(GameConstants.resultDnf);
        return;
      }
      _phase = RacePhase.penalty;
      notifyListeners();
    } else {
      _advanceQuestion();
    }
  }

  void resumeAfterPenalty() {
    if (_phase != RacePhase.penalty) return;
    _advanceQuestion();
  }

  void _advanceQuestion() {
    _questionIndex++;
    _hintRevealed = false;
    if (raceFinished) {
      _finaliseSession(currentResult);
    } else {
      _phase = RacePhase.racing;
      _questionTimer.reset();
      _questionTimer.start();
      notifyListeners();
    }
  }

  Future<void> _finaliseSession(String result) async {
    final userId = _authProvider.currentUserId;
    final stageId = _currentStage!.id;
    final finalTime = _answers.fold<double>(
        0, (sum, a) => sum + (a.timeTakenSeconds ?? 0));
    final medal = result != GameConstants.resultDnf ? result : null;

    final attemptNumber =
        await _sessionRepo.getAttemptCount(userId, stageId) + 1;

    final sessionId = await _sessionRepo.createSession(SessionModel(
      userId: userId,
      stageId: stageId,
      attemptNumber: attemptNumber,
      result: result,
      finalTimeSeconds: finalTime.round(),
      medal: medal,
      timeSpentSeconds: _raceDisplaySeconds,
      completedAt: DateTime.now().toIso8601String(),
    ));

    // Batch-save all answers now that we have a session ID
    for (final a in _answers) {
      await _sessionRepo.saveAnswer(a.withSession(sessionId));
    }

    // Update user stage progress
    await _userRepo.updateBestProgress(
        userId, stageId, result, finalTime.round());
    if (result != GameConstants.resultDnf) {
      await _userRepo.unlockNextStage(userId, stageId);
      await refreshChampionshipStatus(userId);
    }

    _phase = RacePhase.results;
    notifyListeners();
  }

  Future<void> refreshChampionshipStatus(int userId) async {
    _championshipUnlocked = await _userRepo.isChampionshipUnlocked(userId);
    notifyListeners();
  }

  void reset() {
    _phase = RacePhase.idle;
    _currentStage = null;
    _raceQuestions = [];
    _questionIndex = 0;
    _wrongAnswers = 0;
    _hintsUsed = 0;
    _hintRevealed = false;
    _raceDisplaySeconds = 0;
    _answers.clear();
    _questionTimer.reset();
    notifyListeners();
  }
}
