#!/usr/bin/env bash
set -euo pipefail
UP="${1:?usage: apply.sh <upstream-dir>}"
F="$UP/lib/services/api_service.dart"

# Register the new part file next to the existing ones
grep -q "part 'shelfmark_api.dart';" "$F" || \
  sed -i "/^part 'bookorbit_email_api.dart';/a part 'shelfmark_api.dart';" "$F"
grep -q "part 'shelfmark_api.dart';" "$F" || { echo "ERROR: could not add part line"; exit 1; }

echo "apply.sh done"