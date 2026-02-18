#!/bin/bash
URL="http://127.0.0.1:3001"

echo "--- Starting Session 1 (default) ---"
curl -s -X POST "$URL/api/sessions" \
  -H "Content-Type: application/json" \
  -H "X-Api-Key: verification_secret_key_123" \
  -d '{"name": "default", "config": {"proxy": null}}' | jq .

echo "\n--- Starting Session 2 (marketing) ---"
curl -s -X POST "$URL/api/sessions" \
  -H "Content-Type: application/json" \
  -H "X-Api-Key: verification_secret_key_123" \
  -d '{"name": "marketing", "config": {"proxy": null}}' | jq .

echo "\n--- Listing Sessions ---"
curl -s "$URL/api/sessions?all=true" \
  -H "X-Api-Key: verification_secret_key_123" | jq .
