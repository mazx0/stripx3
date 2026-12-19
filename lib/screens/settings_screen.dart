import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_typography.dart';
import '../core/utils/platform_helper.dart';
import '../providers/settings_provider.dart';
import '../providers/update_provider.dart';
import '../services/audio/audio_service.dart';
import '../services/tray/system_tray_service.dart';
import '../widgets/common/minimalist_card.dart';

/// Application configuration and preferences screen.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  Widget _buildSettingSwitch({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.body),
                const SizedBox(height: 2),
                Text(subtitle, style: AppTypography.caption),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);
    final updateNotifier = ref.read(updateProvider.notifier);
    final updateState = ref.watch(updateProvider);
    final isDesktop = PlatformHelper.isDesktop;
    final horizontalPadding = isDesktop ? 32.0 : 16.0;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: isDesktop ? 28 : 16,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Settings',
                  style: AppTypography.titleLarge.copyWith(
                    fontSize: isDesktop ? 32 : 25,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Preferences, audio input, and app updates',
                  style: AppTypography.bodyMuted,
                ),
                const SizedBox(height: 16),

                // Background & System Tray (Desktop Only)
                if (PlatformHelper.isWindows) ...[
                  MinimalistCard(
                    title: 'WINDOWS BACKGROUND RUNNER',
                    child: Column(
                      children: [
                        _buildSettingSwitch(
                          title: 'Minimize to System Tray on Close',
                          subtitle: 'Clicking the window close button will hide StripX to the taskbar notification tray',
                          value: settings.minimizeToTray,
                          onChanged: (val) {
                            settingsNotifier.setMinimizeToTray(val);
                            SystemTrayService().updateMinimizeToTrayPreference(
                              val,
                            );
                          },
                        ),
                        const Divider(),
                        _buildSettingSwitch(
                          title: 'Auto-Start Host on Launch',
                          subtitle: 'Automatically start the local WebSocket server when the Windows app starts',
                          value: settings.autoStartHost,
                          onChanged: (val) =>
                              settingsNotifier.setAutoStartHost(val),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Auto-Updater Settings
                MinimalistCard(
                  title: 'AUTO-UPDATE SYSTEM',
                  trailing: ElevatedButton.icon(
                    icon: const Icon(Icons.sync, size: 14, color: Colors.black),
                    label: const Text(
                      'Check Now',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      elevation: 0,
                    ),
                    onPressed: () =>
                        updateNotifier.checkForUpdates(quiet: false),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSettingSwitch(
                        title: 'Quiet Startup Update Check',
                        subtitle: 'Check GitHub Releases and download verified updates on startup',
                        value: settings.autoUpdateCheck,
                        onChanged: (val) =>
                            settingsNotifier.setAutoUpdateCheck(val),
                      ),
                      if (updateState.statusMessage != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          updateState.statusMessage!,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Audio Hardware Configuration
                MinimalistCard(
                  title: 'AUDIO HARDWARE & INPUT DEVICE',
                  trailing: IconButton(
                    icon: const Icon(Icons.refresh, size: 16),
                    tooltip: 'Rescan Audio Devices',
                    color: AppColors.textTertiary,
                    onPressed: () {
                      final storage = ref.read(storageServiceProvider);
                      AudioService().loadDevices(
                        storage.getSelectedAudioDeviceId(),
                      );
                    },
                    constraints: const BoxConstraints(
                      minWidth: 28,
                      minHeight: 28,
                    ),
                    padding: EdgeInsets.zero,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select which microphone or audio source StripX listens to for the Audio Sync pattern.',
                        style: AppTypography.bodyMuted,
                      ),
                      const SizedBox(height: 12),
                      ValueListenableBuilder<List<InputDevice>>(
                        valueListenable: AudioService().devicesNotifier,
                        builder: (context, devices, _) {
                          final selected = AudioService().selectedDevice;
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: selected?.id,
                                hint: Text(
                                  devices.isEmpty
                                      ? 'Default System Audio Input'
                                      : 'Select Audio Source...',
                                  style: AppTypography.bodyMuted,
                                ),
                                isExpanded: true,
                                dropdownColor: AppColors.surfaceElevated,
                                icon: const Icon(
                                  Icons.keyboard_arrow_down,
                                  color: AppColors.textSecondary,
                                  size: 18,
                                ),
                                items: [
                                  const DropdownMenuItem<String>(
                                    value: null,
                                    child: Text(
                                      'Default System Audio Input',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  ...devices.map((d) {
                                    return DropdownMenuItem<String>(
                                      value: d.id,
                                      child: Text(
                                        d.label.isNotEmpty
                                            ? d.label
                                            : 'Device ${d.id}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: AppColors.textPrimary,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    );
                                  }),
                                ],
                                onChanged: (selectedId) async {
                                  InputDevice? chosen;
                                  if (selectedId != null) {
                                    final matches = devices.where(
                                      (d) => d.id == selectedId,
                                    );
                                    if (matches.isNotEmpty)
                                      chosen = matches.first;
                                  }
                                  await AudioService().setInputDevice(chosen);
                                  if (selectedId != null) {
                                    ref
                                        .read(storageServiceProvider)
                                        .setSelectedAudioDeviceId(selectedId);
                                  }
                                  setState(() {});
                                },
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceHighlight.withAlpha(80),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.border.withAlpha(120),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.info_outline,
                              size: 14,
                              color: AppColors.accent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Tip: To sync with PC speakers/music (Spotify, YouTube, Games), select "Stereo Mix" or "Virtual Cable" as your audio source.',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.textSecondary,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                MinimalistCard(
                  title: 'ABOUT STRIPX',
                  child: Column(
                    children: [
                      _buildSpecRow(
                        'App version',
                        AppConstants.appVersionTag,
                      ),
                      _buildSpecRow(
                        'Update source',
                        'github.com/mazx0/stripx3/releases',
                      ),
                      _buildSpecRow(
                        'Local sync',
                        'WebSocket :${AppConstants.defaultWsPort}',
                      ),
                      _buildSpecRow(
                        'Host discovery',
                        'UDP :${AppConstants.defaultUdpPort}',
                      ),
                      _buildSpecRow('Preferences', 'Stored on this device'),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSpecRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Text(value, style: AppTypography.mono.copyWith(fontSize: 12)),
        ],
      ),
    );
  }
}
