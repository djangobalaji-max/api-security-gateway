# Automated API Security Gateway

A self-hosted API security gateway built from scratch with **Kong**, **OWASP
CRS / ModSecurity**, and Docker — protecting a mock backend with a WAF,
JWT authentication, and rate limiting.

This project exists to demonstrate the *build* side of API security, not
just the *operate* side: standing up the reverse proxy, wiring the auth
layer, tuning the WAF rules, and proving each control actually works with
reproducible tests.

## Architecture

```mermaid
flowchart LR
    client([Client]) -->|:8080| WAF[OWASP CRS / ModSecurity<br/>WAF]
    WAF -->|:8000| Kong[Kong API Gateway<br/>JWT auth + rate limiting]
    Kong -->|:3000| Backend[Mock Backend<br/>Node / Express]
```

Every request has to clear three layers before it reaches application code:

1. **WAF (OWASP CRS on ModSecurity/Nginx)** — inspects and blocks SQL
   injection, XSS, path traversal, and other OWASP Top 10-style payloads
   before they reach the gateway.
2. **Kong API Gateway** — terminates the reverse proxy, enforces JWT
   authentication on protected routes, and rate-limits every route to blunt
   brute-force / credential-stuffing attempts.
3. **Mock backend (Express)** — a stand-in upstream app with a public and a
   JWT-protected endpoint, so you can see the difference in enforcement.

## Tech stack

| Layer         | Tool                                   |
|---------------|-----------------------------------------|
| Containers    | Docker & Docker Compose                 |
| Reverse proxy | Kong API Gateway 3.6 (DB-less mode)     |
| WAF           | OWASP Core Rule Set on ModSecurity/Nginx|
| Auth          | JWT (HS256, via Kong's `jwt` plugin)    |
| Mock upstream | Node.js / Express                       |

All free and open source — no cloud account required.

## Project structure

```
api-security-gateway/
├── docker-compose.yml      # WAF -> Kong -> mock-backend, wired together
├── kong/
│   └── kong.yml             # Declarative (DB-less) Kong config: routes, JWT, rate limiting
├── mock-app/
│   ├── server.js            # Public + protected endpoints
│   ├── package.json
│   └── Dockerfile
├── scripts/
│   ├── generate_jwt.py      # Mint a valid JWT for the demo consumer
│   ├── test_jwt_auth.sh     # Prove the protected route rejects/accepts correctly
│   ├── test_rate_limit.sh   # Prove brute-force traffic gets throttled (429)
│   └── test_waf.sh          # Prove SQLi/XSS/path-traversal payloads get blocked (403)
├── LICENSE
└── README.md
```

## Prerequisites

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) (includes Docker Compose)
- `curl` (for testing)
- `python3` with `pyjwt` (for the JWT-generation script): `pip install pyjwt`

## Quick start

```bash
git clone https://github.com/<your-username>/api-security-gateway.git
cd api-security-gateway

docker compose up --build
```

Once the containers are healthy, the gateway is reachable at
`http://localhost:8080`. Kong's Admin API is available at
`http://localhost:8001` for local inspection (not something you'd expose in
a real deployment).

## What each control does, and how to prove it

### 1. Public vs. protected routes

```bash
curl http://localhost:8080/api/public/health
# -> 200 OK, no auth needed

curl http://localhost:8080/api/secure/profile
# -> 401 Unauthorized, no token supplied
```

### 2. JWT authentication

```bash
./scripts/test_jwt_auth.sh
```

This mints a token signed for the demo consumer configured in
`kong/kong.yml` and shows the protected route accepting it:

```bash
TOKEN=$(python3 scripts/generate_jwt.py)
curl -H "Authorization: Bearer $TOKEN" http://localhost:8080/api/secure/profile
# -> 200 OK, returns the authenticated consumer's identity
```

### 3. Rate limiting (anti brute-force)

```bash
./scripts/test_rate_limit.sh
```

Fires 10 rapid requests at the public endpoint against a 5-requests/minute
policy defined in `kong/kong.yml`. Expect the first 5 to succeed and the
rest to come back `429 Too Many Requests` until the window resets — this is
the control that would slow down a credential-stuffing or brute-force
attack against a login endpoint.

### 4. WAF (OWASP CRS)

```bash
./scripts/test_waf.sh
```

Sends a SQL injection payload, an XSS payload, and a path-traversal attempt
at the gateway. Each should be blocked with `403 Forbidden` by the
ModSecurity/OWASP CRS layer before Kong or the backend ever sees the
request. You can adjust detection sensitivity via the `PARANOIA` env var in
`docker-compose.yml` (1 = least strict, 4 = most strict — higher paranoia
levels catch more but also risk more false positives).

## Configuration notes

- **DB-less Kong**: `kong/kong.yml` is loaded declaratively, so there's no
  Postgres/Cassandra dependency to run — simpler for a local/demo setup.
- **JWT secret**: the demo secret in `kong/kong.yml` and
  `scripts/generate_jwt.py` is intentionally simple and hardcoded for
  reproducibility. In any real deployment this would be a random,
  environment-injected secret rotated via a secrets manager, and the
  consumer/credential list would be provisioned through Kong's Admin API or
  a GitOps pipeline rather than checked into version control.
- **Rate-limiting policy**: set to `local` (in-memory per node) for
  simplicity. A multi-node deployment would use `policy: redis` so limits
  are enforced consistently across replicas.
- **Exposed ports**: only the WAF's port (`8080`) should be treated as a
  public entry point. Kong's proxy (`8000`) and Admin API (`8001`) are
  published here purely so you can inspect them locally.

## What this project demonstrates

- Standing up a reverse proxy / API gateway from a clean Docker environment,
  not just configuring a managed one.
- Layering defenses (WAF -> authentication -> rate limiting) instead of
  relying on a single control.
- Modern token-based auth (JWT) instead of static API keys.
- Writing reproducible tests that prove a security control works, rather
  than just asserting that it's configured.

## License

MIT — see [LICENSE](LICENSE).
