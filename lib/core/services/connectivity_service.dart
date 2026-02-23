import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ConnectivityStatus { isConnected, isDisconnected, notDetermined }

class ConnectivityService {
  final Connectivity _connectivity = Connectivity();

  Stream<ConnectivityStatus> get connectivityStream =>
      _connectivity.onConnectivityChanged.map((results) {
        // results is a List<ConnectivityResult> in newer versions of connectivity_plus
        if (results.isEmpty || results.contains(ConnectivityResult.none)) {
          return ConnectivityStatus.isDisconnected;
        }
        return ConnectivityStatus.isConnected;
      });

  Future<ConnectivityStatus> checkConnectivity() async {
    final results = await _connectivity.checkConnectivity();
    if (results.isEmpty || results.contains(ConnectivityResult.none)) {
      return ConnectivityStatus.isDisconnected;
    }
    return ConnectivityStatus.isConnected;
  }
}

final connectivityServiceProvider = Provider((ref) => ConnectivityService());

final connectivityStatusProvider = StreamProvider<ConnectivityStatus>((ref) {
  return ref.watch(connectivityServiceProvider).connectivityStream;
});
