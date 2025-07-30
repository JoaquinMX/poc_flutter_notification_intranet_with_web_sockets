const express = require('express');
const http = require('http');
const WebSocket = require('ws');

const app = express();
const server = http.createServer(app);
const wss = new WebSocket.Server({ server });

const clients = new Map();
const messageQueue = new Map();

wss.on('connection', (ws) => {
    console.log('Client connected');
    let clientId = null;

    ws.on('message', (message) => {
        try {
            const data = JSON.parse(message);
            if (data.type === 'register' && data.id) {
                clientId = data.id;
                clients.set(clientId, ws);
                console.log(`Client registered with ID: ${clientId}`);

                // Send any queued messages
                if (messageQueue.has(clientId)) {
                    const queuedMessages = messageQueue.get(clientId);
                    queuedMessages.forEach(msg => ws.send(JSON.stringify(msg)));
                    messageQueue.delete(clientId);
                }
            }
        } catch (error) {
            console.error('Failed to parse message or invalid message format:', message);
        }
    });

    ws.on('close', () => {
        if (clientId) {
            clients.delete(clientId);
            console.log(`Client disconnected: ${clientId}`);
        }
    });

    ws.on('error', (error) => {
        console.error('WebSocket error:', error);
    });
});

app.use(express.json());

app.post('/api/notify', (req, res) => {
    const { targetId, message } = req.body;

    if (!targetId || !message) {
        return res.status(400).json({ error: 'targetId and message are required' });
    }

    const targetClient = clients.get(targetId);

    if (targetClient && targetClient.readyState === WebSocket.OPEN) {
        targetClient.send(JSON.stringify({ type: 'notification', payload: message }));
        res.status(200).json({ status: 'Notification sent' });
    } else {
        // Queue the message if the client is offline
        if (!messageQueue.has(targetId)) {
            messageQueue.set(targetId, []);
        }
        messageQueue.get(targetId).push({ type: 'notification', payload: message });
        res.status(202).json({ status: 'Client offline, notification queued' });
    }
});

const PORT = process.env.PORT || 3000;
server.listen(PORT, () => {
    console.log(`Server is listening on port ${PORT}`);
});