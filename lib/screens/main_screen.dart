import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_typography.dart';
import '../core/utils/platform_helper.dart';
import '../models/connection_state.dart';
import '../providers/ble_provider.dart';
import '../providers/connection_provider.dart';
import '../providers/update_provider.dart';
import '../services/updater/update_service.dart';
import '../widgets/common/status_pill.dart';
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
    final connected = connection.isConnected || ble.isConnected;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.background,
          body: Column(
            children: [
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
                          _desktopSidebar(connected),
                          const VerticalDivider(
                            width: 1,
                            color: AppColors.border,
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

  Widget _desktopSidebar(bool connected) => Container(
    width: 208,
    color: AppColors.background,
    padding: const EdgeInsets.fromLTRB(14, 24, 14, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 8, 30),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  color: Colors.white,
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'STRIPX',
                    style: AppTypography.titleMedium.copyWith(
                      fontSize: 17,
                      letterSpacing: 1.3,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'LIGHT CONTROL',
                    style: AppTypography.caption.copyWith(
                      fontSize: 9,
                      letterSpacing: 1.15,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'WORKSPACE',
            style: AppTypography.caption.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.15,
              color: AppColors.textTertiary,
            ),
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < _navItems.length; i++) _desktopNavItem(i),
        const Spacer(),
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: connected ? AppColors.success : AppColors.textTertiary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      connected ? 'Connected' : 'Ready when you are',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      connected ? 'Sync is active' : 'No active device',
                      style: AppTypography.caption.copyWith(fontSize: 10),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'Desktop app  ·  ${PlatformHelper.isWindows ? 'Windows' : 'Linux / macOS'}',
            style: AppTypography.caption.copyWith(
              fontSize: 10,
              color: AppColors.textTertiary,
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
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: () => setState(() => _selectedIndex = index),
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 190),
            curve: Curves.easeOutCubic,
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: selected ? AppColors.surfaceHighlight : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? AppColors.border : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  child: Icon(
                    selected ? item.activeIcon : item.icon,
                    key: ValueKey(selected),
                    size: 19,
                    color: selected
                        ? AppColors.accent
                        : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  item.label,
                  style: AppTypography.body.copyWith(
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
                if (selected) ...[
                  const Spacer(),
                  Container(
                    width: 5,
                    height: 5,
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
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.bolt_rounded,
                size: 19,
                color: Colors.white,
              ),
            ),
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
