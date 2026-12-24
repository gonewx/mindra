import 'package:mindra/features/meditation/data/services/meditation_session_manager.dart';

/// 让当前会话累计听到第 [seconds] 秒
void listenUntil(int seconds) => MeditationSessionManager.addListenedTime(
  Duration(seconds: seconds - MeditationSessionManager.currentSessionDuration),
);
