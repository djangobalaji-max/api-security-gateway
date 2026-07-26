#!/usr/bin/env python3
"""
Mint a JWT that Kong's `jwt` plugin will accept for the demo consumer
configured in kong/kong.yml.

Usage:
    pip install pyjwt
    python3 scripts/generate_jwt.py
    python3 scripts/generate_jwt.py --expires-in 60   # short-lived token

The `iss` claim MUST match the consumer's JWT credential `key` in
kong/kong.yml (default: "demo-key"), and the token must be signed with the
matching `secret` (default: "demo-super-secret-signing-key-change-me").

In a real project, these values would come from environment variables /
a secrets manager — never hardcode them like this outside of a demo.
"""
import argparse
import time

import jwt  # pip install pyjwt

KEY = "demo-key"
SECRET = "demo-super-secret-signing-key-change-me"


def main():
    parser = argparse.ArgumentParser(description="Generate a demo JWT for the gateway")
    parser.add_argument("--expires-in", type=int, default=3600, help="Seconds until the token expires (default: 3600)")
    args = parser.parse_args()

    now = int(time.time())
    payload = {
        "iss": KEY,
        "iat": now,
        "exp": now + args.expires_in,
        "sub": "demo-user",
    }

    token = jwt.encode(payload, SECRET, algorithm="HS256")
    print(token)


if __name__ == "__main__":
    main()
