#!/usr/bin/env bash
set -e

INSTALL_DIR="$HOME/Dividni"
ZIP_URL="https://dividni.com/latest"
TMP_ZIP="/tmp/dividni_latest.zip"

echo "Downloading latest Dividni..."
curl -fsSL "$ZIP_URL" -o "$TMP_ZIP"

echo "Extracting to $INSTALL_DIR..."
mkdir -p "$INSTALL_DIR"
unzip -oq "$TMP_ZIP" -d "$INSTALL_DIR"
rm -f "$TMP_ZIP"

# Create extensionless wrapper commands for every app
for RUNTIME_CFG in "$INSTALL_DIR"/*.runtimeconfig.json; do
    APP_NAME=$(basename "$RUNTIME_CFG" .runtimeconfig.json)
    WRAPPER="$INSTALL_DIR/$APP_NAME"
    cat <<EOF > "$WRAPPER"
#!/usr/bin/env bash
exec dotnet "$INSTALL_DIR/$APP_NAME.dll" "\$@"
EOF
    chmod +x "$WRAPPER"
done

# Add ~/Dividni to PATH in ~/.zshrc and ~/.bashrc if not already present
EXPORT_LINE='export PATH="$HOME/Dividni:$PATH"'
for RC_FILE in "$HOME/.zshrc" "$HOME/.bashrc"; do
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
echo "Dividni installed successfully! Restart your terminal (or run 'source ~/.zshrc'), then run commands like McqTestGen or CwGen directly."
