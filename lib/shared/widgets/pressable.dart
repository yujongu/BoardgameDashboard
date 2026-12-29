import 'package:flutter/material.dart';

/// How long a state change takes, or nothing at all when the system asks for
/// reduced motion.
Duration stateMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : const Duration(milliseconds: 150);

/// A tap target that dims while it is held and is announced as a button, for
/// cards, chips and text links that have no Material surface to ripple on.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.onTap,
    required this.child,
    this.label,
    this.selected,
    this.minTarget = false,
  });

  /// Null draws the child as is and takes no taps.
  final VoidCallback? onTap;
  final Widget child;

  /// Spoken name, for a child that has no text of its own.
  final String? label;

  /// Announced state, for a child that is one of several choices.
  final bool? selected;

  /// Grows the tappable area of a small text link to at least 44×44.
  final bool minTarget;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool down) => setState(() => _down = down);

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      selected: widget.selected,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: enabled ? (_) => _set(true) : null,
        onTapUp: enabled ? (_) => _set(false) : null,
        onTapCancel: enabled ? () => _set(false) : null,
        child: AnimatedOpacity(
          opacity: enabled && _down ? 0.6 : 1,
          duration: stateMotion(context),
          curve: Curves.easeOut,
          child: widget.minTarget
              ? ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: widget.child,
                  ),
                )
              : widget.child,
        ),
      ),
    );
  }
}
