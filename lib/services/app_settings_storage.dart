import 'dart:ui' as ui; // Cihaz dilini okumak için eklendi
import 'package:flutter/cupertino.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettingsStorage {
  static const String _themeKey = 'app_selected_theme';
  static const String _langKey = 'app_selected_language';
  static const String _appIconKey = 'selected_app_icon';

  //Notifiers
  static final ValueNotifier<int> themeNotifier = ValueNotifier<int>(0);
  static final ValueNotifier<String> langNotifier = ValueNotifier<String>('en');

  // Starter Values
  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    themeNotifier.value = prefs.getInt(_themeKey) ?? 0;

    // 1. Kullanıcının önceden seçtiği bir dil var mı kontrol et
    String? savedLang = prefs.getString(_langKey);

    // 2. Eğer daha önce dil seçilmemişse (uygulama ilk kez açılıyorsa)
    if (savedLang == null) {
      // Cihazın mevcut sistem dilini al (Örn: 'tr', 'en', 'fr', 'de')
      String deviceLang = ui.PlatformDispatcher.instance.locale.languageCode;

      // Uygulamamızın desteklediği diller
      const supportedLangs = ['en', 'tr', 'it', 'ru'];

      // Cihazın dili desteklediklerimiz arasında varsa onu kullan, yoksa 'en' yap
      if (supportedLangs.contains(deviceLang)) {
        savedLang = deviceLang;
      } else {
        savedLang = 'en';
      }

      // İsteğe bağlı: Bulunan varsayılan dili de hafızaya kaydedebiliriz
      // await prefs.setString(_langKey, savedLang);
    }

    langNotifier.value = savedLang;
  }

  // Temayı kaydet ve notifier'ı tetikle
  static Future<void> saveTheme(int themeIndex) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_themeKey, themeIndex);
    themeNotifier.value = themeIndex;
  }

  static Future<int> getTheme() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_themeKey) ?? 0;
  }

  //language
  static Future<void> saveLanguage(String langCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_langKey, langCode);
    langNotifier.value = langCode;
  }

  // Seçilen ikonu kaydet
  static Future<void> saveAppIcon(String iconAlias) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_appIconKey, iconAlias);
  }

  // Seçilen ikonu getir (kayıt yoksa boş döner)
  static Future<String> getAppIcon() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_appIconKey) ?? '';
  }
}