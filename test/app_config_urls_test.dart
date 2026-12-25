import 'package:flutter_test/flutter_test.dart';
import 'package:mindra/core/config/app_config_service.dart';

void main() {
  test('隐私政策按语言指向发布站点，未知语言用英文版', () {
    const base = 'https://mindra.gonewx.com/policy/privacy_policy';
    expect(AppConfigService.getPrivacyPolicyUrl('zh_CN'), '${base}_zh.md');
    expect(AppConfigService.getPrivacyPolicyUrl('en_US'), '${base}_en.md');
    expect(AppConfigService.getPrivacyPolicyUrl('fr'), '${base}_en.md');
    expect(AppConfigService.getPrivacyPolicyUrl(), '${base}_en.md');
  });
}
