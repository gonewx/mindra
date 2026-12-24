import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindra/core/constants/media_category.dart';
import 'package:mindra/core/localization/app_localizations.dart';
import 'package:mindra/core/storage/media_file_store.dart';
import 'package:mindra/features/media/domain/entities/media_item.dart';
import 'package:mindra/features/media/domain/repositories/media_repository.dart';
import 'package:mindra/features/media/domain/usecases/media_usecases.dart';
import 'package:mindra/features/media/presentation/bloc/media_bloc.dart';
import 'package:mindra/features/media/presentation/bloc/media_event.dart';
import 'package:mindra/features/media/presentation/pages/media_library_page.dart';
import 'package:mindra/features/media/presentation/widgets/add_media_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRepository implements MediaRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// 只记录事件，不真正处理
class _RecordingBloc extends MediaBloc {
  _RecordingBloc(MediaRepository repo)
    : super(
        addMediaUseCase: AddMediaUseCase(repo),
        getMediaItemsUseCase: GetMediaItemsUseCase(repo),
        getMediaItemsByCategoryUseCase: GetMediaItemsByCategoryUseCase(repo),
        getFavoriteMediaItemsUseCase: GetFavoriteMediaItemsUseCase(repo),
        updateMediaItemUseCase: UpdateMediaItemUseCase(repo),
        toggleFavoriteUseCase: ToggleFavoriteUseCase(repo),
        deleteMediaItemUseCase: DeleteMediaItemUseCase(repo),
      );

  final events = <MediaEvent>[];

  @override
  void add(MediaEvent event) => events.add(event);
}

void main() {
  late _RecordingBloc bloc;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    bloc = _RecordingBloc(_FakeRepository());
  });

  Future<void> pump(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BlocProvider<MediaBloc>.value(
        value: bloc,
        child: MaterialApp(
          locale: const Locale('en', 'US'),
          supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(body: home),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('英文界面取消添加素材后，仍按“全部”刷新列表', (tester) async {
    await pump(tester, const MediaLibraryPage());
    await tester.tap(find.byTooltip('添加素材'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(AddMediaDialog), findsOneWidget);

    Navigator.of(tester.element(find.byType(AddMediaDialog))).pop();
    await tester.pump(const Duration(milliseconds: 500));
    expect((bloc.events.last as LoadMediaItemsByCategory).category, '全部');
  });

  for (final missing in [true, false]) {
    testWidgets('编辑素材：文件丢失=$missing 时的重新选择入口', (tester) async {
      final root = Directory.systemTemp.createTempSync('mindra_dialog_');
      addTearDown(() => root.deleteSync(recursive: true));
      final source = File('${root.path}/a.mp3');
      if (!missing) source.writeAsStringSync('x');
      MediaFileStore.instance = MediaFileStore(
        baseDirectory: () async => root,
        tempDirectories: () async => [],
        managesImports: true,
      );

      await tester.runAsync(() async {
        await pump(
          tester,
          AddMediaDialog(
            editingMedia: MediaItem(
              id: 'a',
              title: 'a',
              filePath: source.path,
              type: MediaType.audio,
              category: MediaCategory.meditation,
              duration: 60,
              createdAt: DateTime(2026),
            ),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump();
      expect(
        find.byIcon(Icons.folder_open),
        missing ? findsOneWidget : findsNothing,
      );
    });
  }
}
