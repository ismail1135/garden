/// Appwrite Console -> projen -> Settings sayfasından kopyala.
class AppwriteConfig {
  AppwriteConfig._();

  static const String endpoint = 'https://fra.cloud.appwrite.io/v1';
  static const String projectId = '6af99b0c002f190b2124';

  /// Google girişini Console'da açıp AndroidManifest'e callback activity'sini
  /// ekledikten sonra true yap. O zamana kadar buton gizli kalır.
  static const bool googleEnabled = true;
  static const bool appleEnabled = true;
}