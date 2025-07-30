# Task List for MQTT-based Notification System

## Backend Development

### 1. MQTT Broker Setup

- [x] Choose and set up an MQTT broker (e.g., Mosquitto, HiveMQ, EMQX).
- [x] Configure broker for message persistence and offline handling.
- [ ] Configure broker for secure connections (TLS/SSL).
- [ ] Configure authentication and authorization for clients.

### 2. Backend Application (Node.js/Express)

- [x] Create a new Node.js/Express project for the MQTT backend.
- [x] Install MQTT client library (e.g., `mqtt`).
- [x] Implement MQTT client to connect to the broker.
- [x] Implement logic to publish notifications to specific MQTT topics (e.g., `notifications/client_id`).
- [x] Implement QoS 1 support for guaranteed delivery.
- [x] Implement message retention support for offline clients.
- [ ] Implement a mechanism to store notifications in a database for guaranteed delivery (if QoS 0 is used or for historical purposes).
- [x] Implement a REST endpoint to trigger notifications (e.g., `/send-notification`).
- [x] Handle MQTT client connection/disconnection events.

## Frontend Development (Flutter)

### 1. Project Setup

- [x] Create a new Flutter project or modify the existing one.
- [x] Add MQTT client dependency to `pubspec.yaml` (e.g., `mqtt_client`).

### 2. MQTT Client Integration

- [x] Implement MQTT client to connect to the MQTT broker.
- [x] Handle MQTT connection status (connected, disconnected, error).
- [x] Subscribe to a client-specific topic (e.g., `notifications/client_id`).
- [x] Implement message reception and parsing from the MQTT stream.
- [x] Implement persistent MQTT sessions for offline message handling.
- [x] Configure QoS 1 subscription for guaranteed delivery.

### 3. Notification Handling

- [x] Utilize `flutter_local_notifications` to display received MQTT messages as local notifications.
- [x] Ensure notification channel setup for Android.
- [x] Handle offline notification delivery (messages received after app restart).
- [ ] Handle background and terminated state notifications (advanced background processing).

### 4. Configuration Screen

- [x] Update the configuration screen to allow input for MQTT broker IP/hostname, port, and client ID.
- [x] Save and load MQTT configuration using `shared_preferences`.

### 5. UI Updates

- [x] Display MQTT connection status in the UI.
- [x] Show received notification messages in the UI (optional, for debugging/demonstration).
- [x] Display message history with timestamps.
- [x] Implement real-time connection status indicators.

## Testing

### 1. Unit Tests

- [ ] Write unit tests for MQTT client connection and message handling logic.

### 2. Integration Tests

- [x] Test end-to-end notification flow from backend to frontend via MQTT.
- [x] Test guaranteed delivery with QoS 1.
- [x] Test offline notification handling (client disconnects, message sent, client reconnects and receives message).
- [ ] Test concurrent connections and message delivery to multiple clients.
- [ ] Test message retention functionality.
- [ ] Test different QoS levels (0, 1, 2).

### 3. Performance Testing

- [ ] Evaluate message delivery latency and throughput.
- [ ] Monitor resource usage (CPU, memory, battery) on the client device.

## Completed Features ✅

### Core Functionality:
- ✅ **Real-time MQTT communication**
- ✅ **Offline message handling** - Messages sent while app is closed are delivered upon reconnection
- ✅ **Local push notifications** - Notifications appear even when app is in foreground
- ✅ **Persistent configuration** - Broker settings saved and restored
- ✅ **Connection status monitoring** - Visual indicators for connection state
- ✅ **Message history** - All received messages displayed with timestamps
- ✅ **QoS 1 guaranteed delivery** - Messages delivered at least once
- ✅ **Cross-platform support** - Works on Android and iOS

### Technical Implementation:
- ✅ **Persistent MQTT sessions** - Client maintains session across disconnections
- ✅ **Message retention** - Last message retained for offline clients
- ✅ **Quality of Service** - QoS 1 implementation for reliable delivery
- ✅ **Local notifications setup** - Android notification channels configured
- ✅ **Configuration persistence** - SharedPreferences integration

## Remaining Tasks

### Security & Production Readiness:
- [ ] Configure broker for secure connections (TLS/SSL)
- [ ] Configure authentication and authorization for clients
- [ ] Implement database storage for message history and guaranteed delivery

### Advanced Features:
- [ ] Handle background and terminated state notifications (advanced background processing)
- [ ] Implement concurrent client testing
- [ ] Add comprehensive unit and integration tests

### Performance & Monitoring:
- [ ] Evaluate message delivery latency and throughput
- [ ] Monitor resource usage (CPU, memory, battery) on the client device
- [ ] Add logging and monitoring capabilities

## Next Steps

### Priority 1 (Security):
1. Add TLS/SSL encryption to MQTT broker
2. Implement authentication/authorization
3. Secure the REST API endpoint

### Priority 2 (Production Features):
1. Add database persistence for message history
2. Implement advanced background notification handling
3. Add comprehensive error handling and retry logic

### Priority 3 (Testing & Monitoring):
1. Write comprehensive unit tests
2. Implement performance monitoring
3. Add logging and debugging capabilities

## Testing Instructions:
1. Start the MQTT broker: `docker-compose up -d`
2. Start the backend: `cd backend_mqtt && npm start`
3. Run the Flutter app: `cd frontend_mqtt && flutter run`
4. Test notifications by sending POST request to `http://localhost:3001/send-notification`
   ```json
   {
     "topic": "notifications/flutter",
     "message": "Hello from MQTT!"
   }
   ```
