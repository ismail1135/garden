
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:garden/home.dart';
import 'package:hugeicons_pro/hugeicons.dart';

import '../services/auth_service.dart';
import '../ui/colors.dart';
import '../ui/custom_snack.dart';
import 'auth_page_helper.dart';
import 'login_widget.dart';

class SignupWidget extends StatefulWidget {
  final ScrollController scrollController;
  const SignupWidget({super.key, required this.scrollController});

  @override
  State<SignupWidget> createState() => _SignupWidgetState();
}

class _SignupWidgetState extends State<SignupWidget> {
  final _page = AuthPageController.instance;

  final _auth = AuthService.instance;

  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  static final _usernameRe =
  RegExp(r'^[\p{L}0-9_.]{3,20}$', unicode: true);

  static final _emailRe =
  RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  bool _busy = false;
  bool _obscure = true;


  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;

    FocusScope.of(context).unfocus();

    final username = _username.text.trim();
    final email = _email.text.trim();
    final password = _password.text;

    if (!_usernameRe.hasMatch(username)) {
      CustomSnackBar.show(
        context,
        message: 'Kullanıcı adı 3-20 karakter olmalı. Harf, rakam, _ ve . kullanabilirsin.',
        type: SnackBarType.authError,
      );
      return;
    }

    if (!_emailRe.hasMatch(email)) {
      CustomSnackBar.show(
        context,
        message: 'Geçerli bir e-posta adresi yazın.',
        type: SnackBarType.invalidEmail,
      );
      return;
    }

    if (password.length < 8) {
      CustomSnackBar.show(
        context,
        message: 'Şifre en az 8 karakter olmalı.',
        type: SnackBarType.invalidPassword,
      );
      return;
    }

    setState(() => _busy = true);

    final err = await _auth.signUp(
      name: username,
      email: email,
      password: password,
    );

    if (!mounted) return;

    if (err == null) {
      CustomSnackBar.show(
        context,
        message: 'Hesabınız başarıyla oluşturuldu!',
        type: SnackBarType.success,
      );

      Navigator.pop(context, true);
    } else {
      setState(() => _busy = false);

      final type = _classifyError(err);

      CustomSnackBar.show(
        context,
        message: _friendlyError(err, type),
        type: type,
      );
    }
  }

  Widget _field(
      TextEditingController controller,
      String hint,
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
        color: MyColors().isDark(context) ? CupertinoColors.systemGrey6.darkColor : CupertinoColors.systemGrey6,
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: TextField(
        controller: controller,
        enabled: !_busy,
        obscureText: obscure,
        keyboardType: keyboardType,
        textInputAction: action,
        autofillHints: autofillHints,
        autocorrect: false,
        enableSuggestions: !obscure,
        textAlignVertical: TextAlignVertical.center,
        onSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
        decoration: InputDecoration(
          border: InputBorder.none,
          prefixIcon: Icon(icon, color: MyColors().isDark(context) ? Colors.white38 : Colors.black38),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 40,
            minHeight: 40,
          ),
          suffixIcon: suffix,
          hintText: hint,
          hintStyle: TextStyle( color: MyColors().isDark(context) ? Colors.white38 : Colors.black38),
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          isDense: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: AutofillGroup(
        child: ListView(
          controller: widget.scrollController,
          physics: BouncingScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            const SizedBox(height: 24),

            CupertinoButton(
              onPressed: (){},
              color: CupertinoColors.systemGrey6,
              disabledColor: Colors.black54,
              foregroundColor: Colors.white,
              borderRadius: BorderRadius.circular(100),
              minimumSize: const Size(double.infinity, 60),
              child: _busy
                  ? const CupertinoActivityIndicator(
                color: Colors.white,
              )
                  :  Text(
                'Google ile devam et',
                style: TextStyle(
                  fontSize: 16,
                  color: MyColors().isDark(context) ? Colors.white : Colors.black,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),


            const SizedBox(height: 24),
            Center(child: Text("ya da")),
            const SizedBox(height: 24),


            _field(
              _username,
              'Kullanıcı adı',
              HugeIconsSolid.at,
              action: TextInputAction.next,
              autofillHints: const [AutofillHints.newUsername],
            ),

            const SizedBox(height: 8),

            Hero(
              tag: "field_email",
              child: _field(
                _email,
                'E-posta',
                HugeIconsSolid.mail02,
                keyboardType: TextInputType.emailAddress,
                action: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
              ),
            ),

            const SizedBox(height: 8),

            Hero(
              tag: "field_password",
              child: _field(
                _password,
                'Şifre',
                HugeIconsSolid.lockPassword,
                obscure: _obscure,
                action: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                onSubmitted: _submit,
                suffix: IconButton(
                  onPressed: () {
                    setState(() => _obscure = !_obscure);
                  },
                  icon: Icon(
                    _obscure
                        ? HugeIconsStroke.view
                        : HugeIconsSolid.viewOff,
                      color: MyColors().isDark(context) ? Colors.white38 : Colors.black38
                  ),
                ),
              ),
            ),

            const SizedBox(height: 32),

            CupertinoButton(
              onPressed: _busy ? null : _submit,
              color: MyColors().isDark(context) ? Colors.white : Colors.black,
              disabledColor: Colors.black54,
              foregroundColor: Colors.white,
              borderRadius: BorderRadius.circular(100),
              minimumSize: const Size(double.infinity, 60),
              child: _busy
                  ? const CupertinoActivityIndicator(
                color: Colors.white,
              )
                  : Text(
                'Hesap Oluştur',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: MyColors().isDark(context) ? Colors.black : Colors.white
                ),
              ),
            ),

            const SizedBox(height: 32),

            Text.rich(
               TextSpan(
                style: TextStyle(
                  color: MyColors().isDark(context) ? Colors.white54 : Colors.black54,
                  fontSize: 14,
                ),
                children: [
                  TextSpan(text: 'Platformumuza kayıt olarak '),
                  TextSpan(
                    text: 'Gizlilik Politikasını',
                    style: TextStyle(
                      decoration: TextDecoration.underline,
                      color: MyColors().isDark(context) ? Colors.white70 : Colors.black87,
                    ),
                  ),
                  TextSpan(text: ' ve '),
                  TextSpan(
                    text: 'Kullanım kurallarını',
                    style: TextStyle(
                      decoration: TextDecoration.underline,
                      color: MyColors().isDark(context) ? Colors.white70 : Colors.black87,
                    ),
                  ),
                  TextSpan(text: ' kabul etmiş olursunuz.'),
                ],
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 24),

            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                 _busy ? null : _page.showLogin();
              },
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontSize: 16,
                    ),
                    children: [
                      TextSpan(text: 'Zaten bir hesabınız var mı? '),
                      TextSpan(
                        text: 'Giriş Yap',
                        style: TextStyle(
                          decoration: TextDecoration.underline,
                          color: CupertinoColors.systemGrey
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  SnackBarType _classifyError(String error) {
    final message = error.toLowerCase();

    const internetErrors = [
      'socketexception',
      'failed host lookup',
      'network is unreachable',
      'no internet',
      'internet connection',
      'connection refused',
      'connection timed out',
      'network error',
    ];

    if (internetErrors.any((e) => message.contains(e))) {
      return SnackBarType.noInternet;
    }

    const connectionErrors = [
      'appwrite',
      'server error',
      'service unavailable',
      '502',
      '503',
      '504',
      '500',
      'timeout',
    ];

    if (connectionErrors.any((e) => message.contains(e))) {
      return SnackBarType.connection;
    }

    return SnackBarType.authError;
  }

  String _friendlyError(String error, SnackBarType type) {
    switch (type) {
      case SnackBarType.noInternet:
        return 'İnternet bağlantınızı kontrol edin.';

      case SnackBarType.connection:
        return 'Sunucuya bağlanılamadı. Lütfen tekrar deneyin.';

      case SnackBarType.invalidEmail:
        return 'E-posta adresinizi kontrol edin.';

      case SnackBarType.invalidPassword:
        return 'Şifrenizi kontrol edin.';

      case SnackBarType.success:
        return 'Hesabınız oluşturuldu!';

      case SnackBarType.authError:
        return error;
    }
  }
}
