const express = require("express");
const mqtt = require("mqtt");

const app = express();
const port = 3001;

// Connect to the MQTT broker you set up earlier
const mqttClient = mqtt.connect("mqtt://localhost:1883");

mqttClient.on("connect", () => {
  console.log("Connected to MQTT broker");
});

mqttClient.on("error", (err) => {
  console.error("MQTT connection error:", err);
});

app.use(express.json());

// An endpoint to publish a message to an MQTT topic
// Update the publish call to include retain flag
app.post("/send-notification", (req, res) => {
  const { topic, message, retain = false } = req.body;
  if (!topic || !message) {
    return res.status(400).send({ error: "Topic and message are required" });
  }

  const options = {
    qos: 1, // Guarantee delivery
    retain: retain, // Optional: retain last message for offline clients
  };

  mqttClient.publish(topic, JSON.stringify(message), options, (err) => {
    if (err) {
      console.error("Failed to publish message:", err);
      return res.status(500).send({ error: "Failed to send notification" });
    }
    console.log(`Message published to topic ${topic} with QoS 1`);
    res.status(200).send({ status: "Notification sent" });
  });
});

app.listen(port, () => {
  console.log(`Backend MQTT service listening on port ${port}`);
});
