#!/bin/bash
set -euo pipefail

# ═══════════════════════════════════════════════════════════════
# Reminders on Email — Install Script
# Builds, installs, and configures the LaunchAgent
# ═══════════════════════════════════════════════════════════════

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="RemindersOnEmail"
BUNDLE_ID="com.suddharay.reminders-on-email"

INSTALL_DIR="$HOME/.local/bin"
BINARY_PATH="$INSTALL_DIR/reminders-on-email"
LOG_DIR="$HOME/Library/Logs/RemindersOnEmail"
LAUNCH_AGENT_DIR="$HOME/Library/LaunchAgents"
PLIST_SOURCE="$SCRIPT_DIR/LaunchAgent/$BUNDLE_ID.plist"
PLIST_DEST="$LAUNCH_AGENT_DIR/$BUNDLE_ID.plist"
CONFIG_PATH="$HOME/.reminders-on-email.json"

echo "═══════════════════════════════════════════════════"
echo "  💳 Reminders on Email — Installer"
echo "═══════════════════════════════════════════════════"
echo ""

# ── Step 1: Build ────────────────────────────────────────────
echo "🔨 Building in release mode..."
cd "$SCRIPT_DIR"
swift build -c release 2>&1

BUILD_PATH="$(swift build -c release --show-bin-path)/$APP_NAME"

if [ ! -f "$BUILD_PATH" ]; then
    echo "❌ Build failed — binary not found at $BUILD_PATH"
    exit 1
fi
echo "✅ Build successful"
echo ""

# ── Step 2: Install Binary ──────────────────────────────────
echo "📦 Installing binary..."
mkdir -p "$INSTALL_DIR"
cp "$BUILD_PATH" "$BINARY_PATH"
chmod +x "$BINARY_PATH"
echo "   → Installed to $BINARY_PATH"
echo ""

# ── Step 3: Create Log Directory ────────────────────────────
mkdir -p "$LOG_DIR"
echo "📝 Log directory: $LOG_DIR"
echo ""

# ── Step 4: Install LaunchAgent ─────────────────────────────
echo "⏰ Setting up LaunchAgent (daily at 5:30 AM)..."

# Unload existing agent if present
if launchctl list "$BUNDLE_ID" &>/dev/null; then
    echo "   → Unloading existing agent..."
    launchctl bootout "gui/$(id -u)/$BUNDLE_ID" 2>/dev/null || true
fi

# Copy and configure plist
mkdir -p "$LAUNCH_AGENT_DIR"
cp "$PLIST_SOURCE" "$PLIST_DEST"

# Replace placeholders with actual paths
sed -i '' "s|__BINARY_PATH__|$BINARY_PATH|g" "$PLIST_DEST"
sed -i '' "s|__LOG_DIR__|$LOG_DIR|g" "$PLIST_DEST"

# Load the agent
launchctl bootstrap "gui/$(id -u)" "$PLIST_DEST"
echo "   → LaunchAgent loaded: $BUNDLE_ID"
echo ""

# ── Step 5: Verify ──────────────────────────────────────────
echo "🔍 Verification:"
echo "   Binary:      $BINARY_PATH"
echo "   Config:      $CONFIG_PATH"
echo "   LaunchAgent: $PLIST_DEST"
echo "   Logs:        $LOG_DIR/"
echo ""

# ── Step 6: First Run Permission Trigger ────────────────────
echo "═══════════════════════════════════════════════════"
echo "  🚀 Running first-time setup..."
echo "═══════════════════════════════════════════════════"
echo ""
echo "⚠️  macOS will prompt you for Reminders access."
echo "   Please click 'Allow' when the dialog appears."
echo ""

# Run with --list-only to trigger the permission prompt
# without actually sending an email
"$BINARY_PATH" --list-only || true

echo ""
echo "═══════════════════════════════════════════════════"
echo "  ✅ Installation Complete!"
echo "═══════════════════════════════════════════════════"
echo ""
echo "  The app will run automatically every day at 5:30 AM."
echo ""
echo "  Useful commands:"
echo "    Test now:       $BINARY_PATH --dry-run"
echo "    Send now:       $BINARY_PATH"
echo "    View logs:      cat $LOG_DIR/stdout.log"
echo "    Uninstall:      launchctl bootout gui/$(id -u)/$BUNDLE_ID"
echo ""
