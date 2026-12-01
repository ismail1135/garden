import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart' as enums;
import 'package:appwrite/models.dart' as models;
import 'package:flutter/foundation.dart';

import 'appwrite_config.dart';

enum AuthStatus { unknown, signedOut, signedIn }

/// Tek yerden oturum yönetimi. UI bunu dinler:
///   ListenableBuilder(listenable: AuthService.instance, builder: ...)
///
/// Misafir = oturum yok. Appwrite'ta okuma izni Role.any() olan veriler
/// oturumsuz da okunabildiği için haritayı gezmek için anonim hesap gerekmez.
class AuthService extends ChangeNotifier {
  AuthService._();
  static final AuthService instance = AuthService._();

  final Client client = Client()
    ..setEndpoint(AppwriteConfig.endpoint)
    ..setProject(AppwriteConfig.projectId);

  late final Account account = Account(client);

  AuthStatus _status = AuthStatus.unknown;
  models.User? _user;

  AuthStatus get status => _status;
  models.User? get user => _user;
  bool get isSignedIn => _status == AuthStatus.signedIn && _user != null;
  String get userId => _user?.$id ?? '';

  String get displayName {
    final n = (_user?.name ?? '').trim();
    if (n.isNotEmpty) return n;
    final mail = _user?.email ?? '';
    return mail.contains('@') ? mail.split('@').first : '';
  }

  /// Uygulama açılırken bir kez çağır: kayıtlı oturum var mı bakar.
  /// Debug modda konsola "[Appwrite] ..." satırı yazar: bağlantı testi budur.
  Future<void> init() async {
    if (kDebugMode &&
        (AppwriteConfig.projectId.startsWith('BURAYA') ||
            AppwriteConfig.endpoint.contains('<REGION>'))) {
      debugPrint(
        '[Appwrite] appwrite_config.dart içindeki endpoint / projectId '
            'henüz doldurulmamış.',
      );
    }
    await _refresh();
  }

  Future<void> _refresh() async {
    try {
      _user = await account.get();
      _status = AuthStatus.signedIn;
      if (kDebugMode) {
        debugPrint('[Appwrite] Bağlantı OK, oturum açık: ${_user?.email}');
      }
    } catch (e) {
      _user = null;
      _status = AuthStatus.signedOut;
      if (kDebugMode) debugPrint('[Appwrite] ${_describe(e)}');
    }
    notifyListeners();
  }

  String _describe(Object e) {
    if (e is AppwriteException) {
      if (e.code == 401) {
        return 'Bağlantı OK: sunucuya ulaşıldı, oturum yok (misafir). '
            'Bu beklenen durum.';
      }
      return 'Sunucu hata döndü -> code: ${e.code}, type: ${e.type}, '
          'message: ${e.message}';
    }
    return 'Sunucuya ulaşılamadı (endpoint, Project ID ya da internet?): $e';
  }

  /// Hepsi başarıda null, hatada kullanıcıya gösterilecek mesaj döner.
  Future<String?> signUp({
    required String name,
    required String email,
    required String password,
  }) =>
      _run(() async {
        await account.create(
          userId: ID.unique(),
          email: email.trim(),
          password: password,
          name: name.trim(),
        );
        await account.createEmailPasswordSession(
          email: email.trim(),
          password: password,
        );
      });

  Future<String?> signIn({
    required String email,
    required String password,
  }) =>
      _run(() async {
        await account.createEmailPasswordSession(
          email: email.trim(),
          password: password,
        );
      });

  Future<String?> signInWithGoogle() => _run(() async {
    await account.createOAuth2Session(provider: enums.OAuthProvider.google);
  });

  Future<void> signOut() async {
    try {
      await account.deleteSession(sessionId: 'current');
    } catch (_) {}
    _user = null;
    _status = AuthStatus.signedOut;
    notifyListeners();
  }

  Future<String?> _run(Future<void> Function() action) async {
    try {
      await action();
      await _refresh();
      return isSignedIn ? null : 'Giriş tamamlanamadı, tekrar dene.';
    } on AppwriteException catch (e) {
      if (kDebugMode) {
        debugPrint('[Appwrite] code: ${e.code}, type: ${e.type}, '
            'message: ${e.message}');
      }
      return _friendly(e);
    } catch (e) {
      if (kDebugMode) debugPrint('[Appwrite] $e');
      return 'İşlem tamamlanamadı. Bağlantını kontrol edip tekrar dene.';
    }
  }

  String _friendly(AppwriteException e) {
    final code = e.code;
    if (code == 409) return 'Bu e-posta ile zaten bir hesap var.';
    if (code == 401) return 'E-posta ya da şifre hatalı.';
    if (code == 429) return 'Çok fazla deneme yaptın, biraz bekleyip tekrar dene.';
    if (code == 400) {
      return 'Bilgilerini kontrol et (şifre en az 8 karakter olmalı). '
          '${e.message ?? ''}';
    }
    return 'Bir sorun oldu: ${e.message ?? 'bilinmeyen hata'}';
  }

  String get username => _user?.name ?? '';

  String get email => _user?.email ?? '';

  String get avatarUrl {
    final prefs = _user?.prefs.data ?? {};
    return prefs['avatarUrl']?.toString() ?? '';
  }

  bool get isEmailVerified => _user?.emailVerification ?? false;

  DateTime? get registrationDate {
    final value = _user?.registration;
    return value == null ? null : DateTime.tryParse(value);
  }

  Future<void> refreshProfile() async {
    try {
      _user = await account.get();
      _status = AuthStatus.signedIn;
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Profil yenilenemedi: $e');
      }
    }
  }

  Future<String?> updateUsername(String name) async {
    try {
      _user = await account.updateName(name: name.trim());
      notifyListeners();
      return null;
    } on AppwriteException catch (e) {
      return _friendly(e);
    } catch (_) {
      return 'Kullanıcı adı güncellenemedi.';
    }
  }

  Future<String?> updateAvatar(String fileId) async {
    try {
      final prefs = Map<String, dynamic>.from(
        _user?.prefs.data ?? {},
      );

      prefs['avatarFileId'] = fileId;

      _user = await account.updatePrefs(prefs: prefs);
      notifyListeners();

      return null;
    } on AppwriteException catch (e) {
      return _friendly(e);
    } catch (_) {
      return 'Profil fotoğrafı güncellenemedi.';
    }
  }
}