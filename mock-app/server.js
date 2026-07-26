const express = require("express");
const app = express();
const PORT = process.env.PORT || 3000;

app.use(express.json());

// Simple request logger so you can watch traffic in `docker compose logs -f mock-backend`
app.use((req, res, next) => {
  console.log(`[mock-backend] ${new Date().toISOString()} ${req.method} ${req.originalUrl}`);
  next();
});

// Public endpoint — reachable without a JWT, still covered by Kong's
// rate-limiting plugin at the service level.
app.get("/api/public/health", (req, res) => {
  res.json({
    status: "ok",
    message: "Public endpoint — no auth required, but still rate-limited.",
  });
});

// Protected endpoint — Kong's `jwt` plugin sits in front of this route and
// rejects any request without a valid signed token before it ever reaches
// this app. If we get here, the caller is already authenticated, and Kong
// forwards identity info via X-Consumer-* headers.
app.get("/api/secure/profile", (req, res) => {
  res.json({
    status: "ok",
    message: "You reached a protected resource.",
    consumer: req.headers["x-consumer-username"] || "unknown",
    consumerId: req.headers["x-consumer-id"] || "unknown",
  });
});

app.get("/", (req, res) => {
  res.json({ service: "mock-backend", uptime: process.uptime() });
});

app.listen(PORT, () => {
  console.log(`mock-backend listening on port ${PORT}`);
});
