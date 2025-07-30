import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Notification Client',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const ConfigurationScreen(),
    );
  }
}

class ConfigurationScreen extends StatefulWidget {
  const ConfigurationScreen({super.key});

  @override
  State<ConfigurationScreen> createState() => _ConfigurationScreenState();
}

class _ConfigurationScreenState extends State<ConfigurationScreen> {
  final TextEditingController _ipController = TextEditingController();
  final TextEditingController _portController = TextEditingController(
    text: '3000',
  );
  final TextEditingController _clientIdController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadSavedValues();
  }

  Future<void> _loadSavedValues() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _ipController.text = prefs.getString('server_ip') ?? '';
      _portController.text = prefs.getString('server_port') ?? '3000';
      _clientIdController.text = prefs.getString('client_id') ?? '';
    });
  }

  Future<void> _saveAndConnect() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server_ip', _ipController.text);
    await prefs.setString('server_port', _portController.text);
    await prefs.setString('client_id', _clientIdController.text);

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => NotificationClientScreen(
            ip: _ipController.text,
            port: _portController.text,
            clientId: _clientIdController.text,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configuration')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _ipController,
              decoration: const InputDecoration(labelText: 'Server IP'),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: _portController,
              decoration: const InputDecoration(labelText: 'Server Port'),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: _clientIdController,
              decoration: const InputDecoration(labelText: 'Client ID'),
            ),
            const SizedBox(height: 20),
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
            ElevatedButton(
              onPressed: _saveAndConnect,
              child: const Text('Connect'),
            ),
          ],
        ),
      ),
    );
  }
}

class NotificationClientScreen extends StatefulWidget {
  final String ip;
  final String port;
  final String clientId;

  const NotificationClientScreen({
    super.key,
    required this.ip,
    required this.port,
    required this.clientId,
  });

  @override
  State<NotificationClientScreen> createState() =>
      _NotificationClientScreenState();
}

class _NotificationClientScreenState extends State<NotificationClientScreen> {
  late final WebSocketChannel channel;
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  @override
  void initState() {
    super.initState();
    _initializeNotifications();
    _connectToWebSocket();
  }

  void _initializeNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);
    await flutterLocalNotificationsPlugin.initialize(initializationSettings);
  }

  void _connectToWebSocket() {
    final wsUrl = 'ws://${widget.ip}:${widget.port}';
    channel = WebSocketChannel.connect(Uri.parse(wsUrl));

    // Register the client with the server
    channel.sink.add(jsonEncode({'type': 'register', 'id': widget.clientId}));

    channel.stream.listen(
      (message) {
        final decodedMessage = jsonDecode(message);
        if (decodedMessage['type'] == 'notification') {
          print('Received notification payload: ${decodedMessage['payload']}');
          _showNotification(decodedMessage['payload']);
        }
      },
      onDone: () {
        // Handle connection closed
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Disconnected. Trying to reconnect...')),
        );
        Future.delayed(const Duration(seconds: 5), _connectToWebSocket);
      },
      onError: (error) {
        // Handle errors
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $error')));
      },
    );
  }

  Future<void> _showNotification(String message) async {
    print('Attempting to show notification with message: $message');
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'your_channel_id',
          'your_channel_name',
          channelDescription: 'your_channel_description',
          importance: Importance.max,
          priority: Priority.high,
          showWhen: false,
        );
    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );
    await flutterLocalNotificationsPlugin.show(
      0,
      'New Notification',
      message,
      platformChannelSpecifics,
    );
  }

  @override
  void dispose() {
    channel.sink.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Client'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (context) => const ConfigurationScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: const Center(
        child: Text(
          'Connected to WebSocket server. Listening for notifications...',
        ),
      ),
    );
  }
}
