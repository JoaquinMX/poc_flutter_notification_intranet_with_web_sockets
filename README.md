# Proof of Concept: Intranet Notifications without FCM/APNS

This project contains two proofs of concept for sending notifications to a Flutter application within an intranet, without relying on Firebase Cloud Messaging (FCM) or Apple Push Notification Service (APNS).

The two approaches implemented are:
*   **WebSockets**: A direct, stateful connection between the server and the client.
*   **MQTT**: A lightweight, publish-subscribe messaging protocol.

## WebSocket Implementation

This implementation uses a Node.js backend with the `ws` library and a Flutter frontend with the `web_socket_channel` package.

### How to Run

**Backend (Node.js)**

1.  Navigate to the `backend` directory:
    ```bash
    cd backend
    ```
2.  Install the dependencies:
    ```bash
    npm install
    ```
3.  Start the server:
    ```bash
    npm start
    ```
    The server will be running on port 3000.

**Frontend (Flutter)**

1.  Navigate to the `frontend` directory:
    ```bash
    cd frontend
    ```
2.  Run the application:
    ```bash
    flutter run
    ```
3.  In the app, configure the IP address of the machine running the backend and the port (3000).
4.  To send a notification, make a POST request to the backend:
    ```bash
    curl -X POST -H "Content-Type: application/json" -d '{"message": "Hello from WebSockets!"}' http://<your-backend-ip>:3000/api/notify
    ```

## MQTT Implementation

This implementation uses a Mosquitto MQTT broker, a Node.js backend with the `mqtt` library, and a Flutter frontend with the `mqtt_client` package.

### How to Run

**MQTT Broker**

1.  Start the Mosquitto broker using Docker Compose:
    ```bash
    docker-compose up -d
    ```

**Backend (Node.js)**

1.  Navigate to the `backend_mqtt` directory:
    ```bash
    cd backend_mqtt
    ```
2.  Install the dependencies:
    ```bash
    npm install
    ```
3.  Start the server:
    ```bash
    npm start
    ```
    The server will be running on port 3001.

**Frontend (Flutter)**

1.  Navigate to the `frontend_mqtt` directory:
    ```bash
    cd frontend_mqtt
    ```
2.  Run the application:
    ```bash
    flutter run
    ```
3.  In the app, configure the IP address of the machine running the MQTT broker, the port (1883), and a client ID.
4.  To send a notification, make a POST request to the backend:
    ```bash
    curl -X POST -H "Content-Type: application/json" -d '{"topic": "notifications/flutter", "message": "Hello from MQTT!"}' http://localhost:3001/send-notification
    ```