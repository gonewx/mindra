# 应用实现全面审查

日期：2026-12-24　基线：`d8e25bc`（v0.5.8）　状态：只做审查，没有改动任何代码

## 结论

主要流程能跑通，但有几处会丢失用户数据，或者让冥想时长这个核心数字出错。建议先修下面几项，再扩大发布范围：

- 导入的素材只存了缓存路径，系统清理缓存后全部失效（第 1 条）。
- 冥想时长记不准：在后台或锁屏时听完、自动切歌、按返回键离开，时长大多会丢；拖动进度又会虚增（第 2、3 条）。
- Android 11 到 12L 上首次播放可能直接崩溃，改一行即可（第 4 条，尚未复现）。
- 删除素材会连带删掉冥想记录，并且不提示（第 5 条）。
- 提醒功能多处失效，界面却显示成功（第 8 条）。

静态分析没有错误或警告，现有 80 个测试全部通过，但这些测试基本不覆盖上面的业务（第 37 条）。

## 证据标记

| 标记 | 含义 |
|---|---|
| 实测 | 在 Android 14 模拟器上运行 v0.5.8 正式包时看到的结果 |
| 脚本复现 | 对未改动的业务代码写测试，得到相同结果 |
| 源码 | 读代码确认，包括插件和系统源码，没有运行 |
| 待真机 | 源码上成立，实际表现还需要真机确认 |

路径相对仓库根目录，行号以基线提交为准。测试时宿主机负载很高，因此本文不引用任何启动或响应耗时。

## 一、最先修：丢数据、崩溃、核心数字出错

> **2026-12-24 更新**：第 1 至 12 条、第 15 条、第 18 至 22 条已修复，第 16 条修复了搜索、分享和每周目标三项。下文描述的是修复前的情况，行号也以修复前的代码为准。

### 1. 导入的素材只存了缓存路径（实测）

导入后，库里记录的是 `…/cache/file_picker/<时间戳>/文件名`。清理缓存后文件消失，素材还在列表里，但再也播不了。

iOS 的问题更多（源码，待真机）：文件选择插件把文件放在临时目录，系统可以随时清空；同名文件还会互相覆盖，先后导入两个 `01.mp3`，两条素材都会播放第二个文件。

- 位置：`lib/features/media/presentation/widgets/add_media_dialog.dart:963`、`:1118`；插件 `file_picker_darwin-1.0.1` 的 `IOSFilePickerHandler.swift:355-362`
- 修法：导入时把文件复制到应用支持目录，用素材 ID 命名，库里存相对路径。启动时把还留在缓存里的旧文件迁移过去。给已失效的素材提供“重新选择文件”。

### 2. 冥想时长记不准（实测）

| 操作 | 实际收听 | 会话记录 |
|---|---|---|
| 听约 100 秒，再拖到 9:49 听完 | 约 100 秒 | 599 秒 |
| 播放 20 秒的素材，开始后按 Home 键，在后台听完 | 20 秒 | 2 秒 |
| 后台自动切到的下一首，完整播完 | 30 秒 | 0 秒 |
| 播放约 12 秒后按返回键离开，继续听到 1:15 | 75 秒 | 11 秒 |

锁屏或切到后台听，是冥想应用的常见用法，恰好最不准。一轮测试结束时，首页目标显示 75%（15 分钟），每日累计是 632 秒，会话表合计只有 312 秒，而“最近会话”三条都显示 0 分钟。

原因：

- 每 5 秒先累加时长，紧接着又用播放位置把它覆盖（`lib/features/player/services/global_player_service.dart:2464-2500`、`lib/features/meditation/data/services/meditation_session_manager.dart:109-124`）。
- 播放位置依赖界面刷新，进后台就停住。回到应用时如果还是同一首，会按播放位置补上；如果已经播完或切歌，就补不回来。后台切到的下一首位置一直是 0，计时被直接跳过。
- 返回键会触发“即将退出”流程并结束会话，但音频服务让声音继续播，之后没有会话可记（`lib/core/services/app_lifecycle_manager.dart:95-109`、`global_player_service.dart:2364-2383`）。
- 首页目标把当前会话算了两遍（`lib/features/home/presentation/widgets/daily_goal_card.dart:85-92`）。
- 每条会话先进位到整分钟再相加，10 次各听 5 秒会显示 11 分钟（`lib/features/meditation/data/services/meditation_statistics_service.dart:63-71`，脚本复现）。
- 用来补差额的“虚拟会话”只覆盖最近 30 天，还会让次数翻倍（`meditation_statistics_service.dart:398-490`，脚本复现）。

同一处代码还有这些问题（脚本复现）：跨午夜或隔天续播，全部记到开始那天；被其他应用打断后仍继续计时；只打开播放页不播放，也会生成一条 0 秒会话。

- 修法：合并成一次改动。每 5 秒直接查询原生播放位置，确实前进了才按经过的时间累加；跨天时切分；定期写库；真正开始播放后才创建会话；返回键不结束会话。做完后删掉虚拟会话和首页的重复相加。

### 3. 已结束的会话可能被改回“未完成”并清零（实测出现一次）

睡眠定时到点时，日志显示会话已完成，时长 43 秒。26 毫秒后，另一次还没写完的保存返回，把旧会话重新放回内存。下次打开其他素材时，这条记录的时长被写成 0。

- 位置：`meditation_session_manager.dart:427`，写库之后无条件执行 `_currentSession = session`。进入后台时又会连续保存多次（`app_lifecycle_manager.dart:70-92`、`global_player_service.dart:2043-2044`），增加了撞上的机会。
- 概率：这次发生在模拟器严重卡顿时，正常手机上的概率未知。
- 修法：写库后，只有仍是同一条会话且尚未结束时才更新内存；保存操作排队执行；去掉重复保存。

### 4. Android 11、12、12L 首次播放可能崩溃（源码，未复现）

代码声明通知折叠时显示下标为 1、2、3 的按钮，但自定义的“收藏”按钮会被插件单独存放，实际只剩下标 0、1、2。Android 13 以下会原样传入下标 3，系统界面取按钮时越界，随后以 “Bad notification” 结束应用。插件和 Android 11、12 的系统源码都支持这个判断。

- 位置：`lib/features/player/services/audio_handler.dart:41`、`:66-76`；`audio_service-0.18.18` 的 `AudioService.java:514-521`、`:643-645`
- 修法：把 `[1, 2, 3]` 改为 `[0, 1, 2]`，并在 API 30 到 32 的设备上播放一次确认。

### 5. 删除素材会删掉它的全部冥想记录（脚本复现）

确认框只说删除素材，没有提到记录。总时长、连续天数和成就都由这些记录计算，会一起倒退。

- 位置：`lib/core/database/database_helper.dart:869-887`；确认文案 `lib/features/media/presentation/pages/media_library_page.dart:951`
- 修法：删除素材时保留会话，会话里本来就存了标题。至少要在确认框里写清楚。

### 6. 文件丢失时没有提示，还显示正在播放（实测）

按下播放后，按钮变成“暂停”，进度停在 0:00，没有声音，也没有错误提示，同时多出一条 0 秒会话。读代码还发现：点“重试”会因为误判为已加载而直接返回；播放列表里有一首坏素材时，“全部循环”过不去。

- 位置：`global_player_service.dart:134-149`、`:918`、`:1520-1538`
- 修法：加载失败时标记为未加载并提示原因；切歌遇到坏素材就跳过并告知用户。

### 7. 关闭“添加素材”对话框后，素材库显示为空（实测）

英文界面停在 All 标签时，点加号再取消，列表就变成 “No Materials”。中文界面选中具体分类时也一样。数据没有丢，重新点一下标签就恢复，但用户会以为素材全没了。

- 位置：`media_library_page.dart:1035-1037`，把显示名称直接当成了查询条件
- 修法：改为调用同文件的 `_refreshMediaList()`。

## 二、功能失效，或者会误导用户

### 8. 提醒功能多处失效

| 问题 | 证据 | 位置 |
|---|---|---|
| 设置页“通知设置”的三个开关不保存，也不影响真正的提醒；默认显示已开启，实际是关闭 | 源码 | `lib/features/settings/presentation/pages/settings_page.dart:18-20`、`:155-260` |
| 新用户第一次设置时改不了星期，点击后报错但界面没反应 | 脚本复现 | `lib/features/meditation/presentation/widgets/reminder_settings_dialog.dart:376-382` |
| 拒绝通知权限后点“去设置”，不会打开系统设置，仍然提示保存成功 | 源码 | `reminder_settings_dialog.dart:593-611` |
| 通知文字始终是英文，两个调用处都没有传入语言环境 | 源码 | `lib/core/services/reminder_scheduler_service.dart:67-82`、`:138`；`reminder_settings_dialog.dart:633` |
| 通知显示的是 Flutter 默认图标 | 源码，已对比图片 | `lib/core/services/notification_service.dart:28`、`:311`、`:346` |
| 系统允许最多晚 1 小时，界面却说“几分钟” | 实测 | `notification_service.dart:261` |
| Linux 上永远不会触发，却提示保存成功 | 源码 | `notification_service.dart:251-268` |

- 修法：设置页直接打开“进度”页里那个真正的提醒设置；打开系统设置并在返回后重新检查权限；按已保存的语言取文案；图标换成已有的 `drawable/ic_notification`。

### 9. 暂停时点“下一首”，约 1.3 秒后自己开始播放（实测）

切歌后有一段“自动修复”，发现进度没有前进就强制播放，不管用户是不是正处于暂停状态。

- 位置：`global_player_service.dart:1500-1519`
- 修法：删除这段，或限定为“本来就该播放，而且用户没有暂停”。

### 10. 视频只有声音，没有画面（实测）

可以导入 mp4、mov 等格式，但播放一律走音频播放器，页面只显示默认封面。`video_player` 只写在依赖里，没有被使用。

- 位置：`global_player_service.dart:1187-1231`、`add_media_dialog.dart:939-945`
- 修法：接入视频画面，或者去掉视频格式和相关宣传。
- 实际做法：不再接受视频，README 和官网文案已同步修改。已导入的视频保留，仍可播放声音。

### 11. 暂停后仍占用唤醒锁和前台服务（实测）

暂停 25 秒后，系统里仍有应用的唤醒锁，前台服务也没有退出。睡前听完或定时停止后，可能整夜耗电。

- 位置：`lib/main.dart:47` 的 `androidStopForegroundOnPause: false`
- 修法：播完、定时停止或长时间暂停后释放服务。直接改成 true 会受 Android 12 以后的后台启动限制，需要实测。

### 12. 导航问题（实测）

- 在播放页按安卓返回键，直接退到桌面，而不是回到上一页。全应用都用 `context.go` 跳转，没有返回栈。
- 在隐私政策页点底部“首页”没有反应，因为该页被当成了首页（`lib/core/router/app_router.dart:175-187`、`:211-214`）。

### 13. 来电、拔耳机和 iOS 锁屏控件（源码，待真机）

- 来电或其他应用抢占声音后，界面和统计仍显示播放中，因为原生层暂停时不会通知 Dart。
- 安卓上拔掉耳机会继续外放，全部代码都没有处理这个系统广播。
- iOS 音频会话把 `defaultToSpeaker` 配给了 `playback`，插件自带的断言注明这个组合无效。之后音效播放器又把会话改成与其他应用混音，锁屏控件可能因此不显示（`lib/features/player/services/audio_focus_manager.dart:27-33`、`lib/core/audio/audio_player.dart:80-83`）。
- 修法：引入 `audio_session` 统一处理中断和拔耳机，并去掉 `defaultToSpeaker`。

### 14. 没有可用的备份（源码，脚本复现）

`createBackup` 从来没有被调用，所以恢复时一定找不到备份。安卓默认会删除损坏的数据库并新建空库，用户看到的就是全部清空。

- 位置：`database_helper.dart:570-648`、`lib/main.dart:181-189`
- 修法：定期备份并保留几份；发现损坏时先留存原文件；另外提供手动导出和导入。

### 15. 在播放器里点收藏，会把刚改的标题和分类改回去（脚本复现）

收藏时用内存里的旧数据覆盖了整行记录。

- 位置：`global_player_service.dart:1953-1961`
- 修法：只更新收藏这一列。

### 16. 有入口但没有接通的功能（源码）

| 入口 | 现状 | 位置 |
|---|---|---|
| 素材库搜索框 | 输入没有反应，代码里只有 TODO | `media_library_page.dart:346-348` |
| 播放页“分享” | 提示已复制，实际没有复制 | `lib/features/player/presentation/pages/player_page.dart:753-757` |
| 首页“开始冥想” | 只跳转，不播放 | `lib/features/home/presentation/widgets/quick_actions_grid.dart:20` |
| 收藏 | 能收藏，但没有地方查看收藏列表 | `lib/features/media/presentation/bloc/media_bloc.dart` 的 `LoadFavoriteMediaItems` 从未触发 |
| 封面链接 | 添加时填写的内容被丢弃 | `add_media_dialog.dart:1130-1145` |
| 音效多选 | 可以选多个，只有一个生效 | `lib/features/player/services/sound_effects_player.dart:200-208` |
| 卡片间距 | 提示保存成功，界面不变 | `settings_page.dart:356-447` |
| 每周目标 | 能设置，没有地方显示进度 | `lib/features/meditation/presentation/widgets/goal_settings_dialog.dart:253-283` |

> **2026-12-24 更新**：素材库搜索框、播放页“分享”、每周目标三项已接通，其余五项未处理。

### 17. 网络素材（源码）

- 添加时只检查是否为空。`http://` 链接会被系统拦截，YouTube 页面会被当成音频直链，漏写 `https://` 会被当成本地文件（`add_media_dialog.dart:1082`、`:1116-1123`）。
- 链接失效后不能修改，只能删除重加，而删除又会丢失记录（第 5 条）。
- 拖动进度后一直显示加载中（`audio_player.dart:381-384`）。
- 安卓播放中途断网会被当成“播放完成”。
- 修法：保存前校验协议并试加载，允许编辑链接，单独处理播放错误。

## 三、发布、合规与流水线

### 18. GitHub 发布的 APK 无法覆盖升级（源码）

没有配置签名密钥时会使用 debug 签名，而 GitHub 每次都是新机器，每次签名都不同，用户只能卸载重装，本地记录随之丢失。配置了密钥也会失败，因为文件写在 `android/`，签名配置却到 `android/app/` 下查找。

- 位置：`.github/workflows/release.yml:119-134`
- 修法：改为 `storeFile=../release-keystore.jks`；缺少密钥时直接让构建失败。

### 19. Linux AppImage 没有带上 SQLite（源码）

当前版本的 sqlite3 只会打开系统的 `libsqlite3.so`，在 Debian 和 Ubuntu 上这个文件属于开发包，普通用户没有，数据库会打不开。发布说明却写着“自包含无依赖”。

- 位置：`scripts/create_appimage.sh`、`release.yml:256-261`
- 修法：把 sqlite3 升到自带 SQLite 的 3.x，再到没有安装开发包的系统上实测。
- 实际做法：没有升级 sqlite3，因为 3.x 构建时要联网下载，离线的 iOS 编译机会失败。改为打包脚本把系统的 SQLite 一起放进 AppImage。

### 20. 声明了用不到的权限（源码）

应用没有录音功能，却声明了安卓录音权限和 iOS 麦克风用途说明。存储、忽略电池优化、华为角标权限也没有用到。这些都会增加商店审核被追问的风险。

- 位置：`android/app/src/main/AndroidManifest.xml:3-35`、`ios/Runner/Info.plist:33-34`
- 修法：全部删除。iOS 还要按 `audio_session` 的说明设置 `AUDIO_SESSION_MICROPHONE=0`。

### 21. 隐私政策与实际不符（源码）

以站点仓库的本地副本为准，没有比对线上页面。

- 政策说可以在应用设置里清除所有数据、删除单条冥想记录，应用里都没有。
- 政策说数据只存在本地，但安卓系统备份默认开启，数据库可能备份到用户的 Google 账号。
- 应用每次启动都会请求 GitHub，政策没有提到。
- 修法：增加“清除所有数据”和“删除记录”入口，关闭系统备份或在政策里写明。现有的 `clearAllData` 不能直接用：按表结构看，有冥想记录时会因外键约束报错。
- 实际做法：两个入口都已增加；系统备份保留，在政策里写明。政策正文在站点仓库，要和新版本一起上线。第 22 条的远程配置随后已删除，政策里对应的一句也已去掉。

### 22. 远程配置的地址需要确认归属（实测返回 404）

启动时会请求 `mindra-app/mindra` 这个 GitHub 仓库里的配置，而你们的仓库不在这个账号下。目前文件不存在，解析代码也必然报错，所以没有影响。以后如果有人修好解析，控制该账号的人就能改写应用里的政策链接。

- 位置：`lib/core/config/app_config_service.dart:28-29`
- 修法：删除远程配置，或者换成自己的域名。
- 实际做法：已删除，政策网址固定写在应用里。

### 23. 质量门禁没有起作用（源码，脚本逻辑已复现）

- 提交钩子在测试失败时只警告、照样放行，还会把所有改动过的 dart 文件自动加入提交（`.git/hooks/pre-commit:61-70`、`:110-118`）。
- 覆盖率要求 80%，但没有安装 lcov，取到空值后仍打印“达标”（`.github/workflows/code_quality.yml:90-106`）。
- 推送标签就直接发布，不跑测试；安卓和 Linux 只要有一个成功就会发布（`release.yml:204`、`:220`）。

### 24. 发布脚本会误报或中断（源码）

- 上传 Google Play 失败时，脚本仍显示“发布流程完成”，调用方也报“发布成功”（`scripts/release_android.sh:364-381`、`scripts/quick_deploy.sh:291-292`）。
- `set -e` 下从 0 开始的 `((x++))` 会让脚本中断：安卓签名校验成功后退出，升级小版本号时也会退出（`scripts/build_android.sh:236`、`scripts/version_manager.sh:244-256`）。

### 25. 安卓发布凭据会同步到 iOS 编译机（源码）

同步脚本没有排除签名密钥、密钥配置和 Play 上传账号这三个文件。

- 位置：`scripts/ios_sync.sh:79-97`
- 修法：加入排除列表，并手动删除编译机上已有的副本。

### 26. GitHub 构建环境即将停用（已查公告）

16 处使用 ubuntu-22.04，该环境将在 2027-04-17 停用，3 月下旬起会有故意让任务失败的演练。部分 action 仍是 v4，依赖的 Node 20 已在 2026-09 移除，能否正常运行没有验证。建议换到 ubuntu-24.04 并升级 action。

来源：<https://github.com/actions/runner-images/issues/14254>、<https://github.blog/changelog/2026-09-24-node-20-is-no-longer-available-in-github-actions/>

### 27. 同一个版本有四种号码（源码）

| 位置 | 版本 |
|---|---|
| git 标签 | v0.5.8 |
| Google Play | 1.0.0 (8) |
| TestFlight | 1.0.0 (3) |
| 应用内“关于” | 写死 1.0.0（`settings_page.dart:547`） |

建议以标签为唯一来源，构建时传入，应用内动态读取。

### 28. 安装包偏大，正式版日志过多

- APK 92.7 MB。代码压缩被关闭（`android/app/build.gradle.kts:70-71`），GitHub 只提供包含全部架构的包，四个音效占 21 MB。开启压缩前要先修 `res/raw/keep.xml`，它多了一个结束标签。
- 代码里有 859 处 `debugPrint`，正式版仍全部输出，包括文件路径和素材标题（实测）。建议在正式版关闭。

## 四、体验、本地化与无障碍

### 29. 默认深色主题文字看不清（已计算对比度）

主色在卡片底色上的对比度只有 2.30:1，标准要求 4.5:1，影响卡片标题、选中的底栏文字和操作提示条。换成 `#93A2F0` 可达到 4.95:1。位置：`lib/core/theme/app_theme.dart:156-163`。

### 30. 英文界面里还有约 50 处中文（部分实测）

例如“切换到列表视图以使用拖动排序”、删除确认框、批量删除、提醒说明和通知渠道名。集中在 `media_library_page.dart`、`media_bloc.dart`、`player_page.dart:95-112` 和 `audio_handler.dart`。

### 31. 播放器对读屏用户不可用（实测）

播放、上一首、下一首、定时、收藏和进度条都没有名称，读屏软件无法说明用途。需要补上本地化的提示文字和滑块语义。

### 32. 字号调大后文字被切（脚本复现，360dp 宽度）

首页快捷按钮在 1.3 倍字号时只剩上半截，进度页图表从 1.1 倍起溢出。原因是高度写死，例如 `quick_actions_grid.dart:72`。

### 33. iOS 显示问题（源码）

状态栏从启动起一直隐藏，没有恢复。iPhone 允许横屏，但没有做横屏布局。位置：`ios/Runner/Info.plist:68-84`。

### 34. 播放时刷新过于频繁（源码）

播放位置每帧都触发整页重建；每次加载网络音频还会多出一个不会取消的定时器。建议改成每秒几次，这也能顺带解决后台位置不更新的问题。位置：`global_player_service.dart:380-403`、`audio_player.dart:266-282`。

## 五、工程质量

### 35. 播放器代码需要拆分

`global_player_service.dart` 有 2556 行，存在大段重复和永远不会执行的分支，例如 `:484-495`、`:546-579`。建议先补测试再拆，不要先拆。

### 36. 约 5500 行死代码，占 `lib/` 的 19%

- 12 个文件在应用里完全用不到：增强版历史页及其统计服务、完整性检查、四个首页旧卡片、三个数据库调试文件、`config_manager.dart`、`sound_effect.dart`。
- `DatabaseManager` 只注册、从未使用。不要启用它：校验失败时会删除主库（`lib/core/database/database_manager.dart:159-188`）。
- 14 个依赖没有任何引用：cupertino_icons、sqflite_common_ffi_web、path_provider、video_player、youtube_explode_dart、intl、injectable、hydrated_bloc、cached_network_image、shimmer、web、url_launcher、injectable_generator、build_runner。如果决定实现视频画面或本地文件复制，video_player 和 path_provider 要保留。

### 37. 测试基本不保护核心业务

行覆盖率约 8%。故意改坏播放、升级、备份、提醒和素材增删等 48 处关键函数后，测试结果没有任何变化。一些测试没有断言，或者只验证自己写的公式。建议先补这四块：会话计时、播放状态切换、素材导入与删除、提醒排程。

### 38. 文档与实际不符

- README 写了视频播放、YouTube 导入和“完整测试套件”，都不属实，还链接到不存在的 LICENSE。
- `docs/app_store_release_guide_ZH.md` 宣称有内容库和引导冥想，应用里没有。
- 上级目录 `CLAUDE.md` 列出的 `core/dependencies.dart` 和 `core/navigation/` 不存在。
- `web/` 下的旧隐私政策与正式政策相反，发布网页版时会一起公开。

## 六、较小的问题

> **2026-12-24 更新**：“睡眠定时到点后按钮一直显示为开启”“划掉应用后续播位置变成 0”“取消全部星期后变成每周一提醒”三项已修复。新发现一项：提醒按 UTC 时间每周重复，夏令时切换或换时区后会偏移，重新打开应用才会校正（`lib/core/services/notification_service.dart`）；中国不实行夏令时，境内使用不受影响。

| 问题 | 证据 | 位置 |
|---|---|---|
| 睡眠定时到点后，按钮一直显示为开启 | 实测 | `global_player_service.dart:91`、`:1985-2009` |
| 每次加载素材，通知栏封面都会报错 | 实测 | `audio_handler.dart:92-94` |
| 从最近任务划掉应用后，续播位置变成 0 | 源码 | `global_player_service.dart:1054-1057` |
| 后台“全部循环”时，较长曲目的结尾会被切掉约 2 秒 | 源码 | `global_player_service.dart:2287-2300` |
| 锁屏进度条不能拖动 | 源码 | `audio_handler.dart:34-40` |
| 音效循环有明显空白 | 脚本复现 | `assets/audio/effects/` |
| 连续天数中断后，已获得的成就会消失 | 脚本复现 | `meditation_statistics_service.dart:276-287` |
| 跨时区或夏令时切换后，日期算错 | 脚本复现 | `meditation_statistics_service.dart:136`、`:407` |
| 取消全部星期后保存，重启变成每周一提醒 | 脚本复现 | `lib/features/goals/domain/entities/user_goal.dart:152-167` |
| 在分类下拖动排序，会打乱“全部”的顺序 | 脚本复现 | `lib/features/media/data/datasources/media_local_datasource.dart:322-357` |
| 编辑后列表变成全部，标签仍高亮原分类 | 脚本复现 | `lib/features/media/presentation/bloc/media_bloc.dart:210-223` |
| 删除正在播放的素材后，会冒出一条无法播放的同名素材 | 脚本复现 | `meditation_session_manager.dart:372-407` |
| `1.深呼吸.mp3` 的标题被截成 `1`；编辑时清空描述无效 | 源码 | `add_media_dialog.dart:950`、`:1196-1206` |
| v0.1、v0.2 导入的素材在分类下查不到 | 脚本复现 | `database_helper.dart:395-462` |
| 数据库超过 100 MB 时，静默删除 30 天前的记录 | 脚本复现 | `lib/core/database/database_health_checker.dart:425-440` |
| 缺表时“修复”没有做任何事，却报告成功 | 脚本复现 | `database_health_checker.dart:368-374` |
| 网页版素材库基本不可用 | 源码 | `lib/core/database/web_storage_helper.dart` |
| `flutter_markdown` 已停止维护，多个依赖落后数个大版本 | 源码 | `pubspec.yaml` |

## 七、建议的修复顺序

1. **改动小、收益大：** 第 4、7、9 条，各改几行。
2. **数据安全：** 第 1、5、6、14 条。第 1 条要包含旧数据迁移。
3. **计时重做：** 第 2、3 条。先为会话计时补测试，再合并修改。
4. **提醒和后台播放：** 第 8、11、12、13 条。
5. **下次发版前：** 第 18 到 25 条，其中 20、21 影响商店审核。
6. **其余：** 半成品入口、本地化、无障碍、死代码和文档。

## 八、需要你确认的事

- ~~`mindra-app` 这个 GitHub 账号是不是你们的（第 22 条）。~~ 远程配置已删除，不必再确认。
- ~~视频是要做画面，还是去掉（第 10 条）。~~ 已去掉。
- 搜索、分享、每周目标等入口，是接通还是先隐藏（第 16 条）。
- Play 控制台的“前台服务用途”和“健康应用声明”是否已填写，发布指南里没有提到。
- 商店截图里出现的第三方课程名称是否有授权。

## 九、没有验证的部分和已排除的说法

没有验证：

- iOS 真机、安卓真机、Android 11 到 12L。本机只有 API 34 到 36 的模拟器镜像。
- 已连接的手机可能有真实数据，没有动它。
- 网页版、Windows 和 macOS 没有运行；两家商店的后台状态、CI 运行记录和线上政策页面没有查看。

查过后排除：

- “睡眠定时停不下来”：实测一次可以正常停止，期间还自动切了两首。读代码发现 iOS 单曲循环锁屏后可能漏停，需要真机确认。
- “旧数据库升级后缺少索引”：v0.1.0 建库时就有这三个索引，不成立。
- 测试中多次出现的“应用无响应”：当时整个模拟器都卡住，应用主线程是空闲的，与应用无关。

检查过没有发现问题：目标系统版本、16 KB 页对齐、iOS 隐私清单、密钥未进入 git 历史、中英文文案键一一对应、安卓提醒的权限与接收器声明。
