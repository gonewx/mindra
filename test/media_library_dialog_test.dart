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
import 'package:mindra/core/theme/theme_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_audio_platform.dart';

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
    await tester.tap(find.byTooltip('Add Meditation Material'));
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

  testWidgets('添加网络素材：拒绝视频和打不开的链接，能播放的补全后保存', (tester) async {
    final platform = FakeAudioPlatform.install()
      ..broken.add('https://example.com/page');
    platform.durations['https://example.com/a.mp3'] = 90000;
    await pump(tester, const AddMediaDialog());
    final l10n = AppLocalizations.forLocale(const Locale('en', 'US'));
    await tester.tap(find.text(l10n.dialogNetworkLink));
    await tester.pump(const Duration(milliseconds: 500));

    Future<void> submit(String url) async {
      await tester.enterText(find.byType(EditableText).at(0), url);
      await tester.enterText(find.byType(EditableText).at(1), 't');
      await tester.enterText(
        find.byType(EditableText).last,
        'example.com/cover.jpg',
      );
      await tester.tap(find.text(l10n.dialogSave));
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Future<void> expectRejected(String url, String message) async {
      ScaffoldMessenger.of(
        tester.element(find.byType(AddMediaDialog)),
      ).clearSnackBars();
      await tester.pump(const Duration(milliseconds: 500));
      await submit(url);
      expect(find.text(message), findsOneWidget, reason: url);
      expect(bloc.events.whereType<AddMediaItem>(), isEmpty, reason: url);
    }

    await expectRejected(
      'https://example.com/a.MP4?token=1',
      l10n.dialogVideoNotSupported,
    );
    await expectRejected('not a link', l10n.dialogLinkInvalid);
    await expectRejected('https://example.com/page', l10n.dialogLinkUnplayable);

    await submit(' example.com/a.mp3 ');
    final added = bloc.events.whereType<AddMediaItem>().single;
    expect(added.filePath, 'https://example.com/a.mp3');
    expect(added.title, 't');
    expect(added.sourceUrl, 'https://example.com/a.mp3');
    expect(added.thumbnailPath, 'https://example.com/cover.jpg');
    expect(added.duration, 90);
  });

  testWidgets('编辑网络素材：可以换链接、清空封面', (tester) async {
    FakeAudioPlatform.install();
    final media = MediaItem(
      id: 'n',
      title: 'n',
      filePath: 'https://example.com/old.mp3',
      sourceUrl: 'https://example.com/old.mp3',
      thumbnailPath: 'https://example.com/old.jpg',
      type: MediaType.audio,
      category: MediaCategory.meditation,
      duration: 10,
      createdAt: DateTime(2026),
    );
    await pump(tester, AddMediaDialog(editingMedia: media));
    await tester.pump(const Duration(milliseconds: 500));
    final l10n = AppLocalizations.forLocale(const Locale('en', 'US'));
    await tester.enterText(
      find.byType(EditableText).first,
      'https://example.com/new.mp3',
    );
    await tester.enterText(find.byType(EditableText).last, '');
    await tester.tap(find.text(l10n.dialogUpdate));
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    final updated = bloc.events.whereType<UpdateMediaItem>().single.mediaItem;
    expect(updated.filePath, 'https://example.com/new.mp3');
    expect(updated.sourceUrl, 'https://example.com/new.mp3');
    expect(updated.duration, 60);
    expect(updated.coverUrl, isNull);
  });

  testWidgets('收藏分类：按收藏加载，空列表有对应提示', (tester) async {
    await pump(tester, const MediaLibraryPage());
    final l10n = AppLocalizations.forLocale(const Locale('en', 'US'));
    await tester.tap(find.text(l10n.mediaLibraryCategoryFavorites));
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      (bloc.events.last as LoadMediaItemsByCategory).category,
      LoadMediaItemsByCategory.favorites,
    );
    bloc.show([]);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(l10n.mediaLibraryNoFavorites), findsOneWidget);
  });

  testWidgets('卡片间距：改设置后素材网格立即变化', (tester) async {
    final theme = ThemeProvider();
    await pump(
      tester,
      ChangeNotifierProvider.value(
        value: theme,
        child: const MediaLibraryPage(),
      ),
    );
    bloc.show([item('a', 'A'), item('b', 'B')]);
    await tester.pump(const Duration(milliseconds: 500));
    double spacing() =>
        (tester.widget<GridView>(find.byType(GridView)).gridDelegate
                as SliverGridDelegateWithFixedCrossAxisCount)
            .crossAxisSpacing;
    expect(spacing(), 16);
    await theme.setCardSpacing(32);
    await tester.pump(const Duration(milliseconds: 500));
    expect(spacing(), 32);
  });

  testWidgets('英文界面的素材库里没有中文，包括排序和批量删除模式', (tester) async {
    void expectNoChinese() {
      final chinese = RegExp('[一-龥]');
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        expect(text.data ?? '', isNot(contains(chinese)));
      }
      for (final tip in tester.widgetList<Tooltip>(find.byType(Tooltip))) {
        expect(tip.message ?? '', isNot(contains(chinese)));
      }
    }

    await pump(tester, const MediaLibraryPage());
    bloc.show([item('a', 'Morning Calm'), item('b', '')]);
    await tester.pump(const Duration(milliseconds: 500));
    expectNoChinese();

    if (find.byIcon(Icons.swap_vert).evaluate().isEmpty) {
      await tester.tap(find.byIcon(Icons.view_list_rounded));
      await tester.pump(const Duration(milliseconds: 500));
    }
    await tester.tap(find.byIcon(Icons.swap_vert));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Drag to reorder'), findsOneWidget);
    expectNoChinese();

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byIcon(Icons.delete_sweep));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('0 selected'), findsOneWidget);
    expectNoChinese();
  });
}
