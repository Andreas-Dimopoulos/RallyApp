import 'package:flutter/foundation.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/user_repository.dart';

class AuthProvider extends ChangeNotifier {
  final UserRepository _userRepo;
  AuthProvider({UserRepository? userRepo})
      : _userRepo = userRepo ?? UserRepository();

  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  int get currentUserId => _currentUser!.id;
  UserRepository get userRepo => _userRepo;

  Future<void> login(UserModel user) async {
    _currentUser = user;
    await _userRepo.updateLastLogin(user.id);
    notifyListeners();
  }

  Future<void> logout() async {
    _currentUser = null;
    notifyListeners();
  }
}
