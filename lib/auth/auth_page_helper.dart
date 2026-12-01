
import 'package:flutter/foundation.dart';

class AuthPageController {
  AuthPageController._();

  static final AuthPageController instance =
  AuthPageController._();

  final ValueNotifier<bool> loginP = ValueNotifier<bool>(true);

  void showLogin() {
    loginP.value = true;
  }

  void showSignup() {
    loginP.value = false;
  }

  void toggle() {
    loginP.value = !loginP.value;
  }

  void dispose() {
    loginP.dispose();
  }
}
