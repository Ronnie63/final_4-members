import 'package:flutter/material.dart';

class RefreshableStreamBody extends StatefulWidget {
  const RefreshableStreamBody({
    required this.onRefresh,
    required this.builder,
    super.key,
  });

  final Future<void> Function() onRefresh;
  final Widget Function(BuildContext context, ScrollController controller)
  builder;

  @override
  State<RefreshableStreamBody> createState() => _RefreshableStreamBodyState();
}

class _RefreshableStreamBodyState extends State<RefreshableStreamBody> {
  static const _showButtonAfter = 300.0;
  final _scrollController = ScrollController();
  bool _showScrollToTop = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateScrollToTopVisibility);
  }

  void _updateScrollToTopVisibility() {
    final shouldShow =
        _scrollController.hasClients &&
        _scrollController.offset > _showButtonAfter;
    if (shouldShow != _showScrollToTop) {
      setState(() => _showScrollToTop = shouldShow);
    }
  }

  void _scrollToTop() {
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_updateScrollToTopVisibility)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RefreshIndicator(
          onRefresh: widget.onRefresh,
          child: widget.builder(context, _scrollController),
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: IgnorePointer(
            ignoring: !_showScrollToTop,
            child: AnimatedOpacity(
              opacity: _showScrollToTop ? 1 : 0,
              duration: const Duration(milliseconds: 180),
              child: FloatingActionButton.small(
                tooltip: 'Scroll to top',
                onPressed: _scrollToTop,
                child: const Icon(Icons.arrow_upward),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
