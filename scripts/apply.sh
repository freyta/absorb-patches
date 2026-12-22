#!/usr/bin/env bash
# Applies the small edits to upstream Absorb. Idempotent; exits non-zero if an
# anchor line has moved, so a changed upstream fails the build loudly.
set -euo pipefail
UP="${1:?usage: apply.sh <upstream-dir>}"
HERE="$(cd "$(dirname "$0")/.." && pwd)"

API="$UP/lib/services/api_service.dart"
SETTINGS="$UP/lib/screens/settings_screen.dart"
MARKER='// ── All Bookmarks ──'

# 1. Register the new part file next to the existing ones
if ! grep -q "^part 'shelfmark_api.dart';" "$API"; then
  grep -q "^part 'bookorbit_email_api.dart';" "$API" || { echo "ERROR: part anchor not found in api_service.dart"; exit 1; }
  sed -i "/^part 'bookorbit_email_api.dart';/a part 'shelfmark_api.dart';" "$API"
fi
grep -q "^part 'shelfmark_api.dart';" "$API" || { echo "ERROR: part line not added"; exit 1; }

# 2. Import the screen in settings_screen.dart
if ! grep -q "screens/shelfmark_screen.dart" "$SETTINGS"; then
  grep -q "^import '../screens/admin_screen.dart';" "$SETTINGS" || { echo "ERROR: import anchor not found"; exit 1; }
  sed -i "/^import '..\/screens\/admin_screen.dart';/a import '..\/screens\/shelfmark_screen.dart';" "$SETTINGS"
fi
grep -q "screens/shelfmark_screen.dart" "$SETTINGS" || { echo "ERROR: import not added"; exit 1; }

# 3. Insert the Settings tile before the "All Bookmarks" row
if ! grep -q "Find a book (Shelfmark)" "$SETTINGS"; then
  [ "$(grep -c -F "$MARKER" "$SETTINGS")" = "1" ] || { echo "ERROR: expected exactly one settings anchor"; exit 1; }
  awk -v marker="$MARKER" -v snippet="$HERE/snippets/settings_tile.dart.txt" '
    !done && index($0, marker) {
      while ((getline line < snippet) > 0) print line
      done = 1
    }
    { print }
  ' "$SETTINGS" > "$SETTINGS.new"
  mv "$SETTINGS.new" "$SETTINGS"
fi
grep -q "Find a book (Shelfmark)" "$SETTINGS" || { echo "ERROR: settings tile not added"; exit 1; }

echo "apply.sh: ok"
