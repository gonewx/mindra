import 'package:flutter/material.dart';

class AppLocalizations {
  static const _localizedValues = <String, Map<String, String>>{
    'en': {
      'library_sort_mode': 'Sort mode',
      'library_exit_sort_mode': 'Exit sort mode',
      'library_batch_delete': 'Batch delete',
      'library_selected_items': '{count} selected',
      'library_drag_sort_title': 'Drag to reorder',
      'library_drag_sort_hint': 'Long press and drag an item to move it',
      'library_switch_to_list_hint':
          'Switch to list view to reorder by dragging',
      'library_item_error': 'This item could not be displayed',
      'category_unknown': 'Unknown category',
      'media_untitled': 'Untitled',
      'library_edit_failed': 'Could not edit this item: {error}',
      'library_deleted': 'Deleted "{title}"',
      'library_delete_failed': 'Could not delete: {error}',
      'library_add_dialog_failed':
          'Could not open the add media dialog: {error}',
      'library_play_failed': 'Could not play this item: {error}',
      'library_order_updated': 'Order updated',
      'library_order_failed': 'Could not save the order: {error}',
      'media_error_load': 'Could not load media: {error}',
      'media_error_add': 'Could not add media: {error}',
      'media_error_update': 'Could not update media: {error}',
      'media_error_favorite': 'Could not change favorite: {error}',
      'media_error_store': 'Could not save the media file: {error}',
      'error_invalid_input': 'Invalid input: {error}',
      'error_invalid_format': 'Invalid data format: {error}',
      'error_database': 'Database error. Please try again later.',
      'error_network':
          'Network connection failed. Check your network settings.',
      'error_permission': 'Permission denied. Check the app permissions.',
      'error_storage': 'Not enough storage, or the file could not be accessed.',
      'player_audio_init_failed':
          'The audio player could not start. Please try again.',
      'player_media_load_failed':
          'Could not load the media file. Check that it still exists.',
      'action_retry': 'Retry',
      'player_no_media': 'No media selected',
      'notification_favorite': 'Favorite',
      'notification_unfavorite': 'Remove from favorites',
      'notification_artist': 'Mindfulness Meditation',
      'playback_channel_name': 'Mindra meditation playback',
      'database_lost':
          'The data file was damaged and there was no backup to restore, so Mindra started with an empty library. The damaged file has been kept.',
      'database_restored':
          'The data file was damaged or missing. It has been restored from the backup made on {date}. Later changes may be missing.',
      'personal_center': 'Personal Center',
      'meditator': 'Meditator',
      'meditated_times': 'Meditated {count} times',
      'personalization_settings': 'Personalization Settings',
      'theme_settings': 'Theme Settings',
      'language_settings': 'Language Settings',
      'notification_settings': 'Notification Settings',
      'card_spacing': 'Card Spacing',
      'card_padding': 'Card Padding',
      'app_settings': 'App Settings',
      'privacy_settings': 'Privacy Settings',
      'storage_management': 'Storage Management',
      'data_management': 'Data Management',
      'manage_media_library': 'Manage Media Library',
      'refresh_list': 'Refresh List',
      'delete_selected': 'Delete Selected',
      'select_all': 'Select All',
      'close': 'Close',
      'no_media_items': 'No media items found',
      'confirm_delete': 'Confirm Delete',
      'delete': 'Delete',
      'selected_count': '{selected} of {total} selected',
      'delete_confirm_message':
          'Are you sure you want to delete {count} item(s)? This action cannot be undone. Your meditation records will be kept.',
      'delete_media_confirm_message':
          'Are you sure you want to delete "{title}"? This action cannot be undone. Your meditation records will be kept.',
      'recent_sessions_media_deleted':
          'This material has been deleted. The meditation record is kept.',
      'media_file_missing':
          'The file for "{title}" is missing. Edit it in the media library to choose the file again.',
      'media_load_failed':
          'Could not play "{title}". Check the file or your network connection and try again.',
      'dialog_file_missing_hint':
          'The original file is missing. Choose the file again to restore playback.',
      'delete_success_message': 'Successfully deleted {count} item(s)',
      'clear_all_data': 'Clear All Data',
      'clear_all_data_message':
          'This permanently deletes everything Mindra has saved on this device: meditation records and statistics, the media library and imported files, goals, reminders and settings.',
      'clear_all_data_desktop_note':
          'Your original media files are not deleted.',
      'clear_all_data_acknowledge': 'I understand this cannot be undone',
      'clear_all_data_success': 'All data has been cleared',
      'clear_all_data_failed':
          'Some data could not be cleared. Please try again.',
      'session_records': 'Meditation Records',
      'session_records_view_all': 'View all',
      'session_records_empty': 'No meditation records yet',
      'session_records_load_failed': 'Could not load the records',
      'session_records_delete_message':
          'Delete this record of "{title}"? Its time is removed from your statistics. This action cannot be undone.',
      'session_records_delete_failed':
          'Could not delete the record. Please try again.',
      'about': 'About',
      'about_app': 'About App',
      'select_theme': 'Select Theme',
      'select_language': 'Select Language',
      'simplified_chinese': 'Simplified Chinese',
      'english': 'English',
      'cancel': 'Cancel',
      'confirm': 'Confirm',
      'adjust_card_spacing': 'Adjust Card Spacing',
      'current_spacing': 'Current spacing: {value}px',
      'compact_8px': 'Compact (8px)',
      'loose_32px': 'Loose (32px)',
      'card_spacing_set': 'Card spacing set to {value}px',
      'adjust_card_padding': 'Adjust Card Padding',
      'current_padding': 'Current padding: {value}px',
      'compact_12px': 'Compact (12px)',
      'card_padding_set': 'Card padding set to {value}px',
      'coming_soon': 'Coming Soon',
      'coming_soon_desc': 'This feature is under development, stay tuned.',
      'got_it': 'Got It',
      'home': 'Home',
      'media_library': 'Media Library',
      'play': 'Play',
      'progress': 'Progress',
      'profile': 'Profile',
      'page_not_found': 'Page Not Found',
      'page_not_found_desc': 'Please check the link or return to home',
      'back_to_home': 'Back to Home',
      'good_morning': 'Good Morning!',
      'good_afternoon': 'Good Afternoon!',
      'good_evening': 'Good Evening!',
      'ready_to_start_meditation':
          'Ready to start today\'s meditation journey?',
      'recent_sessions': 'Recent Sessions',
      // Player
      'player_initialization_failed': 'Player initialization failed: {error}',
      'player_now_playing': 'Now Playing',
      'player_no_material_selected': 'No Material Selected',
      'player_select_material_message':
          'Please select a material from the media library first',
      'player_shuffle_enabled': 'Shuffle enabled',
      'player_shuffle_disabled': 'Shuffle disabled',
      'player_repeat_mode': 'Repeat mode: {mode}',
      'player_reload_media_data':
          'Reload media data to get updated information',
      // Categories
      'category_meditation': 'Meditation',
      'category_mindfulness': 'Mindfulness',
      'category_bedtime': 'Bedtime',
      'category_sleep': 'Sleep',
      'category_focus': 'Focus',
      'category_study': 'Study',
      'category_relax': 'Relax',
      'category_soothing': 'Soothing',
      'category_nature': 'Nature',
      'category_environment': 'Environment',
      'category_breathing': 'Breathing',
      // Meditation
      'meditation_completed': 'Meditation Completed',
      'meditation_congratulations':
          'Congratulations! You have completed this meditation practice.',
      'meditation_practice_duration': 'Practice duration: {minutes} minutes',
      // Navigation
      'navigation_view_progress': 'View Progress',
      'navigation_go_to_media_library': 'Go to Media Library',
      // Actions
      'action_complete': 'Complete',
      'action_edit': 'Edit',
      'action_share': 'Share',
      'action_download': 'Download',
      'action_add_to_playlist': 'Add to Playlist',
      'action_report': 'Report',
      'action_cancel': 'Cancel',
      'action_create': 'Create',
      'action_confirm': 'Confirm',
      'action_save': 'Save',
      'action_more_options': 'More Options',
      'action_go_to_settings': 'Go to Settings',
      // Favorites
      'favorites_added': 'Added to favorites',
      'favorites_removed': 'Removed from favorites',
      // Playlist
      'playlist_my_favorites': 'My Favorites',
      'playlist_mindfulness_practice': 'Mindfulness Practice',
      'playlist_sleep_album': 'Sleep Album',
      'playlist_create_new': 'Create New Playlist',
      'playlist_create_playlist': 'Create Playlist',
      'playlist_name_label': 'Playlist Name',
      'playlist_name_hint': 'Enter playlist name',
      'playlist_added_to_playlist': 'Added "{title}" to "{playlist}"',
      'playlist_add_media_message': 'Add "{title}" to:',
      // Download
      'download_confirm_message': 'Download "{title}" to local storage?',
      'download_warning':
          'Note: This feature requires internet connection and will consume storage space.',
      'download_start': 'Start Download',
      'download_downloading': 'Downloading "{title}"...',
      'download_completed': 'Download completed: {title}',
      // Share
      'share_listening_to': 'Listening to: {title}',
      'share_category': 'Category: {category}',
      'share_description': 'Description: {description}',
      'share_app_signature': 'From Mindra Meditation App',
      'share_copied_to_clipboard': 'Share content copied to clipboard',
      'share_copy_failed': 'Could not copy the share content',
      // Timer
      'timer_settings': 'Timer Settings',
      'timer_minutes_after': '{minutes} minutes later',
      'timer_set_message': 'Set {minutes} minutes timer stop',
      'timer_cancel': 'Cancel Timer',
      'timer_cancelled': 'Timer stop cancelled',
      // Sound Effects
      'sound_effects_settings': 'Sound Effects Settings',
      'sound_effects_rain': 'Rain',
      'sound_effects_ocean': 'Ocean',
      'sound_effects_wind_chimes': 'Wind Chimes',
      'sound_effects_birds': 'Birds',
      'sound_effects_loading': 'Loading sound effects...',
      'sound_effects_background_title': 'Background Sound Effects',
      'sound_effects_background_description':
          'Soft background effects that won\'t interfere with main audio',
      'sound_effects_volume_control': 'Volume Control',
      'sound_effects_master_volume': 'Overall',
      'sound_effects_settings_saved': 'Background sound effects settings saved',
      'sound_effects_builtin_config': 'Built-in effect configuration',
      // Repeat Mode
      'repeat_mode_off': 'Off',
      'repeat_mode_all': 'Repeat All',
      'repeat_mode_one': 'Repeat One',
      // Audio Focus
      'audio_focus_manager_description':
          'Audio focus manager - coordinates main audio and background effects playback',
      // Progress
      'progress_my_progress': 'My Progress',
      'progress_settings': 'Progress Settings',
      // Stats
      'stats_consecutive_days': 'Consecutive Days',
      'stats_weekly_duration': 'Weekly Duration',
      'stats_total_sessions': 'Total Sessions',
      'stats_weekly_meditation_duration': 'Weekly Meditation Duration',
      'stats_days_format': '{days} days',
      'stats_minutes_format': '{minutes} minutes',
      'stats_times_format': '{times} times',
      // Achievements
      'achievements_title': 'Achievement Badges',
      'achievements_first_meditation_title': 'First Timer',
      'achievements_first_meditation_description':
          'Complete your first meditation session',
      'achievements_week_streak_title': '7-Day Streak',
      'achievements_week_streak_description': 'Meditate for 7 consecutive days',
      'achievements_focus_master_title': 'Focus Expert',
      'achievements_focus_master_description':
          'Complete 30+ minute meditation sessions',
      'achievements_meditation_expert_title': 'Master Meditator',
      'achievements_meditation_expert_description':
          'Accumulate 10 hours of meditation time',
      'achievements_consistency_champion_title': 'Consistent Soul',
      'achievements_consistency_champion_description':
          'Meditate for 30 consecutive days',
      'achievements_variety_seeker_title': 'Explorer',
      'achievements_variety_seeker_description':
          'Try 5 different meditation types',
      // History
      'history_meditation_history': 'Meditation History',
      // Weekdays
      'weekdays_monday': 'Mon',
      'weekdays_tuesday': 'Tue',
      'weekdays_wednesday': 'Wed',
      'weekdays_thursday': 'Thu',
      'weekdays_friday': 'Fri',
      'weekdays_saturday': 'Sat',
      'weekdays_sunday': 'Sun',
      // Calendar
      'calendar_sunday': 'Sun',
      'calendar_monday': 'Mon',
      'calendar_tuesday': 'Tue',
      'calendar_wednesday': 'Wed',
      'calendar_thursday': 'Thu',
      'calendar_friday': 'Fri',
      'calendar_saturday': 'Sat',
      // Goals
      'goals_set_goals': 'Set Goals',
      'goals_adjust_daily_goal': 'Adjust daily meditation goals',
      'goals_settings_title': 'Goal Settings',
      'goals_daily_goal': 'Daily Goal',
      'goals_weekly_goal': 'Weekly Goal',
      'goals_weekly_progress': '{done} of {goal} sessions this week',
      'goals_default_daily': '20 minutes',
      'goals_default_weekly': '7 times',
      'goals_select_label': 'Select {label}',
      'goals_invalid_format': 'Goal setting format is incorrect',
      'goals_settings_saved': 'Goal settings saved',
      'goals_save_failed': 'Save failed: {error}',
      // Reminders
      'reminders_settings': 'Reminder Settings',
      'reminders_set_reminder_time': 'Set meditation reminder time',
      'reminders_settings_title': 'Reminder Settings',
      'reminders_time': 'Reminder Time',
      'reminders_date': 'Reminder Date',
      'reminders_method': 'Reminder Method',
      'reminders_enable': 'Enable Reminders',
      'reminders_enable_description': 'Daily timed reminders for meditation',
      'reminders_time_label': 'Reminder Time',
      'reminders_select_time': 'Select Time',
      'reminders_select_dates': 'Select Reminder Dates',
      'reminders_method_label': 'Reminder Method',
      'reminders_sound': 'Sound Reminder',
      'reminders_sound_description': 'Play reminder sound',
      'reminders_vibration': 'Vibration Reminder',
      'reminders_vibration_description': 'Device vibration reminder',
      'reminders_settings_saved': 'Reminder settings saved',
      'reminders_disabled': 'Reminders disabled',
      'reminders_delay_note':
          'To save battery, the system may delay reminders by up to about an hour.',
      'reminders_permission_missing':
          'Notifications are turned off for this app, so reminders will not appear. Allow notifications in system settings, then save again.',
      'reminders_unsupported': 'Reminders are not available on this platform.',
      'reminders_select_one_day': 'Select at least one day.',
      'reminder_channel_name': 'Meditation reminders',
      'reminder_channel_description': 'Scheduled reminders to meditate',
      'reminders_save_failed': 'Save failed: {error}',
      // Permissions
      'permissions_title': 'Permissions Required',
      'permissions_description':
          'Meditation reminders need notification permission. Please allow notifications for Mindra in system settings.',
      // Session Types
      'session_types_meditation': 'Meditation',
      'session_types_breathing': 'Breathing',
      'session_types_sleep': 'Sleep',
      'session_types_focus': 'Focus',
      'session_types_relaxation': 'Relaxation',
      // Reminder Notifications
      'reminder_notification_title': 'Meditation Time!',
      'reminder_notification_body':
          'Time to start your {goal} meditation and let your mind relax.',
      'test_notification_title': 'Test Notification',
      'test_notification_body':
          'This is a test notification to verify that the reminder function works properly.',
      // Session Categories
      'session_categories_breathing_practice': 'Breathing Practice',
      'session_categories_sleep_guidance': 'Sleep Guidance',
      'session_categories_focus_training': 'Focus Training',
      'session_categories_relaxation_meditation': 'Relaxation Meditation',
      // Layout
      'layout_title_center_placeholder': 'Placeholder to keep title centered',
      'layout_reduce_spacing': 'Reduce spacing',
      // Daily Goal
      'daily_goal_title': 'Daily Goal',
      'daily_goal_meditation_suffix': ' meditation',
      'daily_goal_default': '20 minutes',
      // Dialog
      'dialog_add_media_title': 'Add Meditation Material',
      'dialog_edit_media_title': 'Edit Media Information',
      'dialog_add_method': 'Add Method',
      'dialog_local_import': 'Local Import',
      'dialog_network_link': 'Network Link',
      'dialog_select_file': 'Select File',
      'dialog_file_selected': 'File Selected',
      'dialog_media_link': 'Media Link',
      'dialog_media_link_hint': 'Enter a direct audio link',
      'dialog_checking_link': 'Checking link...',
      'dialog_link_invalid':
          'This link is not valid. It should look like https://example.com/audio.mp3',
      'dialog_link_unplayable':
          'This link cannot be played. Use a direct audio link and check your network.',
      'dialog_link_needs_https':
          'This http link cannot be played. Try a link that starts with https://',
      'dialog_cover_invalid': 'The cover image link is not valid',
      'dialog_video_not_supported':
          'Video is not supported. Please choose an audio file or link.',
      'dialog_title': 'Title',
      'dialog_title_hint': 'Enter material title',
      'dialog_duration': 'Duration',
      'dialog_duration_hint': 'Enter duration (seconds)',
      'dialog_duration_loading': 'Getting duration...',
      'dialog_category': 'Category',
      'dialog_description': 'Description',
      'dialog_description_hint': 'Enter description',
      'dialog_thumbnail': 'Thumbnail',
      'dialog_thumbnail_hint': 'Enter thumbnail image link (optional)',
      'dialog_update': 'Update',
      'dialog_save': 'Save',
      'dialog_file_selected_success': 'File selected: {fileName}',
      'dialog_file_selection_failed': 'File selection failed: {error}',
      'dialog_title_required': 'Please enter title',
      'dialog_file_required': 'Please select file',
      'dialog_url_required': 'Please enter media link',
      'dialog_duration_invalid': 'Please enter valid duration (seconds)',
      'dialog_material_added': 'Material added successfully',
      'dialog_media_updated': 'Media information updated successfully',
      // Quick Actions
      'quick_action_start_meditation': 'Start Meditation',
      'quick_action_browse_media': 'Browse Media',
      'quick_action_view_progress': 'View Progress',
      'quick_action_timed_meditation': 'Timed Meditation',
      // Timer Dialog
      'timer_dialog_title': 'Timed Meditation',
      'timer_dialog_subtitle': 'Select meditation duration',
      'timer_option_5min': '5 min',
      'timer_option_10min': '10 min',
      'timer_option_15min': '15 min',
      'timer_option_20min': '20 min',
      'timer_option_30min': '30 min',
      'timer_option_45min': '45 min',
      'timer_option_60min': '60 min',
      // Goal Options
      'goal_option_3_times': '3 times',
      'goal_option_5_times': '5 times',
      'goal_option_7_times': '7 times',
      'goal_option_10_times': '10 times',
      'goal_option_14_times': '14 times',
      // Recent Sessions
      'recent_sessions_title': 'Recent Sessions',
      'recent_sessions_view_all': 'View All',
      'recent_session_morning': 'Morning Meditation',
      'recent_session_relaxation': 'Relaxation Practice',
      'recent_session_bedtime': 'Bedtime Meditation',
      'recent_session_today': 'Today',
      'recent_session_yesterday': 'Yesterday',
      'recent_session_days_ago': '{days} days ago',
      // Recommended Content
      'recommended_morning_meditation': 'Morning Mindfulness',
      'recommended_deep_sleep': 'Deep Sleep Guide',
      'recommended_work_stress': 'Work Stress Relief',
      'recommended_nature_sounds': 'Nature Forest Sounds',
      'recommended_category_focus': 'Focus',
      'recommended_category_bedtime': 'Bedtime',
      'recommended_category_relax': 'Relax',
      'recommended_category_nature': 'Nature Sounds',
      // Media Library
      'media_library_title': 'Media Library',
      'media_library_search_hint': 'Search meditation materials...',
      'media_library_clear_search': 'Clear search',
      'media_library_no_search_results': 'No matching materials',
      'media_library_no_materials': 'No Materials',
      'media_library_add_materials_hint':
          'Click the top-right button to add materials',
      'media_library_load_failed': 'Load Failed',
      'media_library_retry': 'Retry',
      'media_library_category_all': 'All',
      'media_library_category_favorites': 'Favorites',
      'media_library_no_favorites': 'No Favorites Yet',
      'media_library_favorites_hint':
          'Tap the heart while playing to add a favorite',
      'start_meditation_no_materials':
          'Add a material first to start meditating',
      // Category Names
      'category_name_meditation': 'Meditation',
      'category_name_bedtime': 'Bedtime',
      'category_name_focus': 'Focus',
      'category_name_relax': 'Relax',
      'category_name_nature_sounds': 'Nature Sounds',
      // Recent Sessions No Records
      'recent_sessions_no_records': 'No recent meditation sessions yet',
      'recent_sessions_start_meditating': 'Start your meditation journey now',
      // Personal Center Theme Selection
      'personal_center_theme_light': 'Light Theme',
      'personal_center_theme_dark': 'Dark Theme',
      'personal_center_theme_system': 'Follow System',
      // About App Content
      'about_app_version': 'Version',
      'about_app_description':
          'Mindra is a meditation app designed to help you achieve inner peace and mindfulness.',
      'about_app_developer': 'Developer',
      'about_app_contact': 'Contact Us',
      'about_app_privacy_policy': 'Privacy Policy',
      'about_app_terms_of_service': 'Terms of Service',
      // Privacy Policy
      'privacy_policy': 'Privacy Policy',
      'privacy_policy_loading': 'Loading privacy policy...',
      'privacy_policy_error': 'Failed to load privacy policy',
      'privacy_policy_retry': 'Retry',
      'privacy_policy_offline': 'Privacy policy is not available offline',
      'privacy_policy_not_found': 'Privacy policy file not found (404)',
      'privacy_policy_access_denied': 'Privacy policy file access denied (403)',
      'privacy_policy_server_error': 'Server error, please try again later',
      'privacy_policy_request_cancelled': 'Request cancelled',
      // Splash page
      'splash_tagline': 'Begin Your Meditation Journey',
      'splash_loading': 'Loading...',
      // Error page
      'error_initialization_failed': 'App Initialization Failed',
      'error_retry': 'Retry',
    },
    'zh': {
      'library_sort_mode': '排序模式',
      'library_exit_sort_mode': '退出排序模式',
      'library_batch_delete': '批量删除',
      'library_selected_items': '已选择 {count} 项',
      'library_drag_sort_title': '拖动排序模式',
      'library_drag_sort_hint': '长按并拖动项目以调整顺序',
      'library_switch_to_list_hint': '切换到列表视图以使用拖动排序',
      'library_item_error': '这个素材无法显示',
      'category_unknown': '未知分类',
      'media_untitled': '未命名',
      'library_edit_failed': '无法编辑素材：{error}',
      'library_deleted': '已删除素材“{title}”',
      'library_delete_failed': '删除失败：{error}',
      'library_add_dialog_failed': '无法打开添加素材对话框：{error}',
      'library_play_failed': '无法播放素材：{error}',
      'library_order_updated': '排序已更新',
      'library_order_failed': '排序失败：{error}',
      'media_error_load': '加载素材失败：{error}',
      'media_error_add': '添加素材失败：{error}',
      'media_error_update': '更新素材失败：{error}',
      'media_error_favorite': '切换收藏失败：{error}',
      'media_error_store': '保存素材文件失败：{error}',
      'error_invalid_input': '输入内容有误：{error}',
      'error_invalid_format': '数据格式错误：{error}',
      'error_database': '数据库操作失败，请稍后重试',
      'error_network': '网络连接失败，请检查网络设置',
      'error_permission': '权限不足，请检查应用权限设置',
      'error_storage': '存储空间不足或文件访问失败',
      'player_audio_init_failed': '音频播放器初始化失败，请重试',
      'player_media_load_failed': '加载媒体文件失败，请检查文件是否存在',
      'action_retry': '重试',
      'player_no_media': '未选择素材',
      'notification_favorite': '收藏',
      'notification_unfavorite': '取消收藏',
      'notification_artist': '正念冥想',
      'playback_channel_name': 'Mindra 冥想音频播放',
      'database_lost': '数据文件已损坏，也没有可用的备份，只能从空白开始。损坏的文件已保留。',
      'database_restored': '数据文件损坏或丢失，已用 {date} 的备份恢复，之后的改动可能缺失。',
      'personal_center': '个人中心',
      'meditator': '冥想者',
      'meditated_times': '已冥想 {count} 次',
      'personalization_settings': '个性化设置',
      'theme_settings': '主题设置',
      'language_settings': '语言设置',
      'notification_settings': '通知设置',
      'card_spacing': '卡片间距',
      'card_padding': '卡片内边距',
      'app_settings': '应用设置',
      'privacy_settings': '隐私设置',
      'storage_management': '存储管理',
      'data_management': '数据管理',
      'manage_media_library': '管理媒体库',
      'refresh_list': '刷新列表',
      'delete_selected': '删除选中',
      'select_all': '全选',
      'close': '关闭',
      'no_media_items': '未找到媒体素材',
      'confirm_delete': '确认删除',
      'delete': '删除',
      'selected_count': '已选择 {selected}/{total} 项',
      'delete_confirm_message': '确定要删除 {count} 个项目吗？此操作无法撤销，已有的冥想记录会保留。',
      'delete_media_confirm_message': '确定要删除素材"{title}"吗？此操作无法撤销，已有的冥想记录会保留。',
      'recent_sessions_media_deleted': '该素材已删除，冥想记录仍然保留',
      'media_file_missing': '找不到"{title}"的文件，请在素材库中编辑该素材并重新选择文件',
      'media_load_failed': '无法播放"{title}"，请检查文件或网络后重试',
      'dialog_file_missing_hint': '原文件已丢失，重新选择文件后即可继续播放。',
      'delete_success_message': '成功删除了 {count} 个项目',
      'clear_all_data': '清除所有数据',
      'clear_all_data_message':
          '将永久删除 Mindra 保存在本机的全部内容：冥想记录和统计、素材库及已导入的文件、目标、提醒和各项设置。',
      'clear_all_data_desktop_note': '您自己的原始文件不会被删除。',
      'clear_all_data_acknowledge': '我知道此操作无法撤销',
      'clear_all_data_success': '所有数据已清除',
      'clear_all_data_failed': '部分数据未能清除，请重试',
      'session_records': '冥想记录',
      'session_records_view_all': '查看全部',
      'session_records_empty': '还没有冥想记录',
      'session_records_load_failed': '记录加载失败',
      'session_records_delete_message':
          '确定要删除"{title}"的这条记录吗？对应的时长会从统计中扣除，此操作无法撤销。',
      'session_records_delete_failed': '删除失败，请重试',
      'about': '关于',
      'about_app': '关于应用',
      'select_theme': '选择主题',
      'select_language': '选择语言',
      'simplified_chinese': '简体中文',
      'english': 'English',
      'cancel': '取消',
      'confirm': '确定',
      'adjust_card_spacing': '调整卡片间距',
      'current_spacing': '当前间距: {value}px',
      'compact_8px': '紧凑 (8px)',
      'loose_32px': '宽松 (32px)',
      'card_spacing_set': '卡片间距已设置为 {value}px',
      'adjust_card_padding': '调整卡片内边距',
      'current_padding': '当前内边距: {value}px',
      'compact_12px': '紧凑 (12px)',
      'card_padding_set': '卡片内边距已设置为 {value}px',
      'coming_soon': '即将推出',
      'coming_soon_desc': '此功能正在开发中，敬请期待。',
      'got_it': '知道了',
      'home': '首页',
      'media_library': '素材库',
      'play': '播放',
      'progress': '进度',
      'profile': '我的',
      'page_not_found': '页面不存在',
      'page_not_found_desc': '请检查链接或返回首页',
      'back_to_home': '返回首页',
      'good_morning': '早上好！',
      'good_afternoon': '下午好！',
      'good_evening': '晚上好！',
      'ready_to_start_meditation': '准备好开始今天的冥想之旅吗？',
      'recent_sessions': '最近播放',
      // Player
      'player_initialization_failed': '初始化播放器失败: {error}',
      'player_now_playing': '播放中',
      'player_no_material_selected': '未选择素材',
      'player_select_material_message': '请先在媒体库中选择一个素材',
      'player_shuffle_enabled': '已开启随机播放',
      'player_shuffle_disabled': '已关闭随机播放',
      'player_repeat_mode': '重复模式：{mode}',
      'player_reload_media_data': '重新加载媒体数据以获取更新后的信息',
      // Categories
      'category_meditation': '冥想',
      'category_mindfulness': '正念',
      'category_bedtime': '睡前',
      'category_sleep': '睡眠',
      'category_focus': '专注',
      'category_study': '学习',
      'category_relax': '放松',
      'category_soothing': '舒缓',
      'category_nature': '自然',
      'category_environment': '环境',
      'category_breathing': '呼吸',
      // Meditation
      'meditation_completed': '冥想完成',
      'meditation_congratulations': '恭喜！您已完成了这次冥想练习。',
      'meditation_practice_duration': '练习时长：{minutes} 分钟',
      // Navigation
      'navigation_view_progress': '查看进度',
      'navigation_go_to_media_library': '前往媒体库',
      // Actions
      'action_complete': '完成',
      'action_edit': '编辑',
      'action_share': '分享',
      'action_download': '下载',
      'action_add_to_playlist': '添加到播放列表',
      'action_report': '举报',
      'action_cancel': '取消',
      'action_create': '创建',
      'action_confirm': '确定',
      'action_save': '保存',
      'action_more_options': '更多选项',
      'action_go_to_settings': '去设置',
      // Favorites
      'favorites_added': '已添加到收藏',
      'favorites_removed': '已取消收藏',
      // Playlist
      'playlist_my_favorites': '我的收藏',
      'playlist_mindfulness_practice': '正念练习',
      'playlist_sleep_album': '睡眠专辑',
      'playlist_create_new': '创建新播放列表',
      'playlist_create_playlist': '创建播放列表',
      'playlist_name_label': '播放列表名称',
      'playlist_name_hint': '请输入播放列表名称',
      'playlist_added_to_playlist': '已添加 "{title}" 到 "{playlist}"',
      'playlist_add_media_message': '将 "{title}" 添加到：',
      // Download
      'download_confirm_message': '是否下载 "{title}" 到本地？',
      'download_warning': '注意：此功能需要网络连接，并且会消耗存储空间。',
      'download_start': '开始下载',
      'download_downloading': '正在下载 "{title}"...',
      'download_completed': '下载完成：{title}',
      // Share
      'share_listening_to': '正在收听：{title}',
      'share_category': '类别：{category}',
      'share_description': '描述：{description}',
      'share_app_signature': '来自 Mindra 冥想应用',
      'share_copied_to_clipboard': '分享内容已复制到剪贴板',
      'share_copy_failed': '分享内容复制失败',
      // Timer
      'timer_settings': '定时设置',
      'timer_minutes_after': '{minutes} 分钟后',
      'timer_set_message': '已设置 {minutes} 分钟定时停止',
      'timer_cancel': '取消定时',
      'timer_cancelled': '已取消定时停止',
      // Sound Effects
      'sound_effects_settings': '音效设置',
      'sound_effects_rain': '雨声',
      'sound_effects_ocean': '海浪',
      'sound_effects_wind_chimes': '风铃',
      'sound_effects_birds': '鸟鸣',
      'sound_effects_loading': '正在加载音效...',
      'sound_effects_background_title': '背景音效',
      'sound_effects_background_description': '轻柔的背景音效，不会干扰主要音频',
      'sound_effects_volume_control': '音量控制',
      'sound_effects_master_volume': '总音量',
      'sound_effects_settings_saved': '背景音效设置已保存',
      'sound_effects_builtin_config': '预置音效配置',
      // Repeat Mode
      'repeat_mode_off': '关闭',
      'repeat_mode_all': '全部重复',
      'repeat_mode_one': '单曲重复',
      // Audio Focus
      'audio_focus_manager_description': '音频焦点管理器 - 协调主音频和背景音效的播放',
      // Progress
      'progress_my_progress': '我的进度',
      'progress_settings': '进度设置',
      // Stats
      'stats_consecutive_days': '连续天数',
      'stats_weekly_duration': '本周时长',
      'stats_total_sessions': '总次数',
      'stats_weekly_meditation_duration': '本周冥想时长',
      'stats_days_format': '{days}天',
      'stats_minutes_format': '{minutes}分钟',
      'stats_times_format': '{times}次',
      // Achievements
      'achievements_title': '成就徽章',
      'achievements_first_meditation_title': '冥想新手',
      'achievements_first_meditation_description': '完成第一次冥想',
      'achievements_week_streak_title': '连续一周',
      'achievements_week_streak_description': '连续7天进行冥想',
      'achievements_focus_master_title': '专注大师',
      'achievements_focus_master_description': '完成30分钟以上的冥想',
      'achievements_meditation_expert_title': '冥想达人',
      'achievements_meditation_expert_description': '累计冥想时长达到10小时',
      'achievements_consistency_champion_title': '坚持之王',
      'achievements_consistency_champion_description': '连续30天进行冥想',
      'achievements_variety_seeker_title': '多样体验',
      'achievements_variety_seeker_description': '尝试5种不同类型的冥想',
      // History
      'history_meditation_history': '冥想历史',
      // Weekdays
      'weekdays_monday': '周一',
      'weekdays_tuesday': '周二',
      'weekdays_wednesday': '周三',
      'weekdays_thursday': '周四',
      'weekdays_friday': '周五',
      'weekdays_saturday': '周六',
      'weekdays_sunday': '周日',
      // Calendar
      'calendar_sunday': '日',
      'calendar_monday': '一',
      'calendar_tuesday': '二',
      'calendar_wednesday': '三',
      'calendar_thursday': '四',
      'calendar_friday': '五',
      'calendar_saturday': '六',
      // Goals
      'goals_set_goals': '设置目标',
      'goals_adjust_daily_goal': '调整每日冥想目标',
      'goals_settings_title': '目标设置',
      'goals_daily_goal': '每日目标',
      'goals_weekly_goal': '每周目标',
      'goals_weekly_progress': '本周 {done}/{goal} 次',
      'goals_default_daily': '20分钟',
      'goals_default_weekly': '7次',
      'goals_select_label': '选择{label}',
      'goals_invalid_format': '目标设置格式不正确',
      'goals_settings_saved': '目标设置已保存',
      'goals_save_failed': '保存失败: {error}',
      // Reminders
      'reminders_settings': '提醒设置',
      'reminders_set_reminder_time': '设置冥想提醒时间',
      'reminders_settings_title': '提醒设置',
      'reminders_time': '提醒时间',
      'reminders_date': '提醒日期',
      'reminders_method': '提醒方式',
      'reminders_enable': '开启提醒',
      'reminders_enable_description': '每日定时提醒您进行冥想',
      'reminders_time_label': '提醒时间',
      'reminders_select_time': '选择时间',
      'reminders_select_dates': '选择提醒日期',
      'reminders_method_label': '提醒方式',
      'reminders_sound': '声音提醒',
      'reminders_sound_description': '播放提醒声音',
      'reminders_vibration': '振动提醒',
      'reminders_vibration_description': '设备振动提醒',
      'reminders_settings_saved': '提醒设置已保存',
      'reminders_disabled': '提醒已关闭',
      'reminders_delay_note': '为了省电，系统可能推迟提醒，最多约 1 小时。',
      'reminders_permission_missing': '应用的通知权限没有开启，提醒不会出现。请在系统设置中允许通知，然后重新保存。',
      'reminders_unsupported': '当前平台不支持提醒。',
      'reminders_select_one_day': '请至少选择一天。',
      'reminder_channel_name': '冥想提醒',
      'reminder_channel_description': '按设定时间提醒您冥想',
      'reminders_save_failed': '保存失败: {error}',
      // Permissions
      'permissions_title': '需要权限',
      'permissions_description': '发送冥想提醒需要通知权限。请在系统设置中允许 Mindra 发送通知。',
      // Session Types
      'session_types_meditation': '冥想',
      'session_types_breathing': '呼吸',
      'session_types_sleep': '睡眠',
      'session_types_focus': '专注',
      'session_types_relaxation': '放松',
      // Reminder Notifications
      'reminder_notification_title': '冥想时间到了！',
      'reminder_notification_body': '是时候开始您的{goal}冥想了，让心灵得到放松。',
      'test_notification_title': '测试通知',
      'test_notification_body': '这是一条测试通知，用于验证提醒功能是否正常工作。',
      // Session Categories
      'session_categories_breathing_practice': '呼吸练习',
      'session_categories_sleep_guidance': '睡眠引导',
      'session_categories_focus_training': '专注训练',
      'session_categories_relaxation_meditation': '放松冥想',
      // Layout
      'layout_title_center_placeholder': '占位符，保持标题居中',
      'layout_reduce_spacing': '减小间距',
      // Daily Goal
      'daily_goal_title': '今日目标',
      'daily_goal_meditation_suffix': '冥想',
      'daily_goal_default': '20分钟冥想',
      // Dialog
      'dialog_add_media_title': '添加冥想素材',
      'dialog_edit_media_title': '编辑媒体信息',
      'dialog_add_method': '添加方式',
      'dialog_local_import': '本地导入',
      'dialog_network_link': '网络链接',
      'dialog_select_file': '选择文件',
      'dialog_file_selected': '已选择文件',
      'dialog_media_link': '媒体链接',
      'dialog_media_link_hint': '请输入音频的网络链接',
      'dialog_checking_link': '正在检查链接…',
      'dialog_link_invalid': '链接格式不对，应类似 https://example.com/audio.mp3',
      'dialog_link_unplayable': '无法播放这个链接，请确认是音频直链，并检查网络',
      'dialog_link_needs_https': '无法播放这个 http 链接，请换用 https 开头的链接',
      'dialog_cover_invalid': '封面链接格式不对',
      'dialog_video_not_supported': '不支持视频，请选择音频文件或音频链接',
      'dialog_title': '标题',
      'dialog_title_hint': '请输入素材标题',
      'dialog_duration': '时长',
      'dialog_duration_hint': '请输入时长（秒）',
      'dialog_duration_loading': '正在获取时长...',
      'dialog_category': '分类',
      'dialog_description': '描述',
      'dialog_description_hint': '请输入描述',
      'dialog_thumbnail': '封面图片',
      'dialog_thumbnail_hint': '请输入封面图片链接（可选）',
      'dialog_update': '更新',
      'dialog_save': '保存',
      'dialog_file_selected_success': '已选择文件: {fileName}',
      'dialog_file_selection_failed': '文件选择失败: {error}',
      'dialog_title_required': '请输入标题',
      'dialog_file_required': '请选择文件',
      'dialog_url_required': '请输入媒体链接',
      'dialog_duration_invalid': '请输入有效的时长（秒）',
      'dialog_material_added': '素材添加成功',
      'dialog_media_updated': '媒体信息更新成功',
      // Quick Actions
      'quick_action_start_meditation': '开始冥想',
      'quick_action_browse_media': '浏览素材',
      'quick_action_view_progress': '查看进度',
      'quick_action_timed_meditation': '定时冥想',
      // Timer Dialog
      'timer_dialog_title': '定时冥想',
      'timer_dialog_subtitle': '选择冥想时长',
      'timer_option_5min': '5分钟',
      'timer_option_10min': '10分钟',
      'timer_option_15min': '15分钟',
      'timer_option_20min': '20分钟',
      'timer_option_30min': '30分钟',
      'timer_option_45min': '45分钟',
      'timer_option_60min': '60分钟',
      // Goal Options
      'goal_option_3_times': '3次',
      'goal_option_5_times': '5次',
      'goal_option_7_times': '7次',
      'goal_option_10_times': '10次',
      'goal_option_14_times': '14次',
      // Recent Sessions
      'recent_sessions_title': '最近练习',
      'recent_sessions_view_all': '查看全部',
      'recent_session_morning': '晨间冥想',
      'recent_session_relaxation': '放松练习',
      'recent_session_bedtime': '睡前冥想',
      'recent_session_today': '今天',
      'recent_session_yesterday': '昨天',
      'recent_session_days_ago': '{days}天前',
      // Recommended Content
      'recommended_morning_meditation': '晨间正念冥想',
      'recommended_deep_sleep': '深度睡眠引导',
      'recommended_work_stress': '工作压力缓解',
      'recommended_nature_sounds': '自然森林音效',
      'recommended_category_focus': '专注',
      'recommended_category_bedtime': '睡前',
      'recommended_category_relax': '放松',
      'recommended_category_nature': '自然音效',
      // Media Library
      'media_library_title': '素材库',
      'media_library_search_hint': '搜索冥想素材...',
      'media_library_clear_search': '清除搜索',
      'media_library_no_search_results': '没有匹配的素材',
      'media_library_no_materials': '暂无素材',
      'media_library_add_materials_hint': '点击右上角按钮添加素材',
      'media_library_load_failed': '加载失败',
      'media_library_retry': '重试',
      'media_library_category_all': '全部',
      'media_library_category_favorites': '收藏',
      'media_library_no_favorites': '还没有收藏',
      'media_library_favorites_hint': '播放时点击爱心即可收藏',
      'start_meditation_no_materials': '请先添加素材，再开始冥想',
      // Category Names
      'category_name_meditation': '冥想',
      'category_name_bedtime': '睡前',
      'category_name_focus': '专注',
      'category_name_relax': '放松',
      'category_name_nature_sounds': '自然音效',
      // Recent Sessions No Records
      'recent_sessions_no_records': '暂无最近的冥想记录',
      'recent_sessions_start_meditating': '现在开始您的冥想之旅吧',
      // Personal Center Theme Selection
      'personal_center_theme_light': '浅色主题',
      'personal_center_theme_dark': '深色主题',
      'personal_center_theme_system': '跟随系统',
      // About App Content
      'about_app_version': '版本',
      'about_app_description': 'Mindra 是一款专为帮助您实现内心平静和正念而设计的冥想应用。',
      'about_app_developer': '开发者',
      'about_app_contact': '联系我们',
      'about_app_privacy_policy': '隐私政策',
      'about_app_terms_of_service': '服务条款',
      // Privacy Policy
      'privacy_policy': '隐私政策',
      'privacy_policy_loading': '正在加载隐私政策...',
      'privacy_policy_error': '加载隐私政策失败',
      'privacy_policy_retry': '重试',
      'privacy_policy_offline': '离线状态下无法查看隐私政策',
      'privacy_policy_not_found': '隐私政策文件未找到 (404)',
      'privacy_policy_access_denied': '隐私政策文件访问被拒绝 (403)',
      'privacy_policy_server_error': '服务器错误，请稍后重试',
      'privacy_policy_request_cancelled': '请求已取消',
      // Splash page
      'splash_tagline': '开启你的冥想之旅',
      'splash_loading': '加载中...',
      // Error page
      'error_initialization_failed': '应用初始化失败',
      'error_retry': '重试',
    },
  };

  static Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations.forLocale(locale);
  }

  /// 没有界面上下文时（如后台安排通知）按语言直接取文案
  AppLocalizations.forLocale(this.locale);

  final Locale locale;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  String getString(String key) {
    return _localizedValues[locale.languageCode]?[key] ?? key;
  }

  // Convenience getters
  String get personalCenter => getString('personal_center');
  String get meditator => getString('meditator');
  String get personalizationSettings => getString('personalization_settings');
  String get themeSettings => getString('theme_settings');
  String get languageSettings => getString('language_settings');
  String get notificationSettings => getString('notification_settings');
  String get cardSpacing => getString('card_spacing');
  String get cardPadding => getString('card_padding');
  String get appSettings => getString('app_settings');
  String get privacySettings => getString('privacy_settings');
  String get storageManagement => getString('storage_management');
  String get dataManagement => getString('data_management');
  String get manageMediaLibrary => getString('manage_media_library');
  String get refreshList => getString('refresh_list');
  String get deleteSelected => getString('delete_selected');
  String get selectAll => getString('select_all');
  String get close => getString('close');
  String get noMediaItems => getString('no_media_items');
  String get confirmDelete => getString('confirm_delete');
  String get delete => getString('delete');
  String get about => getString('about');
  String get aboutApp => getString('about_app');
  String get privacyPolicy => getString('privacy_policy');
  String get privacyPolicyLoading => getString('privacy_policy_loading');
  String get privacyPolicyError => getString('privacy_policy_error');
  String get privacyPolicyRetry => getString('privacy_policy_retry');
  String get privacyPolicyOffline => getString('privacy_policy_offline');
  String get privacyPolicyNotFound => getString('privacy_policy_not_found');
  String get privacyPolicyAccessDenied =>
      getString('privacy_policy_access_denied');
  String get privacyPolicyServerError =>
      getString('privacy_policy_server_error');
  String get privacyPolicyRequestCancelled =>
      getString('privacy_policy_request_cancelled');
  String get selectTheme => getString('select_theme');
  String get selectLanguage => getString('select_language');
  String get simplifiedChinese => getString('simplified_chinese');
  String get english => getString('english');
  String get cancel => getString('cancel');
  String get confirm => getString('confirm');
  String get adjustCardSpacing => getString('adjust_card_spacing');
  String get compact8px => getString('compact_8px');
  String get loose32px => getString('loose_32px');
  String get adjustCardPadding => getString('adjust_card_padding');
  String get compact12px => getString('compact_12px');
  String get comingSoon => getString('coming_soon');
  String get comingSoonDesc => getString('coming_soon_desc');
  String get gotIt => getString('got_it');
  String get home => getString('home');
  String get mediaLibrary => getString('media_library');
  String get play => getString('play');
  String get progress => getString('progress');
  String get profile => getString('profile');
  String get pageNotFound => getString('page_not_found');
  String get pageNotFoundDesc => getString('page_not_found_desc');
  String get backToHome => getString('back_to_home');
  String get goodMorning => getString('good_morning');
  String get goodAfternoon => getString('good_afternoon');
  String get goodEvening => getString('good_evening');
  String get readyToStartMeditation => getString('ready_to_start_meditation');
  String get recentSessions => getString('recent_sessions');

  // Player getters
  String get playerNowPlaying => getString('player_now_playing');
  String get playerNoMaterialSelected =>
      getString('player_no_material_selected');
  String get playerSelectMaterialMessage =>
      getString('player_select_material_message');
  String get playerShuffleEnabled => getString('player_shuffle_enabled');
  String get playerShuffleDisabled => getString('player_shuffle_disabled');
  String get playerReloadMediaData => getString('player_reload_media_data');

  // Category getters
  String get categoryMeditation => getString('category_meditation');
  String get categoryMindfulness => getString('category_mindfulness');
  String get categoryBedtime => getString('category_bedtime');
  String get categorySleep => getString('category_sleep');
  String get categoryFocus => getString('category_focus');
  String get categoryStudy => getString('category_study');
  String get categoryRelax => getString('category_relax');
  String get categorySoothing => getString('category_soothing');
  String get categoryNature => getString('category_nature');
  String get categoryEnvironment => getString('category_environment');
  String get categoryBreathing => getString('category_breathing');

  // Meditation getters
  String get meditationCompleted => getString('meditation_completed');
  String get meditationCongratulations =>
      getString('meditation_congratulations');

  // Navigation getters
  String get navigationViewProgress => getString('navigation_view_progress');
  String get navigationGoToMediaLibrary =>
      getString('navigation_go_to_media_library');

  // Action getters
  String get actionComplete => getString('action_complete');
  String get actionEdit => getString('action_edit');
  String get actionShare => getString('action_share');
  String get actionDownload => getString('action_download');
  String get actionAddToPlaylist => getString('action_add_to_playlist');
  String get actionReport => getString('action_report');
  String get actionCancel => getString('action_cancel');
  String get actionCreate => getString('action_create');
  String get actionConfirm => getString('action_confirm');
  String get actionSave => getString('action_save');
  String get actionMoreOptions => getString('action_more_options');
  String get actionGoToSettings => getString('action_go_to_settings');

  // Favorites getters
  String get favoritesAdded => getString('favorites_added');
  String get favoritesRemoved => getString('favorites_removed');

  // Playlist getters
  String get playlistMyFavorites => getString('playlist_my_favorites');
  String get playlistMindfulnessPractice =>
      getString('playlist_mindfulness_practice');
  String get playlistSleepAlbum => getString('playlist_sleep_album');
  String get playlistCreateNew => getString('playlist_create_new');
  String get playlistCreatePlaylist => getString('playlist_create_playlist');
  String get playlistNameLabel => getString('playlist_name_label');
  String get playlistNameHint => getString('playlist_name_hint');

  // Download getters
  String get downloadWarning => getString('download_warning');
  String get downloadStart => getString('download_start');

  // Share getters
  String get shareAppSignature => getString('share_app_signature');
  String get shareCopiedToClipboard => getString('share_copied_to_clipboard');
  String get shareCopyFailed => getString('share_copy_failed');

  // Timer getters
  String get timerSettings => getString('timer_settings');
  String get timerCancel => getString('timer_cancel');
  String get timerCancelled => getString('timer_cancelled');

  // Sound Effects getters
  String get soundEffectsSettings => getString('sound_effects_settings');
  String get soundEffectsRain => getString('sound_effects_rain');
  String get soundEffectsOcean => getString('sound_effects_ocean');
  String get soundEffectsWindChimes => getString('sound_effects_wind_chimes');
  String get soundEffectsBirds => getString('sound_effects_birds');
  String get soundEffectsLoading => getString('sound_effects_loading');
  String get soundEffectsBackgroundTitle =>
      getString('sound_effects_background_title');
  String get soundEffectsBackgroundDescription =>
      getString('sound_effects_background_description');
  String get soundEffectsVolumeControl =>
      getString('sound_effects_volume_control');
  String get soundEffectsSettingsSaved =>
      getString('sound_effects_settings_saved');

  // Repeat Mode getters
  String get repeatModeOff => getString('repeat_mode_off');
  String get repeatModeAll => getString('repeat_mode_all');
  String get repeatModeOne => getString('repeat_mode_one');

  // Progress getters
  String get progressMyProgress => getString('progress_my_progress');
  String get progressSettings => getString('progress_settings');

  // Stats getters
  String get statsConsecutiveDays => getString('stats_consecutive_days');
  String get statsWeeklyDuration => getString('stats_weekly_duration');
  String get statsTotalSessions => getString('stats_total_sessions');
  String get statsWeeklyMeditationDuration =>
      getString('stats_weekly_meditation_duration');

  // Achievements getters
  String get achievementsTitle => getString('achievements_title');
  String get achievementsFirstMeditationTitle =>
      getString('achievements_first_meditation_title');
  String get achievementsFirstMeditationDescription =>
      getString('achievements_first_meditation_description');
  String get achievementsWeekStreakTitle =>
      getString('achievements_week_streak_title');
  String get achievementsWeekStreakDescription =>
      getString('achievements_week_streak_description');
  String get achievementsFocusMasterTitle =>
      getString('achievements_focus_master_title');
  String get achievementsFocusMasterDescription =>
      getString('achievements_focus_master_description');
  String get achievementsMeditationExpertTitle =>
      getString('achievements_meditation_expert_title');
  String get achievementsMeditationExpertDescription =>
      getString('achievements_meditation_expert_description');
  String get achievementsConsistencyChampionTitle =>
      getString('achievements_consistency_champion_title');
  String get achievementsConsistencyChampionDescription =>
      getString('achievements_consistency_champion_description');
  String get achievementsVarietySeekerTitle =>
      getString('achievements_variety_seeker_title');
  String get achievementsVarietySeekerDescription =>
      getString('achievements_variety_seeker_description');

  // History getters
  String get historyMeditationHistory =>
      getString('history_meditation_history');

  // Weekdays getters
  String get weekdaysMonday => getString('weekdays_monday');
  String get weekdaysTuesday => getString('weekdays_tuesday');
  String get weekdaysWednesday => getString('weekdays_wednesday');
  String get weekdaysThursday => getString('weekdays_thursday');
  String get weekdaysFriday => getString('weekdays_friday');
  String get weekdaysSaturday => getString('weekdays_saturday');
  String get weekdaysSunday => getString('weekdays_sunday');

  // Calendar getters
  String get calendarSunday => getString('calendar_sunday');
  String get calendarMonday => getString('calendar_monday');
  String get calendarTuesday => getString('calendar_tuesday');
  String get calendarWednesday => getString('calendar_wednesday');
  String get calendarThursday => getString('calendar_thursday');
  String get calendarFriday => getString('calendar_friday');
  String get calendarSaturday => getString('calendar_saturday');

  // Goals getters
  String get goalsSetGoals => getString('goals_set_goals');
  String get goalsAdjustDailyGoal => getString('goals_adjust_daily_goal');
  String get goalsSettingsTitle => getString('goals_settings_title');
  String get goalsDailyGoal => getString('goals_daily_goal');
  String get goalsWeeklyGoal => getString('goals_weekly_goal');
  String goalsWeeklyProgress(int done, int goal) => getString(
    'goals_weekly_progress',
  ).replaceAll('{done}', '$done').replaceAll('{goal}', '$goal');
  String get goalsDefaultDaily => getString('goals_default_daily');
  String get goalsDefaultWeekly => getString('goals_default_weekly');
  String get goalsInvalidFormat => getString('goals_invalid_format');
  String get goalsSettingsSaved => getString('goals_settings_saved');

  // Reminders getters
  String get remindersSettings => getString('reminders_settings');
  String get remindersDelayNote => getString('reminders_delay_note');
  String get remindersPermissionMissing =>
      getString('reminders_permission_missing');
  String get remindersUnsupported => getString('reminders_unsupported');
  String get remindersSelectOneDay => getString('reminders_select_one_day');
  String get reminderChannelName => getString('reminder_channel_name');
  String get reminderChannelDescription =>
      getString('reminder_channel_description');
  String get remindersSetReminderTime =>
      getString('reminders_set_reminder_time');
  String get remindersSettingsTitle => getString('reminders_settings_title');
  String get remindersTime => getString('reminders_time');
  String get remindersDate => getString('reminders_date');
  String get remindersMethod => getString('reminders_method');
  String get remindersEnable => getString('reminders_enable');
  String get remindersEnableDescription =>
      getString('reminders_enable_description');
  String get remindersTimeLabel => getString('reminders_time_label');
  String get remindersSelectTime => getString('reminders_select_time');
  String get remindersSelectDates => getString('reminders_select_dates');
  String get remindersMethodLabel => getString('reminders_method_label');
  String get remindersSound => getString('reminders_sound');
  String get remindersSoundDescription =>
      getString('reminders_sound_description');
  String get remindersVibration => getString('reminders_vibration');
  String get remindersVibrationDescription =>
      getString('reminders_vibration_description');
  String get remindersSettingsSaved => getString('reminders_settings_saved');
  String get remindersDisabled => getString('reminders_disabled');

  // Permissions getters
  String get permissionsTitle => getString('permissions_title');
  String get permissionsDescription => getString('permissions_description');

  // Session Types getters
  String get sessionTypesMeditation => getString('session_types_meditation');
  String get sessionTypesBreathing => getString('session_types_breathing');
  String get sessionTypesSleep => getString('session_types_sleep');
  String get sessionTypesFocus => getString('session_types_focus');
  String get sessionTypesRelaxation => getString('session_types_relaxation');

  // Daily Goal getters
  String get dailyGoalTitle => getString('daily_goal_title');
  String get dailyGoalMeditationSuffix =>
      getString('daily_goal_meditation_suffix');
  String get dailyGoalDefault => getString('daily_goal_default');

  // Dialog getters
  String get dialogAddMediaTitle => getString('dialog_add_media_title');
  String get dialogEditMediaTitle => getString('dialog_edit_media_title');
  String get dialogAddMethod => getString('dialog_add_method');
  String get dialogLocalImport => getString('dialog_local_import');
  String get dialogNetworkLink => getString('dialog_network_link');
  String get dialogSelectFile => getString('dialog_select_file');
  String get dialogFileSelected => getString('dialog_file_selected');
  String get dialogMediaLink => getString('dialog_media_link');
  String get dialogMediaLinkHint => getString('dialog_media_link_hint');
  String get dialogTitle => getString('dialog_title');
  String get dialogTitleHint => getString('dialog_title_hint');
  String get dialogDuration => getString('dialog_duration');
  String get dialogDurationHint => getString('dialog_duration_hint');
  String get dialogDurationLoading => getString('dialog_duration_loading');
  String get dialogCategory => getString('dialog_category');
  String get dialogDescription => getString('dialog_description');
  String get dialogDescriptionHint => getString('dialog_description_hint');
  String get dialogThumbnail => getString('dialog_thumbnail');
  String get dialogThumbnailHint => getString('dialog_thumbnail_hint');
  String get dialogUpdate => getString('dialog_update');
  String get dialogSave => getString('dialog_save');
  String get dialogTitleRequired => getString('dialog_title_required');
  String get dialogFileRequired => getString('dialog_file_required');
  String get dialogUrlRequired => getString('dialog_url_required');
  String get dialogVideoNotSupported => getString('dialog_video_not_supported');
  String get dialogDurationInvalid => getString('dialog_duration_invalid');
  String get dialogMaterialAdded => getString('dialog_material_added');
  String get dialogMediaUpdated => getString('dialog_media_updated');

  // Quick Actions getters
  String get quickActionStartMeditation =>
      getString('quick_action_start_meditation');
  String get quickActionBrowseMedia => getString('quick_action_browse_media');
  String get quickActionViewProgress => getString('quick_action_view_progress');
  String get quickActionTimedMeditation =>
      getString('quick_action_timed_meditation');

  // Timer Dialog getters
  String get timerDialogTitle => getString('timer_dialog_title');
  String get timerDialogSubtitle => getString('timer_dialog_subtitle');
  String get timerOption5Min => getString('timer_option_5min');
  String get timerOption10Min => getString('timer_option_10min');
  String get timerOption15Min => getString('timer_option_15min');
  String get timerOption20Min => getString('timer_option_20min');
  String get timerOption30Min => getString('timer_option_30min');
  String get timerOption45Min => getString('timer_option_45min');
  String get timerOption60Min => getString('timer_option_60min');

  // Goal Options getters
  String get goalOption3Times => getString('goal_option_3_times');
  String get goalOption5Times => getString('goal_option_5_times');
  String get goalOption7Times => getString('goal_option_7_times');
  String get goalOption10Times => getString('goal_option_10_times');
  String get goalOption14Times => getString('goal_option_14_times');

  // Recent Sessions getters
  String get recentSessionsTitle => getString('recent_sessions_title');
  String get recentSessionsViewAll => getString('recent_sessions_view_all');
  String get recentSessionMorning => getString('recent_session_morning');
  String get recentSessionRelaxation => getString('recent_session_relaxation');
  String get recentSessionBedtime => getString('recent_session_bedtime');
  String get recentSessionToday => getString('recent_session_today');
  String get recentSessionYesterday => getString('recent_session_yesterday');

  // Recommended Content getters
  String get recommendedMorningMeditation =>
      getString('recommended_morning_meditation');
  String get recommendedDeepSleep => getString('recommended_deep_sleep');
  String get recommendedWorkStress => getString('recommended_work_stress');
  String get recommendedNatureSounds => getString('recommended_nature_sounds');
  String get recommendedCategoryFocus =>
      getString('recommended_category_focus');
  String get recommendedCategoryBedtime =>
      getString('recommended_category_bedtime');
  String get recommendedCategoryRelax =>
      getString('recommended_category_relax');
  String get recommendedCategoryNature =>
      getString('recommended_category_nature');

  // Media Library getters
  String get mediaLibraryTitle => getString('media_library_title');
  String get mediaLibrarySearchHint => getString('media_library_search_hint');
  String get mediaLibraryClearSearch => getString('media_library_clear_search');
  String get mediaLibraryNoSearchResults =>
      getString('media_library_no_search_results');
  String get mediaLibraryNoMaterials => getString('media_library_no_materials');
  String get mediaLibraryAddMaterialsHint =>
      getString('media_library_add_materials_hint');
  String get mediaLibraryLoadFailed => getString('media_library_load_failed');
  String get mediaLibraryRetry => getString('media_library_retry');
  String get mediaLibraryCategoryAll => getString('media_library_category_all');
  String get mediaLibraryCategoryFavorites =>
      getString('media_library_category_favorites');
  String get mediaLibraryNoFavorites => getString('media_library_no_favorites');
  String get mediaLibraryFavoritesHint =>
      getString('media_library_favorites_hint');
  String get startMeditationNoMaterials =>
      getString('start_meditation_no_materials');
  String get dialogCheckingLink => getString('dialog_checking_link');
  String get dialogLinkInvalid => getString('dialog_link_invalid');
  String get dialogLinkUnplayable => getString('dialog_link_unplayable');
  String get dialogLinkNeedsHttps => getString('dialog_link_needs_https');
  String get dialogCoverInvalid => getString('dialog_cover_invalid');
  String get soundEffectsMasterVolume =>
      getString('sound_effects_master_volume');

  // Category Names getters
  String get categoryNameMeditation => getString('category_name_meditation');
  String get categoryNameBedtime => getString('category_name_bedtime');
  String get categoryNameFocus => getString('category_name_focus');
  String get categoryNameRelax => getString('category_name_relax');
  String get categoryNameNatureSounds =>
      getString('category_name_nature_sounds');

  // Recent Sessions No Records getters
  String get recentSessionsNoRecords => getString('recent_sessions_no_records');
  String get recentSessionsStartMeditating =>
      getString('recent_sessions_start_meditating');

  // Personal Center Theme Selection getters
  String get personalCenterThemeLight =>
      getString('personal_center_theme_light');
  String get personalCenterThemeDark => getString('personal_center_theme_dark');
  String get personalCenterThemeSystem =>
      getString('personal_center_theme_system');

  // About App Content getters
  String get aboutAppVersion => getString('about_app_version');
  String get aboutAppDescription => getString('about_app_description');
  String get aboutAppDeveloper => getString('about_app_developer');
  String get aboutAppContact => getString('about_app_contact');
  String get aboutAppPrivacyPolicy => getString('about_app_privacy_policy');
  String get aboutAppTermsOfService => getString('about_app_terms_of_service');

  // Splash page getters
  String get splashTagline => getString('splash_tagline');
  String get splashLoading => getString('splash_loading');

  // Error page getters
  String get errorInitializationFailed =>
      getString('error_initialization_failed');
  String get errorRetry => getString('error_retry');

  String meditatedTimes(int count) {
    final template = getString('meditated_times');
    return template.replaceAll('{count}', count.toString());
  }

  // Player methods with parameters
  String playerInitializationFailed(String error) {
    final template = getString('player_initialization_failed');
    return template.replaceAll('{error}', error);
  }

  String playerRepeatMode(String mode) {
    final template = getString('player_repeat_mode');
    return template.replaceAll('{mode}', mode);
  }

  String meditationPracticeDuration(int minutes) {
    final template = getString('meditation_practice_duration');
    return template.replaceAll('{minutes}', minutes.toString());
  }

  String playlistAddedToPlaylist(String title, String playlist) {
    final template = getString('playlist_added_to_playlist');
    return template
        .replaceAll('{title}', title)
        .replaceAll('{playlist}', playlist);
  }

  String playlistAddMediaMessage(String title) {
    final template = getString('playlist_add_media_message');
    return template.replaceAll('{title}', title);
  }

  String downloadConfirmMessage(String title) {
    final template = getString('download_confirm_message');
    return template.replaceAll('{title}', title);
  }

  String downloadDownloading(String title) {
    final template = getString('download_downloading');
    return template.replaceAll('{title}', title);
  }

  String downloadCompleted(String title) {
    final template = getString('download_completed');
    return template.replaceAll('{title}', title);
  }

  String shareListeningTo(String title) {
    final template = getString('share_listening_to');
    return template.replaceAll('{title}', title);
  }

  String shareCategory(String category) {
    final template = getString('share_category');
    return template.replaceAll('{category}', category);
  }

  String shareDescription(String description) {
    final template = getString('share_description');
    return template.replaceAll('{description}', description);
  }

  String timerMinutesAfter(int minutes) {
    final template = getString('timer_minutes_after');
    return template.replaceAll('{minutes}', minutes.toString());
  }

  String timerSetMessage(int minutes) {
    final template = getString('timer_set_message');
    return template.replaceAll('{minutes}', minutes.toString());
  }

  String statsDaysFormat(int days) {
    final template = getString('stats_days_format');
    return template.replaceAll('{days}', days.toString());
  }

  String statsMinutesFormat(int minutes) {
    final template = getString('stats_minutes_format');
    return template.replaceAll('{minutes}', minutes.toString());
  }

  String statsTimesFormat(int times) {
    final template = getString('stats_times_format');
    return template.replaceAll('{times}', times.toString());
  }

  String goalsSelectLabel(String label) {
    final template = getString('goals_select_label');
    return template.replaceAll('{label}', label);
  }

  String goalsSaveFailed(String error) {
    final template = getString('goals_save_failed');
    return template.replaceAll('{error}', error);
  }

  String remindersSaveFailed(String error) {
    final template = getString('reminders_save_failed');
    return template.replaceAll('{error}', error);
  }

  String currentSpacing(int value) {
    final template = getString('current_spacing');
    return template.replaceAll('{value}', value.toString());
  }

  String cardSpacingSet(int value) {
    final template = getString('card_spacing_set');
    return template.replaceAll('{value}', value.toString());
  }

  String currentPadding(int value) {
    final template = getString('current_padding');
    return template.replaceAll('{value}', value.toString());
  }

  String cardPaddingSet(int value) {
    final template = getString('card_padding_set');
    return template.replaceAll('{value}', value.toString());
  }

  String dialogFileSelectedSuccess(String fileName) {
    final template = getString('dialog_file_selected_success');
    return template.replaceAll('{fileName}', fileName);
  }

  String dialogFileSelectionFailed(String error) {
    final template = getString('dialog_file_selection_failed');
    return template.replaceAll('{error}', error);
  }

  String selectedCount(int selected, int total) {
    final template = getString('selected_count');
    return template
        .replaceAll('{selected}', selected.toString())
        .replaceAll('{total}', total.toString());
  }

  String get recentSessionsMediaDeleted =>
      getString('recent_sessions_media_deleted');
  String get dialogFileMissingHint => getString('dialog_file_missing_hint');

  String get clearAllData => getString('clear_all_data');
  String get clearAllDataMessage => getString('clear_all_data_message');
  String get clearAllDataDesktopNote =>
      getString('clear_all_data_desktop_note');
  String get clearAllDataAcknowledge => getString('clear_all_data_acknowledge');
  String get clearAllDataSuccess => getString('clear_all_data_success');
  String get clearAllDataFailed => getString('clear_all_data_failed');
  String get sessionRecords => getString('session_records');
  String get sessionRecordsViewAll => getString('session_records_view_all');
  String get sessionRecordsEmpty => getString('session_records_empty');
  String get sessionRecordsLoadFailed =>
      getString('session_records_load_failed');
  String get sessionRecordsDeleteFailed =>
      getString('session_records_delete_failed');
  String sessionRecordsDeleteMessage(String title) =>
      getString('session_records_delete_message').replaceAll('{title}', title);

  String deleteMediaConfirmMessage(String title) =>
      getString('delete_media_confirm_message').replaceAll('{title}', title);

  String mediaFileMissing(String title) =>
      getString('media_file_missing').replaceAll('{title}', title);

  String mediaLoadFailed(String title) =>
      getString('media_load_failed').replaceAll('{title}', title);

  String deleteConfirmMessage(int count) {
    final template = getString('delete_confirm_message');
    return template.replaceAll('{count}', count.toString());
  }

  String deleteSuccessMessage(int count) {
    final template = getString('delete_success_message');
    return template.replaceAll('{count}', count.toString());
  }

  // Reminder Notifications getters
  String get reminderNotificationTitle =>
      getString('reminder_notification_title');
  String get testNotificationTitle => getString('test_notification_title');
  String get testNotificationBody => getString('test_notification_body');

  String reminderNotificationBody(String goal) {
    final template = getString('reminder_notification_body');
    return template.replaceAll('{goal}', goal);
  }

  String recentSessionDaysAgo(int days) {
    final template = getString('recent_session_days_ago');
    return template.replaceAll('{days}', days.toString());
  }

  String get librarySortMode => getString('library_sort_mode');
  String get libraryExitSortMode => getString('library_exit_sort_mode');
  String get libraryBatchDelete => getString('library_batch_delete');
  String librarySelectedItems(int count) =>
      getString('library_selected_items').replaceAll('{count}', '$count');
  String get libraryDragSortTitle => getString('library_drag_sort_title');
  String get libraryDragSortHint => getString('library_drag_sort_hint');
  String get librarySwitchToListHint =>
      getString('library_switch_to_list_hint');
  String get libraryItemError => getString('library_item_error');
  String get categoryUnknown => getString('category_unknown');
  String get mediaUntitled => getString('media_untitled');
  String libraryEditFailed(Object? error) =>
      getString('library_edit_failed').replaceAll('{error}', '$error');
  String libraryDeleted(String title) =>
      getString('library_deleted').replaceAll('{title}', title);
  String libraryDeleteFailed(Object? error) =>
      getString('library_delete_failed').replaceAll('{error}', '$error');
  String libraryAddDialogFailed(Object? error) =>
      getString('library_add_dialog_failed').replaceAll('{error}', '$error');
  String libraryPlayFailed(Object? error) =>
      getString('library_play_failed').replaceAll('{error}', '$error');
  String get libraryOrderUpdated => getString('library_order_updated');
  String libraryOrderFailed(Object? error) =>
      getString('library_order_failed').replaceAll('{error}', '$error');
  String mediaErrorLoad(Object? error) =>
      getString('media_error_load').replaceAll('{error}', '$error');
  String mediaErrorAdd(Object? error) =>
      getString('media_error_add').replaceAll('{error}', '$error');
  String mediaErrorUpdate(Object? error) =>
      getString('media_error_update').replaceAll('{error}', '$error');
  String mediaErrorFavorite(Object? error) =>
      getString('media_error_favorite').replaceAll('{error}', '$error');
  String mediaErrorStore(Object? error) =>
      getString('media_error_store').replaceAll('{error}', '$error');
  String errorInvalidInput(Object? error) =>
      getString('error_invalid_input').replaceAll('{error}', '$error');
  String errorInvalidFormat(Object? error) =>
      getString('error_invalid_format').replaceAll('{error}', '$error');
  String get errorDatabase => getString('error_database');
  String get errorNetwork => getString('error_network');
  String get errorPermission => getString('error_permission');
  String get errorStorage => getString('error_storage');
  String get playerAudioInitFailed => getString('player_audio_init_failed');
  String get playerMediaLoadFailed => getString('player_media_load_failed');
  String get actionRetry => getString('action_retry');
  String get playerNoMedia => getString('player_no_media');
  String get notificationFavorite => getString('notification_favorite');
  String get notificationUnfavorite => getString('notification_unfavorite');
  String get notificationArtist => getString('notification_artist');
  String get playbackChannelName => getString('playback_channel_name');
  String get databaseLost => getString('database_lost');
  String databaseRestored(String date) =>
      getString('database_restored').replaceAll('{date}', date);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return AppLocalizations._localizedValues.containsKey(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return await AppLocalizations.load(locale);
  }

  @override
  bool shouldReload(LocalizationsDelegate<AppLocalizations> old) => false;
}
