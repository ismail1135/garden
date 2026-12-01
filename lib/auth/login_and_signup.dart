import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:garden/auth/login_widget.dart';
import 'package:garden/auth/signup_widget.dart';
import 'package:garden/ui/blured_switch.dart';

import 'package:hugeicons_pro/hugeicons.dart';

import '../services/appwrite_config.dart';
import '../services/auth_service.dart';
import '../ui/bubble_buttons.dart';
import '../ui/colors.dart';
import '../world/artwork_sheet.dart';
import '../world/garden_controller.dart';
import '../world/garden_world.dart';
import '../world/world_view.dart';
import 'auth_page_helper.dart';

class LoginAndSignup extends StatefulWidget {
  const LoginAndSignup({super.key});

  @override
  State<LoginAndSignup> createState() => _LoginAndSignupState();
}

class _LoginAndSignupState extends State<LoginAndSignup>
    with SingleTickerProviderStateMixin {
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();

  static const double _minExtent = 0.15;
  static const double _maxExtent = 0.8;

  late final GardenWorld _world = GardenWorld();
  late final GardenController _ctrl = GardenController(
    world: _world,
    vsync: this,
  );

  final _auth = AuthService.instance;
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  static final _usernameRe = RegExp(r'^[\p{L}0-9_.]{3,20}$', unicode: true);
  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  bool _signUp = true;
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _world.init();
    _sheetController.addListener(_onSheetChanged);
  }

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _ctrl.dispose();
    _world.dispose();
    _sheetController.dispose();
    _sheetController.removeListener(_onSheetChanged);
    super.dispose();
  }

  double _calculateBlur() {
    if (!_sheetController.isAttached) return 0;

    final extent = _sheetController.size;

    final progress = ((_maxExtent - extent) / (_maxExtent - _minExtent)).clamp(
      0.0,
      1.0,
    );

    return Curves.easeInOut.transform(progress) * 35;
  }

  void _openArtwork(Artwork art) {
    showArtworkSheet(context, art: art, nearby: _world.nearby(art));
  }

  void _toggleMode() {
    if (_busy) return;
    setState(() {
      _signUp = !_signUp;
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();

    final username = _username.text.trim();
    final email = _email.text.trim();
    final password = _password.text;

    String? problem;
    if (_signUp && !_usernameRe.hasMatch(username)) {
      problem =
          'Kullanıcı adı 3-20 karakter olmalı (harf, rakam, _ ve . kullanabilirsin).';
    } else if (!_emailRe.hasMatch(email)) {
      problem = 'Geçerli bir e-posta yaz.';
    } else if (password.length < 8) {
      problem = 'Şifre en az 8 karakter olmalı.';
    }
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    final err = _signUp
        ? await _auth.signUp(name: username, email: email, password: password)
        : await _auth.signIn(email: email, password: password);
    _finish(err);
  }

  Future<void> _google() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await _auth.signInWithGoogle();
    _finish(err);
  }

  void _finish(String? err) {
    if (!mounted) return;
    if (err == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _busy = false;
        _error = err;
      });
    }
  }

  bool loginP = true;
  bool sheetDown = false;

  void _onSheetChanged() {
    if (!_sheetController.isAttached) return;

    final shouldBeDown = _sheetController.size <= 0.2;

    if (sheetDown != shouldBeDown) {
      setState(() {
        sheetDown = shouldBeDown;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              ignoring: !sheetDown,
              child: WorldView(controller: _ctrl, onArtworkTap: _openArtwork),
            ),
          ),

          DraggableScrollableSheet(
            initialChildSize: 0.8,
            minChildSize: 0.15,
            maxChildSize: 0.8,
            snap: true,
            controller: _sheetController,
            snapSizes: const [0.15, 0.8],
            builder: (context, scrollController) {
              return Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                  color: MyColors().isDark(context) ? MyColors().darkbg :MyColors().bg,
                ),
                child: Column(
                  children: [
                    // Sabit drag handle alanı
                    SizedBox(
                      height: 32,
                      width: double.infinity,
                      child: Center(
                        child: Container(
                          width: 40,
                          height: 5,
                          decoration: BoxDecoration(
                            color: MyColors().isDark(context) ? Colors.white38 : Colors.black26,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),

                    Expanded(
                      child: ValueListenableBuilder<bool>(
                        valueListenable: AuthPageController.instance.loginP,
                        builder: (context, loginP, _) {
                          return AnimatedBuilder(
                            animation: _sheetController,
                            child: BlurTransitionWidget(
                              duration: Duration(milliseconds: 1300),
                              child: loginP
                                  ? LoginWidget(
                                      key: const ValueKey('login'),
                                      scrollController: scrollController,
                                    )
                                  : SignupWidget(
                                      key: const ValueKey('signup'),
                                      scrollController: scrollController,
                                    ),
                            ),
                            builder: (context, child) {
                              final extent = _sheetController.isAttached
                                  ? _sheetController.size
                                  : _maxExtent;

                              const deadZone = 0.05;
                              const blurStart = 0.75;
                              const blurEnd = 0.15;

                              final progress =
                                  ((blurStart - extent) / (blurStart - blurEnd))
                                      .clamp(0.0, 1.0);

                              final adjustedProgress = progress <= deadZone
                                  ? 0.0
                                  : (progress - deadZone) / (1 - deadZone);

                              final blur =
                                  Curves.easeInOutCubic.transform(
                                    adjustedProgress.clamp(0.0, 1.0),
                                  ) *
                                  40;


                              return ImageFiltered(
                                imageFilter: ImageFilter.blur(
                                  sigmaX: blur,
                                  sigmaY: blur,
                                ),
                                child: child,
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          Positioned(
            left: 16,
            top: 20,
            child: SafeArea(
              child: BuildBubbleButton(
                targetW: 50,
                targetH: 50,
                color: MyColors().isDark(context)
                    ? CupertinoColors.tertiaryLabel
                    : Colors.white60,
                callback: () {
                  if (_busy) return;
                  Navigator.pop(context, false);
                },
                icon: Icon(
                  HugeIconsStroke.arrowLeft01,
                  size: 32,
                  color: MyColors().isDark(context)
                      ? Colors.white
                      : Colors.black,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAuthTextField(
    TextEditingController controller,
    String placeholder,
    IconData icon, {
    bool obscure = false,
    TextInputType? keyboardType,
    TextInputAction? action,
    Iterable<String>? autofillHints,
    Widget? suffix,
    VoidCallback? onSubmitted,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: CupertinoColors.systemGrey6,
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: TextField(
        controller: controller,
        enabled: !_busy,
        obscureText: obscure,
        enableSuggestions: !obscure,
        autocorrect: false,
        keyboardType: keyboardType,
        textInputAction: action,
        autofillHints: autofillHints,
        onSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
        textAlignVertical: TextAlignVertical.center,
        decoration: InputDecoration(
          border: InputBorder.none,
          prefixIcon: Icon(icon, color: Colors.black38, size: 22),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 30,
            minHeight: 48,
          ),
          suffixIcon: suffix,
          hintText: placeholder,
          hintStyle: const TextStyle(color: Colors.black38),
          contentPadding: EdgeInsets.zero,
          isDense: true,
        ),
      ),
    );
  }

  Widget _form() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 24),

            if (AppwriteConfig.googleEnabled) ...[
              CupertinoButton(
                onPressed: _busy ? null : _google,
                color: CupertinoColors.systemGrey6,
                foregroundColor: Colors.black,
                borderRadius: BorderRadius.circular(100),
                minimumSize: const Size(double.infinity, 56),
                child: const Text(
                  'Google ile devam et',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 16),
              const Text('ya da', textAlign: TextAlign.center),
              const SizedBox(height: 16),
            ],

            if (_signUp) ...[
              _buildAuthTextField(
                _username,
                'Kullanıcı adı',
                HugeIconsSolid.at,
                action: TextInputAction.next,
                autofillHints: const [AutofillHints.newUsername],
              ),
              const SizedBox(height: 8),
            ],
            _buildAuthTextField(
              _email,
              'E-posta',
              HugeIconsSolid.mail02,
              keyboardType: TextInputType.emailAddress,
              action: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
            ),
            const SizedBox(height: 8),
            _buildAuthTextField(
              _password,
              'Şifre',
              HugeIconsSolid.lockPassword,
              obscure: _obscure,
              action: TextInputAction.done,
              autofillHints: [
                _signUp ? AutofillHints.newPassword : AutofillHints.password,
              ],
              onSubmitted: _submit,
              suffix: IconButton(
                icon: Icon(
                  _obscure ? HugeIconsStroke.view : HugeIconsSolid.viewOff,
                  color: Colors.black38,
                  size: 22,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),

            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFC62828), fontSize: 14),
              ),
            ],

            const SizedBox(height: 32),
            CupertinoButton(
              onPressed: _busy ? null : _submit,
              color: Colors.black,
              disabledColor: Colors.black54,
              foregroundColor: Colors.white,
              borderRadius: BorderRadius.circular(100),
              minimumSize: const Size(double.infinity, 60),
              child: _busy
                  ? const CupertinoActivityIndicator(color: Colors.white)
                  : Text(
                      _signUp ? 'Hesap Oluştur' : 'Giriş Yap',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),

            SizedBox(height: 32),

            if (_signUp) ...[
              const SizedBox(height: 32),
              RichText(
                textAlign: TextAlign.center,
                text: const TextSpan(
                  style: TextStyle(
                    color: Colors.black54,
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                  children: <TextSpan>[
                    TextSpan(text: 'Platformumuza kayıt olarak '),
                    TextSpan(
                      text: 'Gizlilik Politikasını',
                      style: TextStyle(
                        fontSize: 14,
                        decoration: TextDecoration.underline,
                        color: Colors.black87,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    TextSpan(text: ' ve '),
                    TextSpan(
                      text: 'Kullanım kurallarını',
                      style: TextStyle(
                        fontSize: 14,
                        decoration: TextDecoration.underline,
                        color: Colors.black87,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    TextSpan(text: ' kabul etmiş olursunuz.'),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _toggleMode,
              child: RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  children: <TextSpan>[
                    TextSpan(
                      text: _signUp
                          ? 'Zaten bir hesabınız var mı? '
                          : 'Hesabınız yok mu? ',
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    TextSpan(
                      text: _signUp ? 'Giriş Yap' : 'Hesap Oluştur',
                      style: const TextStyle(
                        fontSize: 16,
                        decoration: TextDecoration.underline,
                        color: Colors.black87,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
