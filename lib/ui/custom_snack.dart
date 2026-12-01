import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'colors.dart';

enum SnackBarType {
  success,
  noInternet,
  connection,
  invalidEmail,
  invalidPassword,
  authError,
}

class CustomSnackBar {
  static void show(
      BuildContext context, {
        required String message,
        SnackBarType type = SnackBarType.authError,
      }) {
    final overlay = Overlay.of(context, rootOverlay: true);
    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (context) => _AnimatedSnackBar(
        message: message,
        type: type,
        onClose: () {
          if (entry.mounted) entry.remove();
        },
      ),
    );

    overlay.insert(entry);
  }
}

class _AnimatedSnackBar extends StatefulWidget {
  final String message;
  final SnackBarType type;
  final VoidCallback onClose;

  const _AnimatedSnackBar({
    required this.message,
    required this.type,
    required this.onClose,
  });

  @override
  State<_AnimatedSnackBar> createState() => _AnimatedSnackBarState();
}

class _AnimatedSnackBarState extends State<_AnimatedSnackBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _offsetAnimation;

  Color get _color {
    switch (widget.type) {
      case SnackBarType.noInternet:
        return const Color(0xFFFFB300);

      case SnackBarType.success:
        return const Color(0xFF2E9D62);

      case SnackBarType.connection:
      case SnackBarType.invalidEmail:
      case SnackBarType.invalidPassword:
      case SnackBarType.authError:
        return const Color(0xFFC62828);
    }
  }

  IconData get _icon {
    switch (widget.type) {
      case SnackBarType.success:
        return Icons.check_circle_outline;

      case SnackBarType.noInternet:
        return Icons.wifi_off_rounded;

      case SnackBarType.connection:
        return Icons.cloud_off_rounded;

      case SnackBarType.invalidEmail:
        return Icons.alternate_email_rounded;

      case SnackBarType.invalidPassword:
        return Icons.lock_outline_rounded;

      case SnackBarType.authError:
        return Icons.error_outline_rounded;
    }
  }

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
      reverseDuration: const Duration(milliseconds: 300),
    );

    _offsetAnimation = Tween<Offset>(
      begin: const Offset(0, -1.5),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.elasticOut,
        reverseCurve: Curves.easeInQuad,
      ),
    );

    _showAndDismiss();
  }

  Future<void> _showAndDismiss() async {
    await _controller.forward();

    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;

    await _controller.reverse();

    if (mounted) widget.onClose();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = MyColors().isDark(context);

    return Positioned(
      top: MediaQuery.of(context).padding.top + 10,
      left: 20,
      right: 20,
      child: Material(
        color: Colors.transparent,
        child: SlideTransition(
          position: _offsetAnimation,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              color: widget.type == SnackBarType.success
                  ? (isDark ? MyColors().darkCard : Colors.white)
                  : _color,
              borderRadius: BorderRadius.circular(100),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: widget.type == SnackBarType.success
                        ? _color.withOpacity(0.12)
                        : Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _icon,
                    color: widget.type == SnackBarType.success
                        ? _color
                        : Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.message,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: widget.type == SnackBarType.success
                          ? (isDark ? Colors.white : Colors.black87)
                          : Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}