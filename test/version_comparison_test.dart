import 'package:flutter_test/flutter_test.dart';
import 'package:bunkmate/settings/settings_coordinator.dart';

void main() {
  group('SettingsCoordinator.isVersionGreater tests', () {
    test('standard patch bump', () {
      expect(SettingsCoordinator.isVersionGreater('1.3.8', '1.3.7'), isTrue);
      expect(SettingsCoordinator.isVersionGreater('1.3.7', '1.3.7'), isFalse);
      expect(SettingsCoordinator.isVersionGreater('1.3.6', '1.3.7'), isFalse);
    });

    test('minor and major bumps', () {
      expect(SettingsCoordinator.isVersionGreater('1.4.0', '1.3.7'), isTrue);
      expect(SettingsCoordinator.isVersionGreater('2.0.0', '1.3.7'), isTrue);
      expect(SettingsCoordinator.isVersionGreater('1.2.9', '1.3.0'), isFalse);
    });

    test('different lengths', () {
      expect(SettingsCoordinator.isVersionGreater('1.4', '1.3.7'), isTrue);
      expect(SettingsCoordinator.isVersionGreater('1.3.7.1', '1.3.7'), isTrue);
      expect(SettingsCoordinator.isVersionGreater('1.3', '1.3.7'), isFalse);
    });

    test('handles leading v and V', () {
      expect(SettingsCoordinator.isVersionGreater('v1.3.8', '1.3.7'), isTrue);
      expect(SettingsCoordinator.isVersionGreater('V2.0.0', '1.3.7'), isTrue);
      expect(SettingsCoordinator.isVersionGreater('v1.3.7', '1.3.7'), isFalse);
    });

    test('handles build metadata or pre-release tags', () {
      expect(SettingsCoordinator.isVersionGreater('1.3.8+38', '1.3.7'), isTrue);
      expect(SettingsCoordinator.isVersionGreater('1.3.8-beta', '1.3.7'), isTrue);
      expect(SettingsCoordinator.isVersionGreater('1.3.7+38', '1.3.7'), isFalse);
    });

    test('empty or invalid versions return false', () {
      expect(SettingsCoordinator.isVersionGreater('', '1.3.7'), isFalse);
      expect(SettingsCoordinator.isVersionGreater('1.3.8', ''), isFalse);
      expect(SettingsCoordinator.isVersionGreater('', ''), isFalse);
    });
  });
}
