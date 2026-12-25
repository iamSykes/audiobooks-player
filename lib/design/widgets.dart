export '../core/format.dart';

import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// A pressable area with the hover, press and focus states from the design.
class Pressable extends StatefulWidget {
  const Pressable({
    required this.onPressed,
    required this.child,
    this.radius = Corner.control,
    this.color,
    this.label,
    this.selected,
    super.key,
  });

  final VoidCallback onPressed;
  final Widget child;
  final double radius;
  final Color? color;

  /// Read by screen readers in place of the contents.
  final String? label;
  final bool? selected;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false, _hover = false, _focus = false;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final base = widget.color ?? Colors.transparent;
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.label,
      excludeSemantics: widget.label != null,
      onTap: widget.label == null ? null : widget.onPressed,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (v) => setState(() => _hover = v),
        onShowFocusHighlight: (v) => setState(() => _focus = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => widget.onPressed(),
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          onTapDown: (_) => setState(() => _down = true),
          onTapUp: (_) => setState(() => _down = false),
          onTapCancel: () => setState(() => _down = false),
          child: AnimatedScale(
            scale: _down && !still ? 0.97 : 1,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.radius + 3),
                border: _focus
                    ? Border.all(
                        color: context.colors.accent,
                        width: 2,
                        strokeAlign: BorderSide.strokeAlignOutside,
                      )
                    : null,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _hover && widget.color == null
                      ? context.colors.fill.withValues(alpha: 0.6)
                      : base,
                  borderRadius: BorderRadius.circular(widget.radius),
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppChip extends StatelessWidget {
  const AppChip({
    required this.label,
    required this.selected,
    required this.onPressed,
    this.opensMenu = false,
    super.key,
  });

  final String label;
  final bool selected, opensMenu;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onPressed,
    selected: selected,
    radius: Corner.pill,
    color: selected ? context.colors.accentSoft : context.colors.fill,
    child: Container(
      constraints: const BoxConstraints(minHeight: 36),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: context.type.subhead.copyWith(
              color: selected
                  ? context.colors.onAccentSoft
                  : context.colors.text,
            ),
          ),
          if (opensMenu)
            const Padding(
              padding: EdgeInsets.only(left: Space.s1),
              child: Icon(Symbols.expand_more_rounded, size: 18),
            ),
        ],
      ),
    ),
  );
}

class ThinProgress extends StatelessWidget {
  const ThinProgress(this.value, {super.key});
  final double value;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(Corner.pill),
    child: LinearProgressIndicator(
      value: value.clamp(0, 1).toDouble(),
      minHeight: 4,
      color: context.colors.accent,
      backgroundColor: context.colors.fillStrong,
      semanticsLabel: 'Listened',
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.message, {this.action, this.onAction, super.key});

  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(Space.s8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: context.type.body.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
          if (action != null)
            Padding(
              padding: const EdgeInsets.only(top: Space.s4),
              child: FilledButton(onPressed: onAction, child: Text(action!)),
            ),
        ],
      ),
    ),
  );
}

/// A chip that opens a list of choices.
class ChoiceMenu<T> extends StatelessWidget {
  const ChoiceMenu({
    required this.tooltip,
    required this.label,
    required this.active,
    required this.value,
    required this.options,
    required this.onSelected,
    super.key,
  });

  final String tooltip, label;
  final bool active;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: Space.s2),
    child: MenuAnchor(
      menuChildren: [
        for (final MapEntry(:key, value: text) in options.entries)
          MenuItemButton(
            onPressed: () => onSelected(key),
            leadingIcon: Icon(
              Symbols.check_rounded,
              size: 18,
              color: key == value ? context.colors.accent : Colors.transparent,
            ),
            child: Text(text),
          ),
      ],
      builder: (context, menu, _) => Semantics(
        hint: tooltip,
        child: AppChip(
          label: label,
          opensMenu: true,
          selected: active,
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        ),
      ),
    ),
  );
}

class SearchField extends StatelessWidget {
  const SearchField({
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.fieldKey,
    super.key,
  });

  final TextEditingController controller;
  final String hint;

  /// Also called, with nothing, when the search is cleared.
  final ValueChanged<String> onChanged;
  final Key? fieldKey;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => TextField(
      key: fieldKey,
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: context.type.callout,
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: context.colors.fill,
        hintText: hint,
        prefixIcon: const Icon(Symbols.search_rounded, size: 20),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Symbols.close_rounded, size: 18),
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
              ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Corner.control),
          borderSide: BorderSide.none,
        ),
      ),
    ),
  );
}

/// Lightweight pulsing skeleton placeholder with zero external dependencies.
class ShimmerBox extends StatefulWidget {
  const ShimmerBox({
    this.width,
    this.height,
    this.radius = Corner.coverGrid,
    super.key,
  });

  final double? width;
  final double? height;
  final double radius;

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) => Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: context.colors.fill.withValues(
          alpha: 0.45 + 0.45 * _controller.value,
        ),
        borderRadius: BorderRadius.circular(widget.radius),
      ),
    ),
  );
}
