# Task List

This document breaks down the development work into phases and specific tasks for building the proof-of-concept.

## Phase 1: Backend Development (Node.js)

1.  **Project Setup**
    - [x] Initialize a new Node.js project.
    - [x] Set up a basic project structure (e.g., `src/`, `routes/`, `services/`).
    - [x] Install dependencies: `express` for the API and `ws` for WebSockets.

2.  **WebSocket Server Implementation**
    - [x] Create a WebSocket server that listens for client connections.
    - [x] Implement logic to manage a pool of connected clients (support for multiple devices).
    - [x] Handle client connection and disconnection events gracefully.

3.  **API Endpoint for Notifications**
    - [x] Create an Express-based API endpoint (e.g., `POST /api/notify`).
    - [x] This endpoint will accept a message payload to be sent as a notification.

4.  **Notification Delivery Logic**
    - [x] When the API endpoint is called, broadcast the message to all currently connected WebSocket clients.

5.  **Offline Notification Handling**
    - [x] Design a simple storage mechanism (e.g., in-memory array or a lightweight DB like SQLite) for notifications.
    - [x] When a client connects, it should provide a unique identifier.
    - [x] The server will check for and deliver any stored (offline) notifications for that identifier.
    - [x] Store notifications for specific client identifiers if they are not connected when a notification is sent.

## Phase 2: Frontend Development (Flutter)

1.  **Project Setup**
    - [x] Create a new Flutter project.
    - [x] Set up a clean project structure (e.g., `lib/src`, `lib/services`, `lib/screens`).
    - [x] Add dependencies: `web_socket_channel` for WebSocket communication, `flutter_local_notifications` for displaying alerts, and `shared_preferences` for storing the server IP.

2.  **Configuration Screen**
    - [x] Create a simple UI screen for the user to manually enter the server's IP address and port.
    - [x] Save this configuration to the device's local storage.

3.  **WebSocket Client Service**
    - [x] Create a service to manage the WebSocket connection.
    - [x] The service should connect to the server using the saved IP/port.
    - [x] Implement logic to listen for incoming messages from the server.
    - [x] Implement automatic reconnection logic if the connection is lost.
    - [x] Upon connecting, send a unique device identifier to the server.

4.  **Local Notification Handling**
    - [x] When a message is received via WebSocket, use the `flutter_local_notifications` package to display a basic system notification.
    - [x] Configure the notification to open the app when tapped.

## Phase 3: Integration and Testing

1.  **End-to-End Test**
    - [ ] Run the Node.js server on a development machine.
    - [ ] Launch the Flutter app on a physical device or emulator on the same local network.
    - [ ] Configure the app with the server's IP address.
    - [ ] Use a tool like `curl` or Postman to call the `/api/notify` endpoint and verify that the notification appears on the device in real-time.

2.  **Offline Scenario Test**
    - [ ] Turn off WiFi on the mobile device.
    - [ ] Call the `/api/notify` endpoint.
    - [ ] Turn WiFi back on.
    - [ ] Verify that the app reconnects to the server and receives the stored notification.