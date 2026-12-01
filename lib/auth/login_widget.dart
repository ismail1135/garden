
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:garden/home.dart';
import 'package:garden/ui/colors.dart';
import 'package:hugeicons_pro/hugeicons.dart';

import '../services/auth_service.dart';
import '../ui/custom_snack.dart';
import 'auth_page_helper.dart';

class LoginWidget extends StatefulWidget {
  final ScrollController scrollController;
  const LoginWidget({super.key, required this.scrollController});

  @override
  State<LoginWidget> createState() => _LoginWidgetState();
}

class _LoginWidgetState extends State<LoginWidget> {
  final _auth = AuthService.instance;
  final _page = AuthPageController.instance;

  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _busy = false;
  bool _obscure = true;

  String? _error;


  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _togglePassword() {
    setState(() => _obscure = !_obscure);
  }

  Future<void> _submit() async {
    if (_busy) return;

    FocusScope.of(context).unfocus();

    final email = _email.text.trim();
    final password = _password.text;

    if (email.isEmpty || !email.contains('@')) {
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

    final err = await _auth.signIn(
      email: email,
      password: password,
    );

    if (!mounted) return;

    if (err == null) {
      CustomSnackBar.show(
        context,
        message: 'Başarıyla giriş yaptınız!',
        type: SnackBarType.success,
      );

      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context)=>HomePage()));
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

            Hero(
              tag: "field_email",
              child: _field(
                _email,
                'E-posta',
                HugeIconsSolid.mail02,
                keyboardType: TextInputType.emailAddress,
                action: TextInputAction.next,
                autofillHints: const [
                  AutofillHints.email,
                ],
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
                autofillHints: const [
                  AutofillHints.password,
                ],
                onSubmitted: _submit,
                suffix: IconButton(
                  onPressed: _togglePassword,
                  icon: Icon(
                    _obscure
                        ? HugeIconsStroke.view
                        : HugeIconsSolid.viewOff,
                      color: MyColors().isDark(context) ? Colors.white38 : Colors.black38
                  ),
                ),
              ),
            ),

            SizedBox(height: 12,),

            Align(
                alignment: AlignmentGeometry.centerRight,
                child: Text("Yardıma mı ihtiyacınız var?")),

            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFC62828),
                  fontSize: 14,
                ),
              ),
            ],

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
                  :  Text(
                'Giriş Yap',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: MyColors().isDark(context) ? Colors.black : Colors.white
                ),
              ),
            ),

            const SizedBox(height: 32),

            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _busy ? null : _page.showSignup,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontSize: 16,
                    ),
                    children: [
                      TextSpan(text: 'Hesabınız yok mu? '),
                      TextSpan(
                        text: 'Hesap Oluştur',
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

    // Yalnızca internet bağlantısı yoksa sarı.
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

    // Sunucu ve servis bağlantı sorunları.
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
        return 'İşlem başarılı!';

      case SnackBarType.authError:
        return error;
    }
  }
}
