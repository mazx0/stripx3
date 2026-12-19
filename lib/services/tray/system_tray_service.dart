import 'dart:io';

import 'package:flutter/material.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/platform_helper.dart';

typedef OnTrayPowerToggleCallback = void Function();

/// Service managing Windows Desktop Window sizing and System Tray background running.
class SystemTrayService with TrayListener, WindowListener {
  static final SystemTrayService _instance = SystemTrayService._internal();
  factory SystemTrayService() => _instance;
  SystemTrayService._internal();

  bool _initialized = false;
  bool _trayReady = false;
  bool _minimizeToTrayOnClose = true;
  OnTrayPowerToggleCallback? onTrayPowerToggle;

  bool get isSupported => PlatformHelper.isWindows;

  /// Initialize Window and System Tray for Windows Desktop
  Future<void> init({bool minimizeToTray = true}) async {
    if (!isSupported || _initialized) return;
    _minimizeToTrayOnClose = minimizeToTray;

    try {
      await windowManager.ensureInitialized();

      const windowOptions = WindowOptions(
        size: Size(
          AppConstants.desktopDefaultWidth,
          AppConstants.desktopDefaultHeight,
        ),
        minimumSize: Size(
          AppConstants.desktopMinWidth,
          AppConstants.desktopMinHeight,
        ),
        center: true,
        backgroundColor: AppColors.background,
        skipTaskbar: false,
        titleBarStyle: TitleBarStyle.hidden,
        windowButtonVisibility: false,
        title: AppConstants.appName,
      );

      await windowManager.waitUntilReadyToShow(windowOptions, () async {
        await windowManager.show();
        if (await windowManager.isMinimized()) await windowManager.restore();
        await windowManager.focus();
      });

      // A failed tray setup must never leave the app unable to close.
      trayManager.addListener(this);
      _trayReady = await _setupTray();
      if (_trayReady) {
        await windowManager.setPreventClose(true);
        windowManager.addListener(this);
      } else {
        trayManager.removeListener(this);
        await windowManager.setPreventClose(false);
        try {
          await trayManager.destroy();
        } catch (_) {}
      }

      _initialized = true;
    } catch (_) {
      // Never strand the app when a tray or window plugin is unavailable.
      trayManager.removeListener(this);
      windowManager.removeListener(this);
      try {
        await windowManager.setPreventClose(false);
      } catch (_) {}
      try {
        await trayManager.destroy();
      } catch (_) {}
      _trayReady = false;
    }
  }

  void updateMinimizeToTrayPreference(bool value) {
    _minimizeToTrayOnClose = value;
  }

  Future<bool> _setupTray() async {
    try {
      final iconPath = Platform.isWindows
          ? 'assets/icons/tray_icon.ico'
          : 'assets/icons/app_icon.png';
      await trayManager.setIcon(iconPath);
      await trayManager.setToolTip('StripX');

      final menu = Menu(
        items: [
          MenuItem(key: 'show_window', label: 'Show StripX'),
          MenuItem(key: 'toggle_power', label: 'Toggle Power'),
          MenuItem.separator(),
          MenuItem(key: 'exit_app', label: 'Exit StripX'),
        ],
      );

      await trayManager.setContextMenu(menu);
      return true;
    } catch (_) {
      return false;
    }
  }

  // --- WindowListener Events ---

  @override
  void onWindowClose() async {
    if (_trayReady && _minimizeToTrayOnClose) {
      await windowManager.hide();
    } else {
      await dispose();
      exit(0);
    }
  }

  // --- TrayListener Events ---

  @override
  void onTrayIconMouseDown() async {
    await restoreWindow();
  }

  @override
  void onTrayIconRightMouseDown() async {
    await trayManager.popUpContextMenu();
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) async {
    switch (menuItem.key) {
      case 'show_window':
        await restoreWindow();
        break;
      case 'toggle_power':
        onTrayPowerToggle?.call();
        break;
      case 'exit_app':
        await dispose();
        exit(0);
    }
  }

  Future<void> restoreWindow() async {
    try {
      final isVisible = await windowManager.isVisible();
      if (!isVisible) {
        await windowManager.show();
      }
      if (await windowManager.isMinimized()) await windowManager.restore();
      await windowManager.focus();
    } catch (_) {}
  }

  Future<void> minimizeToTray() async {
    try {
      await windowManager.hide();
    } catch (_) {}
  }

  Future<void> dispose() async {
    if (!isSupported) return;
    try {
      trayManager.removeListener(this);
      windowManager.removeListener(this);
      await trayManager.destroy();
    } catch (_) {}
  }
}
