/// 隐私政策等文档的网址，固定写在应用里，不从网络获取。
class AppConfigService {
  static const String _policyBase = 'https://mindra.gonewx.com/policy';

  /// 隐私政策网址，[locale] 为中文时用中文版，其余用英文版
  static String getPrivacyPolicyUrl([String? locale]) =>
      '$_policyBase/privacy_policy_${_languageOf(locale)}.md';

  static String _languageOf(String? locale) =>
      (locale?.startsWith('zh') ?? false) ? 'zh' : 'en';
}
