#!/usr/bin/env bash
set -e

INSTALL_DIR="$HOME/Dividni"
LATEST_URL="https://dividni.com/latest"
TMP_DIR=$(mktemp -d)
TMP_RESP="$TMP_DIR/latest_response"
TMP_ZIP="$TMP_DIR/Dividni_latest.zip"
TMP_STAGE="$TMP_DIR/stage"

cleanup() {
    rm -rf "$TMP_DIR"
}
trap cleanup EXIT

echo "Resolving latest Dividni release..."
CONTENT_TYPE=$(curl -fsSL -D - "$LATEST_URL" -o "$TMP_RESP" | grep -i "^content-type:" | tail -n 1 | tr -d '\r')

if echo "$CONTENT_TYPE" | grep -qi "text/html"; then
    # Extract target URL from <meta http-equiv="refresh"> or href/location .zip link
    ZIP_URL=$(grep -oiE 'url=[^"'\''>[:space:]]+' "$TMP_RESP" | head -n 1 | cut -d'=' -f2-)
    if [ -z "$ZIP_URL" ]; then
        ZIP_URL=$(grep -oiE 'https?://[^"'\''>[:space:]]+\.zip' "$TMP_RESP" | head -n 1)
    fi

    if [ -z "$ZIP_URL" ]; then
        echo "Error: Could not resolve the ZIP download URL from $LATEST_URL." >&2
        exit 1
    fi

    if [[ "$ZIP_URL" == /* ]]; then
        ZIP_URL="https://dividni.com$ZIP_URL"
    fi

    echo "Downloading from $ZIP_URL..."
    curl -fsSL "$ZIP_URL" -o "$TMP_ZIP"
else
    mv "$TMP_RESP" "$TMP_ZIP"
fi

echo "Extracting to $INSTALL_DIR..."
mkdir -p "$TMP_STAGE"
unzip -oq "$TMP_ZIP" -d "$TMP_STAGE"

mkdir -p "$INSTALL_DIR"
cp -rf "$TMP_STAGE"/. "$INSTALL_DIR"/

# Create extensionless wrapper commands for every app (any .dll with a matching .runtimeconfig.json)
for RUNTIME_CFG in "$INSTALL_DIR"/*.runtimeconfig.json; do
    [ -e "$RUNTIME_CFG" ] || continue
    APP_NAME=$(basename "$RUNTIME_CFG" .runtimeconfig.json)
    WRAPPER="$INSTALL_DIR/$APP_NAME"
    cat <<EOF > "$WRAPPER"
#!/usr/bin/env bash
exec dotnet "$INSTALL_DIR/$APP_NAME.dll" "\$@"
EOF
    chmod +x "$WRAPPER"
done

# Add ~/Dividni to PATH in ~/.bashrc and ~/.zshrc if not already present
EXPORT_LINE='export PATH="$HOME/Dividni:$PATH"'
for RC_FILE in "$HOME/.bashrc" "$HOME/.zshrc"; do
    if [ ! -f "$RC_FILE" ] && [ "$(basename "$RC_FILE")" = ".zshrc" ] && [ "$(uname)" = "Darwin" ]; then
        touch "$RC_FILE"
    fi
    if [ -f "$RC_FILE" ] && ! grep -Fq "$INSTALL_DIR" "$RC_FILE"; then
        echo "" >> "$RC_FILE"
        echo "$EXPORT_LINE" >> "$RC_FILE"
        echo "Added $INSTALL_DIR to $RC_FILE"
    fi
done

echo ""
echo "Dividni installed successfully! Restart your terminal (or run 'source ~/.bashrc' / 'source ~/.zshrc'), then run commands like McqTestGen or CwGen directly."
