import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_typography.dart';
import '../core/utils/platform_helper.dart';
import '../models/connection_state.dart';
import '../providers/ble_provider.dart';
import '../providers/connection_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/update_provider.dart';
import '../services/tray/system_tray_service.dart';
import '../services/updater/update_service.dart';
import '../widgets/common/status_pill.dart';
import '../widgets/common/stripx_logo.dart';
import '../widgets/desktop/desktop_title_bar.dart';
import '../widgets/updater/update_banner.dart';
import '../widgets/updater/update_modal.dart';
import 'connection_screen.dart';
import 'dashboard_screen.dart';
import 'scenes_screen.dart';
import 'settings_screen.dart';

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  int _selectedIndex = 0;

  static const _screens = [
    DashboardScreen(),
    ConnectionScreen(),
    ScenesScreen(),
    DashboardScreen(effects: true),
    SettingsScreen(),
  ];

  static const _navItems = [
    _NavItem('Control', Icons.tune, Icons.tune),
    _NavItem('Devices', Icons.devices_outlined, Icons.devices),
    _NavItem('Scenes', Icons.auto_awesome_outlined, Icons.auto_awesome),
    _NavItem('Effects', Icons.graphic_eq, Icons.graphic_eq),
    _NavItem('Settings', Icons.settings_outlined, Icons.settings),
  ];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final desktopLayout = PlatformHelper.isDesktop && width >= 920;
    final connection = ref.watch(connectionProvider);
    final ble = ref.watch(bleProvider);
    final update = ref.watch(updateProvider);
    final updateNotifier = ref.read(updateProvider.notifier);
    final settings = ref.watch(settingsProvider);
    final connected = connection.isConnected || ble.isConnected;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.background,
          body: Column(
            children: [
              if (PlatformHelper.isDesktop)
                DesktopTitleBar(
                  showTrayButton: !settings.minimizeToTray,
                  onMinimizeToTray: () => SystemTrayService().minimizeToTray(),
                ),
              UpdateBanner(
                updateState: update,
                onOpenModal: updateNotifier.showModal,
                onQuickAction: () =>
                    update.status == UpdateStatus.readyToInstall
                    ? updateNotifier.applyUpdate()
                    : updateNotifier.downloadUpdate(),
                onDismiss: updateNotifier.dismissBanner,
              ),
              Expanded(
                child: desktopLayout
                    ? Row(
                        children: [
                          _desktopSidebar(connected, update, updateNotifier),
                          Expanded(
                            child: Container(
                              decoration: const BoxDecoration(
                                color: Color(0xFF0E1219),
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(14),
                                ),
                                border: Border(
                                  top: BorderSide(color: AppColors.border),
                                  left: BorderSide(color: AppColors.border),
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 150),
                                child: KeyedSubtree(
                                  key: ValueKey(_selectedIndex),
                                  child: _screens[_selectedIndex],
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          _mobileHeader(
                            connection.status,
                            connection.pingMs,
                            ble.isConnected,
                          ),
                          Expanded(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 150),
                              child: KeyedSubtree(
                                key: ValueKey(_selectedIndex),
                                child: _screens[_selectedIndex],
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
          bottomNavigationBar: desktopLayout ? null : _mobileNavigation(),
        ),
        if (update.isModalVisible)
          UpdateModal(
            updateState: update,
            onDownload: updateNotifier.downloadUpdate,
            onApply: updateNotifier.applyUpdate,
            onClose: updateNotifier.hideModal,
          ),
      ],
    );
  }

  Widget _desktopSidebar(
    bool connected,
    UpdateState update,
    UpdateNotifier updateNotifier,
  ) => Container(
    width: 252,
    color: AppColors.background,
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 2, 8, 28),
          child: Row(
            children: [
              const StripXLogo(size: 36),
              const SizedBox(width: 13),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'STRIPX',
                    style: AppTypography.titleLarge.copyWith(
                      fontSize: 23,
                      height: 1.05,
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: const Text(
                      'LIGHT CONTROL',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        for (var i = 0; i < _navItems.length; i++) _desktopNavItem(i),
        const Spacer(),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: connected ? AppColors.success : AppColors.textTertiary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      connected ? 'Connected' : 'Ready when you are',
                      style: AppTypography.bodyMuted.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      connected ? 'Sync is active' : 'No active device',
                      style: AppTypography.caption.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: () {
              if (update.hasUpdate) {
                updateNotifier.showModal();
              } else {
                updateNotifier.checkForUpdates(quiet: false);
                setState(() => _selectedIndex = 4);
              }
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: update.hasUpdate ? AppColors.accent : AppColors.border,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppConstants.appVersionTag,
                    style: AppTypography.body.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    update.status == UpdateStatus.checking
                        ? 'Checking…'
                        : update.hasUpdate
                        ? 'Update ready'
                        : 'Updates',
                    style: AppTypography.bodyMuted.copyWith(
                      fontSize: 13.5,
                      color: update.hasUpdate
                          ? AppColors.accent
                          : AppColors.textSecondary,
                      fontWeight: update.hasUpdate
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _desktopNavItem(int index) {
    final item = _navItems[index];
    final selected = _selectedIndex == index;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: () => setState(() => _selectedIndex = index),
          borderRadius: BorderRadius.circular(11),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 190),
            curve: Curves.easeOutCubic,
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: selected ? AppColors.surfaceHighlight : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: selected ? AppColors.borderHover : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  child: Icon(
                    selected ? item.activeIcon : item.icon,
                    key: ValueKey(selected),
                    size: 22,
                    color: selected
                        ? AppColors.accent
                        : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 14),
                Text(
                  item.label,
                  style: AppTypography.body.copyWith(
                    fontSize: 15.5,
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
                if (selected) ...[
                  const Spacer(),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _mobileHeader(
    ConnectionStatus status,
    int pingMs,
    bool bleConnected,
  ) => Container(
    decoration: const BoxDecoration(
      color: AppColors.surface,
      border: Border(bottom: BorderSide(color: AppColors.border)),
    ),
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Row(
          children: [
            const StripXLogo(size: 26),
            const SizedBox(width: 10),
            Text(
              'STRIPX',
              style: AppTypography.titleMedium.copyWith(
                letterSpacing: 1,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
            if (bleConnected) ...[
              const Icon(
                Icons.bluetooth_connected,
                size: 14,
                color: AppColors.accent,
              ),
              const SizedBox(width: 5),
            ],
            StatusPill(status: status, pingMs: pingMs),
          ],
        ),
      ),
    ),
  );

  Widget _mobileNavigation() => Container(
    decoration: const BoxDecoration(
      color: AppColors.surface,
      border: Border(top: BorderSide(color: AppColors.border)),
    ),
    child: SafeArea(
      top: false,
      child: NavigationBar(
        height: 66,
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.accentMuted,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          for (final item in _navItems)
            NavigationDestination(
              icon: Icon(item.icon),
              selectedIcon: Icon(item.activeIcon),
              label: item.label,
            ),
        ],
      ),
    ),
  );
}

class _NavItem {
  const _NavItem(this.label, this.icon, this.activeIcon);
  final String label;
  final IconData icon;
  final IconData activeIcon;
}
