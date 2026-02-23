import 'package:flutter/material.dart';
import 'package:smart_task_manager/core/services/connectivity_service.dart';

class OfflineBanner extends StatelessWidget {
  final ConnectivityStatus? connectivity;

  const OfflineBanner({super.key, this.connectivity});

  @override
  Widget build(BuildContext context) {
    if (connectivity != ConnectivityStatus.isDisconnected) {
      return const SizedBox.shrink();
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.9),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(12),
          bottomRight: Radius.circular(12),
        ),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.wifi_off, size: 16, color: Colors.white),
          SizedBox(width: 8),
          Text(
            'Offline Mode - Local Storage Active',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
