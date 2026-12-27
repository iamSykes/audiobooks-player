import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';

/// A square cover, or a plain tile while there is none.
class Cover extends ConsumerStatefulWidget {
  const Cover({
    required this.itemId,
    required this.version,
    required this.hasCover,
    this.radius = Corner.coverGrid,
    this.heroTag,
    super.key,
  });

  final String itemId;
  final int version;
  final bool hasCover;
  final double radius;
  final Object? heroTag;

  @override
  ConsumerState<Cover> createState() => _CoverState();
}

class _CoverState extends ConsumerState<Cover> {
  Future<File?>? _file;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(Cover old) {
    super.didUpdateWidget(old);
    if (old.itemId != widget.itemId ||
        old.version != widget.version ||
        old.hasCover != widget.hasCover) {
      _load();
    }
  }

  void _load() => _file = widget.hasCover
      ? ref.read(sessionProvider)?.covers.get(widget.itemId, widget.version)
      : null;

  @override
  Widget build(BuildContext context) {
    final art = AspectRatio(
      aspectRatio: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.fill,
          borderRadius: BorderRadius.circular(widget.radius),
          boxShadow: const [
            BoxShadow(
              color: Color(0x2E000000),
              offset: Offset(0, 6),
              blurRadius: 16,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.radius),
          child: ColoredBox(
            color: context.colors.fill,
            child: FutureBuilder(
              future: _file,
              builder: (context, snapshot) {
                if (widget.hasCover &&
                    snapshot.connectionState == ConnectionState.waiting) {
                  return ShimmerBox(radius: widget.radius);
                }
                final file = snapshot.data;
                if (file == null) return _placeholder(context);
                return Image.file(
                  file,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  gaplessPlayback: true,
                  errorBuilder: (context, _, _) => _placeholder(context),
                );
              },
            ),
          ),
        ),
      ),
    );
    if (widget.heroTag == null) return art;
    return Hero(tag: widget.heroTag!, child: art);
  }

  Widget _placeholder(BuildContext context) => Center(
    child: Icon(
      Symbols.headphones_rounded,
      size: 36,
      color: context.colors.textTertiary,
    ),
  );
}

/// Subtle blurred top wash tinted by the currently loaded audiobook's cover.
/// Renders nothing when ambient glow is disabled or no book with a cover is loaded.
class AmbientCoverGlow extends ConsumerWidget {
  const AmbientCoverGlow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(ambientGlowProvider)) return const SizedBox.shrink();
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: 360,
      child: IgnorePointer(
        child: ListenableBuilder(
          listenable: session.player,
          builder: (context, _) {
            final item = session.player.book?.item;
            if (item == null || !item.hasCover) {
              return const SizedBox.shrink();
            }
            final dark = Theme.of(context).brightness == Brightness.dark;
            final opacity = dark ? 0.14 : 0.10;
            final canvas = context.colors.canvas;
            return FutureBuilder<File?>(
              future: session.covers.get(item.id, item.updatedAt),
              builder: (context, snapshot) {
                final file = snapshot.data;
                if (file == null) return const SizedBox.shrink();
                return ClipRect(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Opacity(
                        opacity: opacity,
                        child: ImageFiltered(
                          imageFilter: ui.ImageFilter.blur(
                            sigmaX: 48,
                            sigmaY: 48,
                          ),
                          child: Image.file(
                            file,
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                            gaplessPlayback: true,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              canvas.withValues(alpha: 0.05),
                              canvas.withValues(alpha: 0.65),
                              canvas,
                            ],
                            stops: const [0.0, 0.62, 1.0],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
