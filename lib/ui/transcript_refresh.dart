import 'dart:async';

import 'package:flutter/material.dart';

/// Arms one refresh per pointer contact on a user drag beyond the trailing edge.
class TranscriptRefresh extends StatefulWidget {
  const TranscriptRefresh({
    super.key,
    required this.owner,
    required this.onRefresh,
    required this.child,
  });

  final Object owner;
  final VoidCallback? onRefresh;
  final Widget child;

  @override
  State<TranscriptRefresh> createState() => _TranscriptRefreshState();
}

class _TranscriptRefreshState extends State<TranscriptRefresh>
    with WidgetsBindingObserver {
  int? pointer;
  Timer? hold;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void cancel() {
    pointer = null;
    if (hold == null) return;
    hold!.cancel();
    setState(() => hold = null);
  }

  @override
  void didUpdateWidget(TranscriptRefresh oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.owner != oldWidget.owner || widget.onRefresh == null) cancel();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) cancel();
  }

  bool onScroll(ScrollNotification event) {
    if (pointer == null ||
        hold != null ||
        widget.onRefresh == null ||
        event.depth != 0 ||
        event.metrics.axisDirection != AxisDirection.down) {
      return false;
    }
    final pulled = event is OverscrollNotification &&
            event.dragDetails != null &&
            event.overscroll > 0 ||
        event is ScrollUpdateNotification &&
            event.dragDetails != null &&
            (event.scrollDelta ?? 0) > 0 &&
            event.metrics.pixels > event.metrics.maxScrollExtent;
    if (pulled) {
      setState(() {
        hold = Timer(const Duration(seconds: 2), () {
          cancel();
          widget.onRefresh?.call();
        });
      });
    }
    return false;
  }

  @override
  void dispose() {
    hold?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (event) {
          if (pointer == null) {
            pointer = event.pointer;
          } else {
            cancel();
          }
        },
        // Bouncing physics can absorb a small reversal without notifying the
        // scroll position. Observe the finger independently of scroll deltas.
        onPointerMove: (event) {
          if (hold != null && pointer == event.pointer && event.delta.dy > 0) {
            cancel();
          }
        },
        onPointerUp: (_) => cancel(),
        onPointerCancel: (_) => cancel(),
        child: NotificationListener<ScrollNotification>(
          onNotification: onScroll,
          child: Stack(fit: StackFit.expand, children: [
            widget.child,
            if (hold != null)
              Align(
                alignment: Alignment.bottomCenter,
                child: IgnorePointer(
                  child: Material(
                    color: Theme.of(context).colorScheme.surfaceContainerHigh,
                    child: const SizedBox(
                      width: double.infinity,
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text('Hold to refresh',
                            textAlign: TextAlign.center),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      );
}
