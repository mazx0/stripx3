import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/platform_helper.dart';

/// Solid opaque custom window title bar for desktop, matching the app background.
class DesktopTitleBar extends StatefulWidget {
  final bool showTrayButton;
  final VoidCallback? onMinimizeToTray;
  final VoidCallback? onClose;

  const DesktopTitleBar({
    super.key,
    this.showTrayButton = false,
    this.onMinimizeToTray,
    this.onClose,
  });

  @override
  State<DesktopTitleBar> createState() => _DesktopTitleBarState();
}

class _DesktopTitleBarState extends State<DesktopTitleBar> with WindowListener {
  bool _isMaximized = false;

  @override
  void initState() {
    super.initState();
    if (PlatformHelper.isDesktop) {
      windowManager.addListener(this);
      _syncMaximized();
    }
  }

  @override
  void dispose() {
    if (PlatformHelper.isDesktop) {
      windowManager.removeListener(this);
    }
    super.dispose();
  }

  Future<void> _syncMaximized() async {
    try {
      final isMax = await windowManager.isMaximized();
      if (mounted && isMax != _isMaximized) {
        setState(() => _isMaximized = isMax);
      }
    } catch (_) {}
  }

  @override
  void onWindowMaximize() {
    if (mounted) setState(() => _isMaximized = true);
  }

  @override
  void onWindowUnmaximize() {
    if (mounted) setState(() => _isMaximized = false);
  }

  Future<void> _toggleMaximize() async {
    if (await windowManager.isMaximized()) {
      await windowManager.unmaximize();
    } else {
      await windowManager.maximize();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!PlatformHelper.isDesktop) return const SizedBox.shrink();

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onDoubleTap: _toggleMaximize,
      child: Material(
        color: AppColors.background,
        child: Container(
          height: 36,
          width: double.infinity,
          color: AppColors.background,
          child: Row(
            children: [
              Expanded(
                child: DragToMoveArea(
                  child: Container(
                    height: double.infinity,
                    color: AppColors.background,
                    padding: const EdgeInsets.only(left: 14),
                    alignment: Alignment.centerLeft,
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          AppConstants.appName,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textTertiary,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (widget.showTrayButton && widget.onMinimizeToTray != null)
                _CaptionButton(
                  icon: Icons.vertical_align_bottom_rounded,
                  tooltip: 'Minimize to tray',
                  onTap: widget.onMinimizeToTray,
                ),
              _CaptionButton(
                icon: Icons.remove_rounded,
                tooltip: 'Minimize',
                onTap: () => windowManager.minimize(),
              ),
              _CaptionButton(
                icon: _isMaximized
                    ? Icons.filter_none_rounded
                    : Icons.crop_square_rounded,
                iconSize: _isMaximized ? 12 : 14,
                tooltip: _isMaximized ? 'Restore' : 'Maximize',
                onTap: _toggleMaximize,
              ),
              _CaptionButton(
                icon: Icons.close_rounded,
                iconSize: 16,
                tooltip: 'Close',
                isClose: true,
                onTap: widget.onClose ?? () => windowManager.close(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CaptionButton extends StatefulWidget {
  final IconData icon;
  final double iconSize;
  final String tooltip;
  final VoidCallback? onTap;
  final bool isClose;

  const _CaptionButton({
    required this.icon,
    this.iconSize = 15,
    required this.tooltip,
    required this.onTap,
    this.isClose = false,
  });

  @override
  State<_CaptionButton> createState() => _CaptionButtonState();
}

class _CaptionButtonState extends State<_CaptionButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bgColor = _hovered
        ? (widget.isClose ? const Color(0xFFE81123) : AppColors.surfaceElevated)
        : AppColors.background;
    final fgColor = _hovered
        ? Colors.white
        : AppColors.textSecondary;

    return Tooltip(
      message: widget.tooltip,
      waitDuration: const Duration(milliseconds: 500),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Container(
            width: 46,
            height: 36,
            color: bgColor,
            alignment: Alignment.center,
            child: Icon(widget.icon, size: widget.iconSize, color: fgColor),
          ),
        ),
      ),
    );
  }
}
