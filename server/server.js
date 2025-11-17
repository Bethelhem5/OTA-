// server.js
const express = require('express');
const cors = require('cors');
const flights = require('./flight');

const app = express();
const port = 5000;

// === ENABLE FULL CORS ===
app.use(cors({
  origin: "*",
  methods: ["GET", "POST", "PUT", "DELETE", "OPTIONS"],
  allowedHeaders: ["Content-Type"],
}));

app.get('/', (req, res) => {
  res.send('Flight API running 🚀');
});

// Filterable flight API
app.get('/api/flights', (req, res) => {
  const { from, to, date } = req.query;

  if (!from || !to || !date) {
    return res.status(400).json({ error: "Please provide 'from', 'to', and 'date' query parameters" });
  }

  const results = flights.filter(f => 
    f.from.toLowerCase() === from.toLowerCase() &&
    f.to.toLowerCase() === to.toLowerCase() &&
    f.date === date
  );

  res.json(results);
});

// Start server
app.listen(port, '0.0.0.0', () => {
  console.log(`Server running at http://localhost:${port}`);
});
