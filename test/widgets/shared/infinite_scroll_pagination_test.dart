import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/widgets/shared/infinite_scroll_listener.dart';

void main() {
  group('InfiniteScrollListener and pagination views', () {
    testWidgets(
      'InfiniteScrollListener triggers loadMore within 200px threshold before exact bottom',
      (tester) async {
        final scrollController = ScrollController();
        addTearDown(scrollController.dispose);
        var loadMoreCalls = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                height: 300,
                child: InfiniteScrollListener(
                  scrollController: scrollController,
                  hasMore: true,
                  isLoading: false,
                  isLoadingMore: false,
                  loadMoreFailed: false,
                  onLoadMore: () => loadMoreCalls++,
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: 20,
                    itemBuilder: (_, i) =>
                        SizedBox(height: 50, child: Text('Item $i')),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(loadMoreCalls, 0);

        // maxScrollExtent = 20 * 50 - 300 = 700. Jump to 550 (within 200px threshold, not at 700)
        scrollController.jumpTo(550);
        await tester.pump();

        expect(loadMoreCalls, 1);
      },
    );

    testWidgets(
      'InfiniteScrollListener triggers loadMore when viewport resizes taller via ScrollMetricsNotification',
      (tester) async {
        tester.view.physicalSize = const Size(800, 300);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final scrollController = ScrollController();
        addTearDown(scrollController.dispose);
        var loadMoreCalls = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: InfiniteScrollListener(
                scrollController: scrollController,
                hasMore: true,
                isLoading: false,
                isLoadingMore: false,
                loadMoreFailed: false,
                onLoadMore: () => loadMoreCalls++,
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: 8,
                  itemBuilder: (_, i) =>
                      SizedBox(height: 80, child: Text('Row $i')),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        // 8 * 80 = 640 > 300, maxScrollExtent = 340 > 200 -> should not fire yet
        expect(loadMoreCalls, 0);

        // Resize window taller than content (640 < 1000 -> maxScrollExtent == 0)
        tester.view.physicalSize = const Size(800, 1000);
        await tester.pumpAndSettle();

        expect(loadMoreCalls, 1);
      },
    );
  });
}
