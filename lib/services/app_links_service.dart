import 'dart:async';
import 'package:flutter/material.dart';
import 'package:app_links/app_links.dart';
import 'package:bunkmate/widgets/bunk_pass_widget.dart';
import 'package:bunkmate/providers/attendance_provider.dart';
import 'package:provider/provider.dart';

class AppLinksService {
  late AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSubscription;

  void init(BuildContext context) {
    _appLinks = AppLinks();

    // Handle incoming links while app is open
    _linkSubscription = _appLinks.uriLinkStream.listen((uri) {
      _handleDeepLink(context, uri);
    });
    
    // Handle app launched from deep link
    _appLinks.getInitialLink().then((uri) {
      if (uri != null) {
        _handleDeepLink(context, uri);
      }
    });
  }

  void _handleDeepLink(BuildContext context, Uri uri) {
    if (uri.scheme == 'debunk' && uri.host == 'ask') {
      // Example: debunk://ask
      final provider = context.read<AttendanceProvider>();
      
      // We can just show the flex card / status directly as a modal
      if (provider.rawData.isNotEmpty) {
        showDialog(
          context: context,
          builder: (context) => Dialog(
            backgroundColor: Colors.transparent,
            child: BunkPassWidget(
              bufferHours: provider.result.maxDroppableHours,
              requiredHours: provider.result.requiredToAttend,
              currentPercentage: provider.result.currentPercentage,
              targetPercentage: provider.targetPercentage,
            ),
          ),
        );
      }
    }
  }

  void dispose() {
    _linkSubscription?.cancel();
  }
}
