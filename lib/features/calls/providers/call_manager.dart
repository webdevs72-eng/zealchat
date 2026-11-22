import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CallManager {
  final _firestore = FirebaseFirestore.instance;
  final _rtdb = FirebaseDatabase.instance.ref('calls');
  final _streamCtl = StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get callEvents => _streamCtl.stream;

  void init() {
    // Foreground FCM messages
    FirebaseMessaging.onMessage.listen(_handleMessage);
    // Background/terminated -> app opened from FCM
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessage);
  }

  void dispose() {
    _streamCtl.close();
  }

  void _handleMessage(RemoteMessage msg) {
    final data = msg.data;
    if (data['type'] == 'incoming_call') {
      _streamCtl.add({
        'event': 'incoming_call',
        'callId': data['call_id'],
        'meetingId': data['meeting_id'],
        'callType': data['call_type'],
        'callerId': data['caller_id'],
        'callerName': data['caller_name'],
      });
    }
  }

  Future<void> signalCallState(String callId, Map<String, dynamic> state) async {
    await _rtdb.child(callId).set(state);
    await _firestore.collection('calls').doc(callId).update(state);
  }

  void listenCallSignal(String callId, void Function(Map<dynamic, dynamic>) onChange) {
    _rtdb.child(callId).onValue.listen((event) {
      if (event.snapshot.value != null) {
        onChange(Map<dynamic, dynamic>.from(event.snapshot.value as Map));
      }
    });
  }
}

final callManagerProvider = Provider<CallManager>((ref) => CallManager());
