import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Slides the player up from the bottom, and lets a finger slide it away.
class PlayerRoute extends PageRoute<void> {
  PlayerRoute({required this.still, required this.builder})
    : super(fullscreenDialog: true);

  /// Whether the device is set to show less movement.
  final bool still;
  final WidgetBuilder builder;

  /// From the first drag on, the page is exactly where the finger puts it.
  bool _byHand = false;
  bool _dragging = false;

  @override
  Color? get barrierColor => null;
  @override
  String? get barrierLabel => null;
  @override
  bool get maintainState => true;
  @override
  Duration get transitionDuration => Duration(milliseconds: still ? 120 : 450);
  @override
  Duration get reverseTransitionDuration =>
      Duration(milliseconds: still && !_byHand ? 120 : 300);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => builder(context);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => AnimatedBuilder(
    animation: animation,
    child: child,
    builder: (context, child) {
      final at = animation.value;
      final curve = animation.status == AnimationStatus.reverse
          ? Curves.easeInCubic
          : Curves.easeOutCubic;
      return Opacity(
        opacity: still && !_byHand ? at : 1,
        child: FractionalTranslation(
          translation: Offset(
            0,
            _byHand
                ? 1 - at
                : still
                ? 0
                : 1 - curve.transform(at),
          ),
          child: child,
        ),
      );
    },
  );

  /// Moves the page by [part] of its height.
  void drag(double part) {
    final c = controller;
    if (c == null || !isCurrent) return;
    if (!_dragging) {
      // Not while it is still opening, or upwards from its place.
      if (!c.isCompleted || part <= 0) return;
      _dragging = _byHand = true;
    }
    c.value -= part;
  }

  /// [speed] is in pages per second, downwards.
  void release(double speed) {
    if (!_dragging) return;
    _dragging = false;
    final c = controller;
    if (c == null || !isCurrent) return;
    if (speed > 0.8 || (speed > -0.4 && c.value < 0.8)) {
      navigator?.pop();
    } else {
      c.animateTo(
        1,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }
}

/// Closes the player when it is swiped down. Lists in it scroll as usual.
class SwipeToClose extends StatelessWidget {
  const SwipeToClose({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context);
    if (route is! PlayerRoute) return child;
    double height() => context.size?.height ?? 1;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      excludeFromSemantics: true,
      supportedDevices: const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
      },
      onVerticalDragUpdate: (d) => route.drag(d.delta.dy / height()),
      onVerticalDragEnd: (d) =>
          route.release(d.velocity.pixelsPerSecond.dy / height()),
      onVerticalDragCancel: () => route.release(0),
      child: child,
    );
  }
}

/// Around the part of the player that scrolls when it does not fit. A pull that
/// begins at its top moves the page; scrolling back up to the top does not.
class PullToClose extends StatefulWidget {
  const PullToClose({required this.child, super.key});
  final Widget child;

  @override
  State<PullToClose> createState() => _PullToCloseState();
}

class _PullToCloseState extends State<PullToClose> {
  bool _fromTop = false;

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context);
    if (route is! PlayerRoute) return widget.child;
    double height() => MediaQuery.sizeOf(context).height;
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.axis != Axis.vertical) return false;
        switch (n) {
          case ScrollStartNotification(:final metrics):
            _fromTop = metrics.extentBefore == 0;
          case OverscrollNotification(:final overscroll, :final dragDetails?)
              when _fromTop && overscroll < 0:
            route.drag(dragDetails.delta.dy / height());
          case ScrollEndNotification(:final dragDetails):
            route.release((dragDetails?.primaryVelocity ?? 0) / height());
          default:
        }
        return false;
      },
      child: widget.child,
    );
  }
}
