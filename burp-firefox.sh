#!/bin/bash

set -e  # Exit immediately if a command fails

PROFILE_NAME="burp-profile"
FIREFOX_DIR="$HOME/.mozilla/firefox"

# Resolve the directory where the script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Certificate expected in the same directory as the script
CERT_FILE="$SCRIPT_DIR/cacert.der"

# Default page to open in Firefox
START_PAGE="about:blank"

# Locate the Firefox profile path by reading profiles.ini
PROFILE_PATH=$(awk -v profile="$PROFILE_NAME" '
  $0 ~ /^\[Profile/ {in_profile=1; name=""; path=""}
  in_profile && /^Name=/ {name=substr($0,6)}
  in_profile && /^Path=/ {path=substr($0,6)}
  in_profile && name==profile && path!="" {print path; exit}
' "$FIREFOX_DIR/profiles.ini" 2>/dev/null || true)

# Create the profile if it does not exist
if [ -z "$PROFILE_PATH" ]; then
  echo "[+] Creating Firefox profile..."
  firefox -CreateProfile "$PROFILE_NAME" >/dev/null 2>&1 || true
  sleep 1

  # Re-read profiles.ini to get the newly created profile path
  PROFILE_PATH=$(awk -v profile="$PROFILE_NAME" '
    $0 ~ /^\[Profile/ {in_profile=1; name=""; path=""}
    in_profile && /^Name=/ {name=substr($0,6)}
    in_profile && /^Path=/ {path=substr($0,6)}
    in_profile && name==profile && path!="" {print path; exit}
  ' "$FIREFOX_DIR/profiles.ini" 2>/dev/null || true)
fi

# Abort if profile still cannot be found
if [ -z "$PROFILE_PATH" ]; then
  echo "[!] Could not locate Firefox profile: $PROFILE_NAME"
  exit 1
fi

PROFILE_FULL_PATH="$FIREFOX_DIR/$PROFILE_PATH"

# Write proxy configuration to user.js so it is enforced on every launch
echo "[+] Writing proxy config..."
cat > "$PROFILE_FULL_PATH/user.js" <<EOF
user_pref("network.proxy.type", 1);
user_pref("network.proxy.http", "127.0.0.1");
user_pref("network.proxy.http_port", 8080);
user_pref("network.proxy.ssl", "127.0.0.1");
user_pref("network.proxy.ssl_port", 8080);
user_pref("network.proxy.share_proxy_settings", true);
EOF

# If the certificate does not exist locally, try to download it from Burp
if [ ! -f "$CERT_FILE" ]; then
  echo "[+] cacert.der not found. Trying to download from Burp..."
  if curl -fsS http://127.0.0.1:8080/cert -o "$CERT_FILE"; then
    echo "[+] Certificate downloaded to: $CERT_FILE"
  else
    echo "[!] Could not download cert from Burp."
    echo "[!] Ensure Burp is running on 127.0.0.1:8080"
    START_PAGE="http://burp"
  fi
fi

# Import the certificate into Firefox's NSS database if available
if [ -f "$CERT_FILE" ]; then
  echo "[+] Importing Burp certificate..."

  # Ensure certutil is available for NSS database operations
  if ! command -v certutil >/dev/null 2>&1; then
    echo "[+] Installing certutil..."
    sudo apt update
    sudo apt install -y libnss3-tools
  fi

  # Initialize NSS database if it does not exist yet
  if [ ! -f "$PROFILE_FULL_PATH/cert9.db" ]; then
    certutil -N --empty-password -d sql:"$PROFILE_FULL_PATH"
  fi

  # Remove existing Burp CA entry to avoid duplicates or conflicts
  certutil -D -n "Burp CA" -d sql:"$PROFILE_FULL_PATH" >/dev/null 2>&1 || true

  # Import the certificate and mark it as trusted for SSL
  certutil -A \
    -n "Burp CA" \
    -t "C,," \
    -i "$CERT_FILE" \
    -d sql:"$PROFILE_FULL_PATH"

  echo "[+] Certificate imported."
fi

# Launch Firefox using the dedicated profile
echo "[+] Launching Firefox..."
firefox -P "$PROFILE_NAME" --no-remote --new-instance "$START_PAGE"
