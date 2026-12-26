#!/usr/bin/env bash
# mac-app-trust-check — Zero-dependency, read-only macOS .app provenance, entitlement & Info.plist preflight.
# Uses only built-in macOS tools (spctl, codesign, xattr, plutil). Uploads zero app bytes.
# No direct network calls from this script (macOS spctl -a may contact Apple Gatekeeper online).
#
# Usage:
#   bash check-mac-app.sh /Applications/SomeApp.app

set -euo pipefail

print_usage() {
  cat <<'EOF'
Usage: bash check-mac-app.sh /Applications/<AppName>.app

Read-only preflight check before launching an unfamiliar macOS app:
  1. Gatekeeper & Apple Notarization status (spctl -a -vv)
  2. Code signature, Hardened Runtime, and secure timestamp (codesign -dv --verbose=2)
  3. App Sandbox & bundle entitlements (codesign -d --entitlements :-)
  4. Internet quarantine attribute (xattr com.apple.quarantine)
  5. Privacy keys declared in top-level Info.plist (NS*UsageDescription)

Read-only: zero modifications to the target app bundle; uploads zero app bytes.
No direct network calls from this script (macOS spctl -a may contact Apple Gatekeeper online).
Note: Accessibility (AXIsProcessTrusted) and Full Disk Access do NOT use Info.plist
UsageDescription keys; they are governed directly by macOS System Settings TCC.
EOF
}

if [[ $# -eq 1 && ( "$1" == "-h" || "$1" == "--help" ) ]]; then
  print_usage
  exit 0
fi

if [[ $# -ne 1 ]]; then
  echo "Error: expected exactly 1 macOS .app bundle path (got $#)." >&2
  print_usage >&2
  exit 2
fi

if [[ "$1" == -* ]]; then
  echo "Error: unknown option '$1'." >&2
  print_usage >&2
  exit 2
fi

APP_PATH="$1"
if [[ ! -d "$APP_PATH" || ! -f "$APP_PATH/Contents/Info.plist" ]]; then
  echo "Error: '$APP_PATH' is not a valid macOS .app bundle (missing Contents/Info.plist)." >&2
  exit 2
fi

APP_NAME="$(basename "$APP_PATH")"
echo "=== mac-app-trust-check (read-only · uploads zero app bytes) ==="
echo "Target : $APP_PATH"
echo ""

echo "[1/5] Gatekeeper & Notarization (spctl -a -vv)"
SPCTL_OUT="$(spctl -a -vv "$APP_PATH" 2>&1 || true)"
printf '%s\n' "$SPCTL_OUT" | sed 's/^/  /'
echo ""

echo "[2/5] Hardened Runtime & Secure Timestamp (codesign -dv --verbose=2)"
CS_OUT="$(codesign -dv --verbose=2 "$APP_PATH" 2>&1 || true)"
RUNTIME_LINE="$(printf '%s\n' "$CS_OUT" | grep -E '^CodeDirectory ' | head -n 1 || true)"
TSA_LINE="$(printf '%s\n' "$CS_OUT" | grep -E '^Timestamp=' | head -n 1 || true)"
SIGNED_TIME_LINE="$(printf '%s\n' "$CS_OUT" | grep -E '^Signed Time=' | head -n 1 || true)"
AUTH_LINES="$(printf '%s\n' "$CS_OUT" | grep -E '^Authority=' | head -n 2 || true)"
if [[ -n "$RUNTIME_LINE" ]]; then
  echo "  $RUNTIME_LINE"
  if printf '%s' "$RUNTIME_LINE" | grep -Eq '[(,]runtime[,)]'; then
    echo "  Hardened Runtime : ENABLED"
  else
    echo "  Hardened Runtime : NOT DETECTED"
  fi
else
  echo "  CodeDirectory    : NOT SIGNED OR UNREADABLE"
fi
if [[ -n "$TSA_LINE" ]]; then
  echo "  $TSA_LINE"
elif [[ -n "$SIGNED_TIME_LINE" ]]; then
  echo "  Secure Timestamp : NONE (Signed Time only, not TSA)"
  echo "  $SIGNED_TIME_LINE"
else
  echo "  Secure Timestamp : NOT FOUND"
fi
if [[ -n "$AUTH_LINES" ]]; then
  printf '%s\n' "$AUTH_LINES" | sed 's/^/  /'
fi
echo ""

echo "[3/5] App Sandbox & Key Entitlements (codesign -d --entitlements :-)"
ENT_STATUS=0
ENT_OUT="$(codesign -d --entitlements :- "$APP_PATH" 2>/dev/null)" || ENT_STATUS=$?
if [[ $ENT_STATUS -ne 0 || -z "$ENT_OUT" ]]; then
  echo "  App Sandbox      : UNKNOWN (unable to read entitlements plist)"
elif printf '%s\n' "$ENT_OUT" | awk '/<key>com\.apple\.security\.app-sandbox<\/key>/{f=1;next} f && /<true\/>/{found=1;exit} f && /<false\/>/{exit} END{exit !found}'; then
  echo "  App Sandbox      : ENABLED (com.apple.security.app-sandbox = true)"
elif printf '%s\n' "$ENT_OUT" | grep -q '<key>com\.apple\.security\.app-sandbox</key>'; then
  echo "  App Sandbox      : DISABLED (com.apple.security.app-sandbox present but not true)"
else
  echo "  App Sandbox      : NOT ENABLED on top-level app bundle"
fi
if [[ -n "$ENT_OUT" ]] && printf '%s' "$ENT_OUT" | grep -q 'disable-library-validation'; then
  echo "  Note             : disable-library-validation entitlement present"
fi
echo ""

echo "[4/5] Quarantine Attribute (xattr com.apple.quarantine)"
if QUAR="$(xattr -p com.apple.quarantine "$APP_PATH" 2>/dev/null)"; then
  echo "  Present : $QUAR"
else
  echo "  Absent  : no com.apple.quarantine flag on bundle root"
fi
echo ""

echo "[5/5] Top-Level Info.plist Privacy Keys (NS*UsageDescription)"
PLIST_DUMP="$(plutil -p "$APP_PATH/Contents/Info.plist" 2>/dev/null || true)"
USAGE_LINES="$(printf '%s\n' "$PLIST_DUMP" | grep -E '"NS[A-Za-z0-9]+UsageDescription"' || true)"
if [[ -n "$USAGE_LINES" ]]; then
  PERM_COUNT="$(printf '%s\n' "$USAGE_LINES" | wc -l | tr -d ' ')"
  echo "  Declared NS*UsageDescription keys ($PERM_COUNT raw keys; may include legacy SDK aliases):"
  printf '%s\n' "$USAGE_LINES" | sed 's/^[[:space:]]*/  - /'
else
  echo "  Declared NS*UsageDescription keys (0): none declared in top-level Info.plist"
fi
echo ""

echo "Boundary: Read-only top-level bundle audit for $APP_NAME only (does not inspect nested helpers or runtime TCC)."
echo "Gatekeeper acceptance is NOT a malware scan or an absolute safety guarantee."
