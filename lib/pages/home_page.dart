// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' hide SearchBar;
import 'package:flutter/services.dart';
import 'package:ip_notices/models/notice.dart';
import 'package:ip_notices/notifiers/algolia_notifier.dart';
import 'package:ip_notices/notifiers/firestore_notifier.dart';
import 'package:ip_notices/services/locator.dart';
import 'package:ip_notices/services/logger.dart';
import 'package:ip_notices/services/theme_service.dart';
import 'package:ip_notices/widgets/about_button.dart';
import 'package:ip_notices/widgets/error_sliver.dart';
import 'package:ip_notices/widgets/go_to_top_fab.dart';
import 'package:ip_notices/widgets/loading_sliver.dart';
import 'package:ip_notices/widgets/notice_tile.dart';
import 'package:ip_notices/widgets/search_bar.dart';
import 'package:ip_notices/widgets/search_button.dart';
import 'package:provider/provider.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  ScrollController controller = ScrollController();
  TextEditingController searchController = TextEditingController();
  late FocusNode searchFocusNode;

  String? query;
  bool showFab = false;
  bool showSearch = false;
  bool animating = false;
  int _lastAutoLoadLength = -1;
  List<Notice>? _cachedNotices;

  void _scrollListener() {
    if (controller.position.pixels <= 10 && animating) {
      setState(() {
        animating = false;
      });
    }
    if (controller.position.pixels >= 100 && showSearch == false) {
      logger.d("Search Shown");
      setState(() {
        showSearch = true;
      });
      FocusScopeNode currentFocus = FocusScope.of(context);

      if (!currentFocus.hasPrimaryFocus) {
        currentFocus.unfocus();
      }
    }
    if (controller.position.pixels < 100 && showSearch == true) {
      logger.d("Search Hidden");
      setState(() {
        showSearch = false;
      });
    }
    if (controller.position.pixels >= 380 && showFab == false && !animating) {
      logger.d("FAB Shown");
      setState(() {
        showFab = true;
      });
    }
    if (controller.position.pixels < 380 && showFab == true && !animating) {
      logger.d("FAB Hidden");
      setState(() {
        showFab = false;
      });
    }
    if (controller.position.pixels == controller.position.maxScrollExtent) {
      logger.d("at the end of list");
      setState(() {
        context.read<FirestoreNotifier>().loadMore();
      });
      logger.i(context.read<FirestoreNotifier>().limit);
    }
  }

  @override
  void initState() {
    super.initState();
    searchFocusNode = FocusNode();
    Future.delayed(const Duration()).then((value) {
      if (mounted) context.read<FirestoreNotifier>().initNoticeStream();
    });
    controller.addListener(_scrollListener);
  }

  @override
  void dispose() {
    searchFocusNode.dispose();
    searchController.dispose();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeService = locator<ThemeService>();
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = MediaQuery.of(context).size.shortestSide >= 600;
    final horizontalInset = isTablet
        ? ((screenWidth - 680.0).clamp(0.0, double.infinity) / 2)
        : 0.0;

    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
            MediaQuery.of(context).platformBrightness == Brightness.dark
                ? Brightness.light
                : Brightness.dark,
        statusBarBrightness:
            MediaQuery.of(context).platformBrightness == Brightness.dark
                ? Brightness.light
                : Brightness.dark,
      ),
    );

    onChanged(value) {
      if (value.trim().isNotEmpty) {
        setState(() {
          query = value;
        });
        context.read<AlgoliaNotifier>().getNoticeSearch(value);
      } else {
        context.read<AlgoliaNotifier>().clearSnapshot();
      }
    }

    onPressed() {
      setState(() {
        animating = true;
      });
      controller.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
      searchFocusNode.requestFocus();
    }

    onFABPressed() {
      setState(() {
        showFab = false;
        animating = true;
      });
      controller.animateTo(0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic);
    }

    return CupertinoPageScaffold(
      backgroundColor: themeService.background(context),
      child: SafeArea(
        child: Stack(
          children: [
            CustomScrollView(
              physics: const BouncingScrollPhysics(),
              controller: controller,
              slivers: [
                CupertinoSliverRefreshControl(
                  onRefresh: () {
                    setState(() {
                      _lastAutoLoadLength = -1;
                      _cachedNotices = null;
                    });
                    context.read<FirestoreNotifier>().initNoticeStream();
                    return Future<void>.delayed(const Duration(seconds: 1))
                      ..then<void>((_) {});
                  },
                ),
                CupertinoSliverNavigationBar(
                  brightness: Theme.of(context).brightness == Brightness.dark
                      ? Brightness.dark
                      : Brightness.light,
                  leading: const AboutButton(),
                  border: Border(
                      bottom: BorderSide(
                          color: themeService
                              .onBackground(context)
                              .withValues(alpha: 0.1),
                          width: 1)),
                  automaticallyImplyLeading: false,
                  trailing: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: child,
                    ),
                    child: showSearch
                        ? SearchButton(
                            onPressed: onPressed,
                          )
                        : null,
                  ),
                  padding: EdgeInsetsDirectional.zero,
                  stretch: true,
                  largeTitle: Text(
                    'Notices',
                    style: TextStyle(
                      color: themeService.onBackground(context),
                    ),
                  ),
                  backgroundColor: themeService.background(context),
                ),
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalInset),
                  sliver: SearchBar(
                    searchController: searchController,
                    searchFocusNode: searchFocusNode,
                    onChanged: onChanged,
                  ),
                ),
                 SliverToBoxAdapter(
                  child: Material(
                    color: themeService.background(context),
                    child: InkWell(
                      onTap: () {
                        setState(() => _lastAutoLoadLength = -1);
                        context.read<FirestoreNotifier>().togglePriorityCheck();
                      },
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                            20 + horizontalInset, 8, 20 + horizontalInset, 8),
                        child: Row(
                          children: [
                            Text(
                              context.watch<FirestoreNotifier>().priorityCheck
                                  ? "Priority"
                                  : "Latest",
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: themeService.onBackground(context),
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              context.watch<FirestoreNotifier>().priorityCheck
                                  ? CupertinoIcons.star
                                  : CupertinoIcons.time,
                              color: themeService
                                  .onBackground(context)
                                  .withValues(alpha: 0.8),
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalInset),
                  sliver: (searchController.text.trim().isNotEmpty)
                      ? () {
                          final snapshot =
                              context.watch<AlgoliaNotifier>().snapshot;
                          if (snapshot?.empty ?? false) {
                            // logger.e(snapshot.error);
                            return const ErrorSliver();
                          }
                          if (snapshot?.hits.isNotEmpty ?? false) {
                            return SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (BuildContext context, int index) {
                                  if (index == (snapshot?.hits.length ?? 0)) {
                                    return const SizedBox(
                                      height: 100,
                                      width: 100,
                                    );
                                  }
                                  final bool? download = snapshot
                                      ?.hits[index].data['url']
                                      .toString()
                                      .toLowerCase()
                                      .contains(".pdf");
                                  final Map? map = snapshot?.hits[index].data;
                                  return NoticeTile(
                                    key: ValueKey(map?['title']),
                                    download: download ?? false,
                                    document: Notice.fromJson(
                                        map as Map<String, dynamic>),
                                  );
                                },
                                childCount: (snapshot?.hits.length ?? 0) + 1,
                              ),
                            );
                          }
                          return const LoadingSliver();
                        }()
                      : StreamBuilder<List<Notice>>(
                          stream:
                              context.watch<FirestoreNotifier>().noticesStream,
                          builder: (BuildContext context,
                              AsyncSnapshot<List<Notice>> snapshot) {
                            if (snapshot.hasData) {
                              _cachedNotices = snapshot.data;
                            }
                            if (snapshot.hasError && _cachedNotices == null) {
                              logger.e(snapshot.error);
                              return const ErrorSliver();
                            }
                            if (_cachedNotices != null) {
                              final data = _cachedNotices!;
                              if (data.length != _lastAutoLoadLength) {
                                WidgetsBinding.instance
                                    .addPostFrameCallback((_) {
                                  if (!mounted) return;
                                  if (controller.hasClients &&
                                      controller.position.maxScrollExtent ==
                                          0) {
                                    setState(() =>
                                        _lastAutoLoadLength = data.length);
                                    context
                                        .read<FirestoreNotifier>()
                                        .loadMore();
                                  } else {
                                    _lastAutoLoadLength = data.length;
                                  }
                                });
                              }
                              return SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (BuildContext context, int index) {
                                    if (index == data.length) {
                                      return const SizedBox(
                                        height: 100,
                                        width: 100,
                                        child: Center(
                                          child: CupertinoActivityIndicator(
                                            animating: true,
                                            radius: 14,
                                          ),
                                        ),
                                      );
                                    }
                                    final bool download = data[index]
                                            .url
                                            .toString()
                                            .toLowerCase()
                                            .contains(".pdf");
                                    return NoticeTile(
                                      key: ValueKey(data[index].title),
                                      download: download,
                                      document: data[index],
                                    );
                                  },
                                  childCount: data.length + 1,
                                ),
                              );
                            }
                            return const LoadingSliver();
                          },
                        ),
                )
              ],
            ),
            GoToTopFAB(
              showFab: showFab,
              onFABPressed: onFABPressed,
            ),
          ],
        ),
      ),
    );
  }
}
