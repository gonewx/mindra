# Privacy Policy URLs

**Language / 语言:** 🇺🇸 English | [🇨🇳 中文](privacy_policy_url_configuration_ZH.md)

The privacy policy URLs are fixed in `lib/core/config/app_config_service.dart`. The app does not fetch configuration from the network:

- Chinese interface: `https://mindra.gonewx.com/policy/privacy_policy_zh.md`
- Other languages: `https://mindra.gonewx.com/policy/privacy_policy_en.md`

To change the policy text, update and redeploy the `mindra-site` repository; no app release is needed. Edit the file above and release a new version only when the URLs themselves change.
