import 'package:flutter/material.dart';
import 'package:flutter_application_4/widgets/organisms/refreshable_stream_body.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('pull refreshes and scroll-to-top button returns to the start', (
    tester,
  ) async {
    late ScrollController controller;
    var refreshCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RefreshableStreamBody(
            onRefresh: () async {
              refreshCount++;
            },
            builder: (_, scrollController) {
              controller = scrollController;
              return ListView(
                controller: scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  for (var i = 0; i < 25; i++)
                    SizedBox(height: 100, child: Text('Item $i')),
                ],
              );
            },
          ),
        ),
      ),
    );

    final list = find.byType(ListView);
    await tester.drag(list, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(300));
    final scrollButton = find.byTooltip('Scroll to top');
    expect(scrollButton, findsOneWidget);

    await tester.tap(scrollButton);
    await tester.pumpAndSettle();
    expect(controller.offset, 0);

    await tester.drag(list, const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(refreshCount, 1);
  });
}
