import 'package:flutter/material.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'background_mqtt_service.dart';
import 'dart:io';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize background service
  await BackgroundMQTTService.initializeService();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MQTT Notifications',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const MQTTNotificationApp(),
    );
  }
}

class MQTTNotificationApp extends StatefulWidget {
  const MQTTNotificationApp({super.key});

  @override
  State<MQTTNotificationApp> createState() => _MQTTNotificationAppState();
}

class _MQTTNotificationAppState extends State<MQTTNotificationApp> {
  // MQTT Configuration
  String _brokerHost = 'localhost';
  int _brokerPort = 1883;
  String _clientId = 'flutter_client_${DateTime.now().millisecondsSinceEpoch}';
  String _topic = 'notifications/flutter';

  // MQTT Client
  MqttServerClient? _mqttClient;
  MqttConnectionState _connectionState = MqttConnectionState.disconnected;

  // Background Service State
  bool _isBackgroundServiceRunning = false;

  // Notifications
  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // UI State
  final List<String> _receivedMessages = [];
  final TextEditingController _hostController = TextEditingController();
  final TextEditingController _portController = TextEditingController();
  final TextEditingController _clientIdController = TextEditingController();
  final TextEditingController _topicController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initializeNotifications();
    _loadConfiguration();
    _checkBackgroundServiceStatus();
    _setupBackgroundServiceListener();
  }

  @override
  void dispose() {
    _mqttClient?.disconnect();
    super.dispose();
  }

  // Initialize local notifications
  Future<void> _initializeNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsIOS,
        );

    await _notificationsPlugin.initialize(initializationSettings);

    // Create notification channel for Android
    if (Platform.isAndroid) {
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'mqtt_notifications',
        'MQTT Notifications',
        description: 'Notifications received via MQTT',
        importance: Importance.high,
      );

      await _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);
    }
  }

  // Load configuration from SharedPreferences
  Future<void> _loadConfiguration() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _brokerHost = prefs.getString('broker_host') ?? 'localhost';
      _brokerPort = prefs.getInt('broker_port') ?? 1883;
      _clientId =
          prefs.getString('client_id') ??
          'flutter_client_${DateTime.now().millisecondsSinceEpoch}';
      _topic = prefs.getString('topic') ?? 'notifications/flutter';

      _hostController.text = _brokerHost;
      _portController.text = _brokerPort.toString();
      _clientIdController.text = _clientId;
      _topicController.text = _topic;
    });
  }

  // Save configuration to SharedPreferences
  Future<void> _saveConfiguration() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('broker_host', _brokerHost);
    await prefs.setInt('broker_port', _brokerPort);
    await prefs.setString('client_id', _clientId);
    await prefs.setString('topic', _topic);

    // Also save for background service
    await prefs.setString('mqtt_broker_host', _brokerHost);
    await prefs.setInt('mqtt_broker_port', _brokerPort);
    await prefs.setString('mqtt_client_id', '${_clientId}_background');
    await prefs.setString('mqtt_topic', _topic);
  }

  // Check background service status
  Future<void> _checkBackgroundServiceStatus() async {
    final isRunning = await BackgroundMQTTService.isServiceRunning();
    setState(() {
      _isBackgroundServiceRunning = isRunning;
    });
  }

  // Setup background service listener
  void _setupBackgroundServiceListener() {
    final service = FlutterBackgroundService();
    service.on('mqtt_message_received').listen((event) {
      if (event != null) {
        final message = event['message'] as String;
        final timestamp = event['timestamp'] as String;
        final parsedTime = DateTime.parse(timestamp);

        setState(() {
          _receivedMessages.insert(
            0,
            '${parsedTime.toString().substring(11, 19)}: $message (Background)',
          );
        });
      }
    });
  }

  // Start background service
  Future<void> _startBackgroundService() async {
    await _saveConfiguration(); // Ensure config is saved
    await BackgroundMQTTService.startService();
    await _checkBackgroundServiceStatus();
  }

  // Stop background service
  Future<void> _stopBackgroundService() async {
    await BackgroundMQTTService.stopService();
    await _checkBackgroundServiceStatus();
  }

  // Connect to MQTT broker with persistent session
  Future<void> _connectToMQTT() async {
    _mqttClient = MqttServerClient(_brokerHost, _clientId);
    _mqttClient!.port = _brokerPort;
    _mqttClient!.logging(on: true);
    _mqttClient!.keepAlivePeriod = 3600;
    _mqttClient!.onDisconnected = _onDisconnected;
    _mqttClient!.onConnected = _onConnected;
    _mqttClient!.onSubscribed = _onSubscribed;

    final connMessage = MqttConnectMessage()
        .withClientIdentifier(
          _clientId,
        )
        .startClean() // Use a clean session for the foreground
        .withWillQos(MqttQos.atLeastOnce);
    _mqttClient!.connectionMessage = connMessage;

    try {
      setState(() {
        _connectionState = MqttConnectionState.connecting;
      });

      await _mqttClient!.connect();
    } catch (e) {
      print('Exception: $e');
      _mqttClient!.disconnect();
    }
  }

  // Disconnect from MQTT broker
  void _disconnectFromMQTT() {
    _mqttClient?.disconnect();
  }

  // MQTT connection callbacks
  void _onConnected() {
    setState(() {
      _connectionState = _mqttClient!.connectionStatus!.state;
    });
    print('MQTT client connected');
    _subscribeToTopic();
  }

  void _onDisconnected() {
    setState(() {
      _connectionState = _mqttClient!.connectionStatus!.state;
    });
    print('MQTT client disconnected');
  }

  void _onSubscribed(String topic) {
    print('Subscribed to topic: $topic');
  }

  // Subscribe with QoS 1 for guaranteed delivery
  void _subscribeToTopic() {
    _mqttClient!.subscribe(_topic, MqttQos.atLeastOnce); // Ensure QoS 1

    _mqttClient!.updates!.listen((List<MqttReceivedMessage<MqttMessage?>>? c) {
      final recMess = c![0].payload as MqttPublishMessage;
      final message = MqttPublishPayload.bytesToStringAsString(
        recMess.payload.message,
      );

      print('Received message: $message from topic: ${c[0].topic}');

      setState(() {
        _receivedMessages.insert(
          0,
          '${DateTime.now().toString().substring(11, 19)}: $message',
        );
      });

      _showNotification('MQTT Notification', message);
    });
  }

  // Show local notification
  Future<void> _showNotification(String title, String body) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'mqtt_notifications',
          'MQTT Notifications',
          channelDescription: 'Notifications received via MQTT',
          importance: Importance.high,
          priority: Priority.high,
        );

    const DarwinNotificationDetails iOSPlatformChannelSpecifics =
        DarwinNotificationDetails();

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
      iOS: iOSPlatformChannelSpecifics,
    );

    await _notificationsPlugin.show(
      DateTime.now().millisecond,
      title,
      body,
      platformChannelSpecifics,
    );
  }

  // Update configuration from form
  void _updateConfiguration() {
    setState(() {
      _brokerHost = _hostController.text;
      _brokerPort = int.tryParse(_portController.text) ?? 1883;
      _clientId = _clientIdController.text;
      _topic = _topicController.text;
    });
    _saveConfiguration();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('MQTT Notifications'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Background Service Status
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Background Service',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          _isBackgroundServiceRunning
                              ? Icons.check_circle
                              : Icons.error,
                          color: _isBackgroundServiceRunning
                              ? Colors.green
                              : Colors.red,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _isBackgroundServiceRunning ? 'Running' : 'Stopped',
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: !_isBackgroundServiceRunning
                                ? _startBackgroundService
                                : null,
                            child: const Text('Start Background Service'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _isBackgroundServiceRunning
                                ? _stopBackgroundService
                                : null,
                            child: const Text('Stop Background Service'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Connection Status
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Foreground Connection Status',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          _connectionState == MqttConnectionState.connected
                              ? Icons.check_circle
                              : _connectionState ==
                                    MqttConnectionState.connecting
                              ? Icons.hourglass_empty
                              : Icons.error,
                          color:
                              _connectionState == MqttConnectionState.connected
                              ? Colors.green
                              : _connectionState ==
                                    MqttConnectionState.connecting
                              ? Colors.orange
                              : Colors.red,
                        ),
                        const SizedBox(width: 8),
                        Text(_connectionState.toString().split('.').last),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        FlutterLocalNotificationsPlugin
                        flutterLocalNotificationsPlugin =
                            FlutterLocalNotificationsPlugin();
                        flutterLocalNotificationsPlugin
                            .resolvePlatformSpecificImplementation<
                              AndroidFlutterLocalNotificationsPlugin
                            >()
                            ?.requestNotificationsPermission();
                      },
                      child: Text("Request Permissions"),
                    ),
                    SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed:
                                _connectionState ==
                                    MqttConnectionState.disconnected
                                ? _connectToMQTT
                                : null,
                            child: const Text('Connect Foreground'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            onPressed:
                                _connectionState ==
                                    MqttConnectionState.connected
                                ? _disconnectFromMQTT
                                : null,
                            child: const Text('Disconnect'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Configuration
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MQTT Configuration',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _hostController,
                      decoration: const InputDecoration(
                        labelText: 'Broker Host',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _portController,
                      decoration: const InputDecoration(
                        labelText: 'Broker Port',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _clientIdController,
                      decoration: const InputDecoration(
                        labelText: 'Client ID',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _topicController,
                      decoration: const InputDecoration(
                        labelText: 'Topic',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _updateConfiguration,
                      child: const Text('Save Configuration'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Received Messages
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Received Messages (${_receivedMessages.length})',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 300, // Fixed height for the message list
                      child: _receivedMessages.isEmpty
                          ? const Center(
                              child: Text('No messages received yet'),
                            )
                          : ListView.builder(
                              itemCount: _receivedMessages.length,
                              itemBuilder: (context, index) {
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12.0),
                                    child: Text(_receivedMessages[index]),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
