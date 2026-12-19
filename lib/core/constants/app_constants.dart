/// Application-wide constants, network defaults, and timing parameters.
class AppConstants {
  AppConstants._();

  static const String appName = 'StripX';
  static const String appVersion = '0.2';
  static const String appVersionTag = '0.2v';
  static const int appBuildNumber = 2;

  // Network Ports
  static const int defaultWsPort = 8765;
  static const int defaultUdpPort = 41235;

  // Desktop Window Dimensions
  static const double desktopDefaultWidth = 1280;
  static const double desktopDefaultHeight = 760;
  static const double desktopMinWidth = 1040;
  static const double desktopMinHeight = 680;

  // Performance & Network Timers
  static const int pingIntervalMs = 2500;
  static const int sliderThrottleMs =
      35; // ~28 fps network rate while keeping 60fps UI
  static const int autoDiscoveryIntervalSec = 3;
  static const int reconnectBackoffMs = 2000;
  static const int maxRecentIps = 5;
  static const int maxLightingScenes = 32;

  // Storage Keys
  static const String keyRecentIps = 'stripx_recent_ips';
  static const String keyLastIp = 'stripx_last_ip';
  static const String keyLastPort = 'stripx_last_port';
  static const String keyAutoDiscover = 'stripx_auto_discover';
  static const String keyAutoUpdateCheck = 'stripx_auto_update_check';
  static const String keyMinimizeToTray = 'stripx_minimize_to_tray';
  static const String keyAutoStartHost = 'stripx_auto_start_host';
  static const String keyStripState = 'stripx_saved_strip_state';
  static const String keyLightingScenes = 'stripx_lighting_scenes';
  static const String keySavedBleDevices = 'stripx_saved_ble_devices';
  static const String keySelectedAudioDevice = 'stripx_selected_audio_device';
}
