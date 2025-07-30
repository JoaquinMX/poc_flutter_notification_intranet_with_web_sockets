import 'dart:async';
import 'dart:io';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Add these variables to manage the client and timer
MqttServerClient? _client;
Timer? _timer;

class BackgroundMQTTService {
  static const String _serviceKey = 'mqtt_background_service';
  static const String _notificationChannelId = 'mqtt_background_notifications';
  static const String _notificationChannelName = 'MQTT Background Service';

  static Future<void> initializeService() async {
    final service = FlutterBackgroundService();

    // Configure notification channel for Android
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      _notificationChannelId,
      _notificationChannelName,
      description: 'Background MQTT connection service',
      importance: Importance.low,
    );

    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
        FlutterLocalNotificationsPlugin();

    if (Platform.isAndroid) {
      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);
    }

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: true,
        isForegroundMode: true,
        notificationChannelId: _notificationChannelId,
        initialNotificationTitle: 'MQTT Service',
        initialNotificationContent: 'Maintaining connection to MQTT broker',
        foregroundServiceNotificationId: 888,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: true,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
    );
  }

  @pragma('vm:entry-point')
  static void onStart(ServiceInstance service) async {
    if (service is AndroidServiceInstance) {
      service.on('setAsForeground').listen((event) {
        service.setAsForegroundService();
      });

      service.on('setAsBackground').listen((event) {
        service.setAsBackgroundService();
      });
    }

    service.on('stopService').listen((event) {
      _timer?.cancel();
      _client?.disconnect();
      service.stopSelf();
    });

    // Initialize MQTT connection
    await _initializeMQTTConnection(service);
  }

  @pragma('vm:entry-point')
  static Future<bool> onIosBackground(ServiceInstance service) async {
    // iOS background processing is limited
    // This will only run for a short time
    return true;
  }

  static Future<void> _initializeMQTTConnection(ServiceInstance service) async {
    try {
      // Load configuration from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final brokerHost = prefs.getString('mqtt_broker_host') ?? 'localhost';
      final brokerPort = prefs.getInt('mqtt_broker_port') ?? 1883;
      final clientId =
          prefs.getString('mqtt_client_id') ??
          'background_client_${DateTime.now().millisecondsSinceEpoch}';
      final topic = prefs.getString('mqtt_topic') ?? 'notifications/flutter';

      // Create MQTT client
      _client = MqttServerClient(brokerHost, clientId);
      _client!.port = brokerPort;
      _client!.keepAlivePeriod = 30;
      _client!.connectTimeoutPeriod = 10000;
      _client!.autoReconnect = true;
      _client!.resubscribeOnAutoReconnect = true;

      // Set up connection message
      final connMessage = MqttConnectMessage()
          .withClientIdentifier(clientId)
          // .startClean(false) // Use persistent session for background
          .withWillQos(MqttQos.atLeastOnce);
      _client!.connectionMessage = connMessage;

      // Connect to broker
      await _client!.connect();

      if (_client!.connectionStatus?.state == MqttConnectionState.connected) {
        print('Background MQTT client connected');

        // Subscribe to topic
        _client!.subscribe(topic, MqttQos.atLeastOnce);

        // Listen for messages
        _client!.updates?.listen((List<MqttReceivedMessage<MqttMessage>> messages) {
          for (final message in messages) {
            final payload = MqttPublishPayload.bytesToStringAsString(
              (message.payload as MqttPublishMessage).payload.message,
            );

            print('Background service received message: $payload');
            _showBackgroundNotification(payload);

            // Notify the main app if it's running
            service.invoke('mqtt_message_received', {
              'topic': message.topic,
              'message': payload,
              'timestamp': DateTime.now().toIso8601String(),
            });
          }
        });

        // Update service notification
        if (service is AndroidServiceInstance) {
          service.setForegroundNotificationInfo(
            title: "MQTT Service Active",
            content: "Connected to $brokerHost:$brokerPort",
          );
        }

        // Keep the service running
        _timer = Timer.periodic(const Duration(seconds: 30), (timer) {
          if (_client!.connectionStatus?.state != MqttConnectionState.connected) {
            print('MQTT connection lost, attempting to reconnect...');
            _client!.connect();
          }
        });
      } else {
        print('Failed to connect to MQTT broker in background service');
        // Retry connection after delay
        Timer(
          const Duration(seconds: 10),
          () => _initializeMQTTConnection(service),
        );
      }
    } catch (e) {
      print('Error in background MQTT service: $e');
      // Retry connection after delay
      Timer(
        const Duration(seconds: 10),
        () => _initializeMQTTConnection(service),
      );
    }
  }

  static Future<void> _showBackgroundNotification(String message) async {
    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
        FlutterLocalNotificationsPlugin();

    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'mqtt_notifications',
          'MQTT Notifications',
          channelDescription: 'Notifications received via MQTT',
          importance: Importance.high,
          priority: Priority.high,
          showWhen: true,
          icon: '@mipmap/ic_launcher',
        );

    const DarwinNotificationDetails iOSPlatformChannelSpecifics =
        DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
      iOS: iOSPlatformChannelSpecifics,
    );

    await flutterLocalNotificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      'New MQTT Message',
      message,
      platformChannelSpecifics,
    );
  }

  static Future<void> startService() async {
    final service = FlutterBackgroundService();
    await service.startService();
  }

  static Future<void> stopService() async {
    final service = FlutterBackgroundService();
    service.invoke('stopService');
  }

  static Future<bool> isServiceRunning() async {
    final service = FlutterBackgroundService();
    return await service.isRunning();
  }
}
