# Project Requirements

## Functional Requirements

- **Backend**: The server will be built using Node.js.
- **Frontend**: The mobile application will be built for Android and iOS using Flutter.
- **Core Functionality**: The primary goal is to send notifications from the server to the mobile app when both are on the same network.
- **Communication Protocol**: WebSockets will be used for real-time communication between the server and the mobile app.
- **Server Discovery**: The mobile app will connect to the server via a manually configured IP address and port.
- **Notification Type**: Notifications will be basic alerts designed to prompt the user to open the application.
- **Offline Handling**: The server must store notifications for offline devices and deliver them upon reconnection.
- **API**: The server will expose an API endpoint to trigger notifications, no web interface is required.
- **Device Support**: The system should be designed to support multiple devices connecting simultaneously.

## Non-Functional Requirements

- **Network Environment**: The initial proof-of-concept will be tested on a local WiFi network, but the architecture should be suitable for a corporate intranet.
- **Security**: Authentication and encryption are not in scope for the initial version but are planned for future iterations.
- **Dependencies**: Industry-standard libraries and packages should be used for both the Node.js backend and the Flutter frontend.