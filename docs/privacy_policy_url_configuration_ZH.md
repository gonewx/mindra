# 隐私政策网址

**Language / 语言:** 🇨🇳 中文 | [🇺🇸 English](privacy_policy_url_configuration.md)

隐私政策的网址固定写在 `lib/core/config/app_config_service.dart`，应用不会从网络获取配置：

- 界面语言为中文：`https://mindra.gonewx.com/policy/privacy_policy_zh.md`
- 其他语言：`https://mindra.gonewx.com/policy/privacy_policy_en.md`

修改政策内容时，更新站点仓库 `mindra-site` 并重新部署即可，不用发新版应用。只有更换网址时才需要修改上面的文件并发版。
