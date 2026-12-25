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
import 'package:mindra/features/media/presentation/bloc/media_state.dart';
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

  // ignore: invalid_use_of_visible_for_testing_member
  void show(List<MediaItem> items) => emit(MediaLoaded(items));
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

  MediaItem item(String id, String title, {List<String> tags = const []}) =>
      MediaItem(
        id: id,
        title: title,
        filePath: '/$id.mp3',
        type: MediaType.audio,
        category: id == 'b' ? MediaCategory.sleep : MediaCategory.meditation,
        duration: 60,
        createdAt: DateTime(2026),
        tags: tags,
      );

  testWidgets('搜索：按标题、标签、分类名过滤，无结果有提示，清除后恢复', (tester) async {
    await pump(tester, const MediaLibraryPage());
    bloc.show([
      item('a', 'Morning Calm'),
      item('b', 'Ocean', tags: ['Wave']),
    ]);
    await tester.pump(const Duration(milliseconds: 500));
    final l10n = AppLocalizations.forLocale(const Locale('en', 'US'));

    Future<void> search(String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump(const Duration(milliseconds: 500));
    }

    await search(' calm ');
    expect(find.text('Morning Calm'), findsOneWidget);
    expect(find.text('Ocean'), findsNothing);

    await search('wave');
    expect(find.text('Ocean'), findsOneWidget);
    expect(find.text('Morning Calm'), findsNothing);

    await search(l10n.categorySleep.toLowerCase());
    expect(find.text('Ocean'), findsOneWidget);
    expect(find.text('Morning Calm'), findsNothing);

    await search('zzz');
    expect(find.text(l10n.mediaLibraryNoSearchResults), findsOneWidget);

    await tester.tap(find.byTooltip(l10n.mediaLibraryClearSearch));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Ocean'), findsOneWidget);
    expect(find.text('Morning Calm'), findsOneWidget);
  });

  testWidgets('添加网络素材：拒绝视频链接，音频链接照常添加', (tester) async {
    await pump(tester, const AddMediaDialog());
    final l10n = AppLocalizations.forLocale(const Locale('en', 'US'));
    await tester.tap(find.text(l10n.dialogNetworkLink));
    await tester.pump(const Duration(milliseconds: 500));

    Future<void> submit(String url) async {
      await tester.enterText(find.byType(EditableText).at(0), url);
      await tester.enterText(find.byType(EditableText).at(1), 't');
      await tester.ensureVisible(find.text(l10n.dialogSave));
      await tester.tap(find.text(l10n.dialogSave));
      await tester.pump(const Duration(milliseconds: 500));
    }

    await submit('https://example.com/a.MP4?token=1');
    expect(bloc.events.whereType<AddMediaItem>(), isEmpty);
    expect(find.text(l10n.dialogVideoNotSupported), findsOneWidget);

    await submit('https://example.com/a.mp3');
    final added = bloc.events.whereType<AddMediaItem>().single;
    expect(added.filePath, 'https://example.com/a.mp3');
    expect(added.title, 't');
  });
}
