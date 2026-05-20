#!/bin/bash
set -euo pipefail

APP="${APP:-orpheus-tts}"

echo "==> Getting endpoint for app $APP"
ENDPOINT=$(convox services -a "$APP" | awk '$1 == "api" {print $2}')
if [[ -z "$ENDPOINT" ]]; then
  echo "ERROR: no api service endpoint found" >&2
  exit 1
fi
echo "Endpoint: $ENDPOINT"

echo "==> Waiting for health check (up to 15 min for first boot model download)"
for i in {1..90}; do
  if curl -sf "https://$ENDPOINT/v1/audio/voices" >/dev/null 2>&1; then
    echo "Health check passed"
    break
  fi
  if [[ $i -eq 90 ]]; then
    echo "ERROR: health check timed out after 15 minutes" >&2
    exit 1
  fi
  sleep 10
done

echo "==> Listing available voices"
VOICES=$(curl -sf "https://$ENDPOINT/v1/audio/voices")
echo "$VOICES" | python3 -m json.tool 2>/dev/null || echo "$VOICES"

echo "==> Generating speech"
RESPONSE=$(curl -s -o /tmp/orpheus-test.wav -w "%{http_code}" \
  "https://$ENDPOINT/v1/audio/speech" \
  -H "Content-Type: application/json" \
  -d '{
    "input": "Hello from Convox! <laugh> This is a test of the Orpheus text to speech system.",
    "model": "orpheus",
    "voice": "tara",
    "response_format": "wav"
  }')

if [[ "$RESPONSE" == "200" ]]; then
  SIZE=$(stat -c%s /tmp/orpheus-test.wav 2>/dev/null || stat -f%z /tmp/orpheus-test.wav 2>/dev/null)
  echo "OK — generated /tmp/orpheus-test.wav ($SIZE bytes)"
else
  echo "ERROR: speech generation returned HTTP $RESPONSE" >&2
  exit 1
fi
