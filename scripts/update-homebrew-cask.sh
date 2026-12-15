#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
RAILBENCH_DIR="${RAILBENCH_DIR:-$PROJECT_ROOT/../railbench}"
CASK_FILE="$PROJECT_ROOT/Casks/railbench.rb"

cd "$PROJECT_ROOT"

RAW_VERSION="${1:-$(cargo metadata --no-deps --format-version 1 --manifest-path "$RAILBENCH_DIR/rust/Cargo.toml" 2>/dev/null | python3 -c "import sys, json; print(json.load(sys.stdin)['packages'][0]['version'])" 2>/dev/null || echo "26.12.1")}"
APP_VERSION="${RAW_VERSION#v}"
echo "=== Updating Homebrew Cask for RAILbench v${APP_VERSION} ==="

sha256_file() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | awk '{print $1}'
    else
        shasum -a 256 "$1" | awk '{print $1}'
    fi
}

ARM64_ZIP="$RAILBENCH_DIR/release/railbench-${APP_VERSION}-mac-arm64.zip"
X64_ZIP="$RAILBENCH_DIR/release/railbench-${APP_VERSION}-mac-x64.zip"

if [ -f "$ARM64_ZIP" ]; then
    echo "• Calculating SHA-256 for local arm64 ZIP: $ARM64_ZIP"
    SHA256_ARM64=$(sha256_file "$ARM64_ZIP")
else
    echo "⚠️  Local $ARM64_ZIP not found. Downloading from GitHub..."
    URL_ARM64="https://github.com/Nicolaikurz/railbench/releases/download/v${APP_VERSION}/railbench-${APP_VERSION}-mac-arm64.zip"
    SHA256_ARM64=$(curl -fsSL "$URL_ARM64" | (command -v sha256sum >/dev/null 2>&1 && sha256sum || shasum -a 256) | awk '{print $1}' || echo "__REPLACE_WITH_SHA256_ARM64__")
fi

if [ -f "$X64_ZIP" ]; then
    echo "• Calculating SHA-256 for local x64 ZIP: $X64_ZIP"
    SHA256_X64=$(sha256_file "$X64_ZIP")
else
    echo "⚠️  Local $X64_ZIP not found. Downloading from GitHub..."
    URL_X64="https://github.com/Nicolaikurz/railbench/releases/download/v${APP_VERSION}/railbench-${APP_VERSION}-mac-x64.zip"
    SHA256_X64=$(curl -fsSL "$URL_X64" | (command -v sha256sum >/dev/null 2>&1 && sha256sum || shasum -a 256) | awk '{print $1}' || echo "__REPLACE_WITH_SHA256_X64__")
fi

echo "  arm64 sha256: $SHA256_ARM64"
echo "  x64   sha256: $SHA256_X64"

mkdir -p "$PROJECT_ROOT/Casks"

cat > "$CASK_FILE" <<EOF
cask "railbench" do
  arch arm: "arm64", intel: "x64"

  version "${APP_VERSION}"
  sha256 arm:   "${SHA256_ARM64}",
         intel: "${SHA256_X64}"

  url "https://github.com/Nicolaikurz/railbench/releases/download/v#{version}/railbench-#{version}-mac-#{arch}.zip"
  name "RAILbench"
  desc "Model railway track planning and layout simulation tool"
  homepage "https://github.com/Nicolaikurz/railbench"

  livecheck do
    url :url
    strategy :github_latest
  end

  auto_updates false
  depends_on macos: :big_sur

  app "RAILbench.app"

  zap trash: [
    "~/Library/Application Support/railbench",
    "~/Library/Preferences/io.github.Nicolaikurz.railbench.plist",
    "~/Library/Preferences/de.railbench.app.plist",
    "~/Library/Saved Application State/io.github.Nicolaikurz.railbench.savedState",
    "~/Library/Saved Application State/de.railbench.app.savedState",
  ]
end
EOF

echo "✓ Updated Cask file: $CASK_FILE"
