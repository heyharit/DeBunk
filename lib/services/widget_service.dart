import 'package:home_widget/home_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:bunkmate/providers/attendance_provider.dart';

class WidgetService {
  static const String androidWidgetName = 'DeBunkWidgetProvider';
  static const String iOSWidgetName = 'DeBunkWidget';

  static Future<void> init() async {
    // Set the app group id for iOS
    await HomeWidget.setAppGroupId('group.com.themadbrogrammers.bunkmate');
  }

  static Future<void> updateWidgetData(CalculationResult result) async {
    try {
      final bufferHours = result.maxDroppableHours;
      final requiredHours = result.requiredToAttend;
      
      String title = '';
      String subtitle = '';
      String state = 'warning';

      if (requiredHours > 0) {
        title = 'DANGER ZONE';
        subtitle = 'Attend next $requiredHours classes';
        state = 'danger';
      } else if (bufferHours > 0) {
        title = 'SAFE TO BUNK';
        subtitle = 'You have $bufferHours safe skips left';
        state = 'safe';
      } else {
        title = 'NO BUFFER';
        subtitle = 'Zero skips remaining';
        state = 'warning';
      }

      // Save data for the widget to read
      await HomeWidget.saveWidgetData<String>('widget_title', title);
      await HomeWidget.saveWidgetData<String>('widget_subtitle', subtitle);
      await HomeWidget.saveWidgetData<String>('widget_state', state);
      
      // Tell OS to update the widgets
      await HomeWidget.updateWidget(
        name: androidWidgetName,
        iOSName: iOSWidgetName,
      );
      
    } catch (e) {
      debugPrint('Error updating home widget: $e');
    }
  }
}
