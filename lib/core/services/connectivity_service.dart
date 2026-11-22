import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../utils/logger.dart';

class ConnectivityService {
  static const String _firebaseUrl = 'https://www.googleapis.com';

  static Future<bool> checkConnectivity() async {
    // On web platform, InternetAddress.lookup is not supported.
    // Default to assuming online for web builds since they must be served via HTTP.
    if (kIsWeb) {
      appLogger.d('Connectivity check skipped on web (assuming online)');
      return true;
    }

    final host = Uri.parse(_firebaseUrl).host;

    try {
      final result = await InternetAddress.lookup(host)
          .timeout(const Duration(seconds: 5));
      if (result.isNotEmpty && result.first.rawAddress.isNotEmpty) {
        return true;
      }
    } on SocketException catch (e) {
      appLogger.d('Connectivity DNS lookup failed: $e');
    } on TimeoutException catch (e) {
      appLogger.d('Connectivity DNS lookup timed out: $e');
    } catch (e) {
      appLogger.w('Connectivity check error: $e');
    }

    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
      final request = await client
          .getUrl(Uri.parse('$_firebaseUrl/'))
          .timeout(const Duration(seconds: 5));
      final response = await request.close().timeout(const Duration(seconds: 5));
      client.close(force: true);
      return response.statusCode >= 200 && response.statusCode < 500;
    } on SocketException {
      return false;
    } on TimeoutException {
      return false;
    } catch (e) {
      appLogger.w('Connectivity fallback check error: $e');
      return false;
    }
  }

  Stream<bool> watchConnectivity() async* {
    while (true) {
      yield await checkConnectivity();
      await Future.delayed(const Duration(seconds: 10));
    }
  }
}

final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  return ConnectivityService();
});

final isOnlineProvider = StreamProvider<bool>((ref) {
  final service = ref.watch(connectivityServiceProvider);
  return service.watchConnectivity();
});
