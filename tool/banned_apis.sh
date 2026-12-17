#!/usr/bin/env bash
set -euo pipefail

failed=0

check_hits() {
  local label="$1"
  local hits="$2"
  if [[ -n "$hits" ]]; then
    echo "BANNED API ($label):"
    echo "$hits"
    failed=1
  fi
}

existing_dirs=()
for d in lib packages test integration_test tool; do
  if [[ -d "$d" ]]; then
    existing_dirs+=("$d")
  fi
done

lib_dirs=()
for d in lib packages/quish_engine/lib; do
  if [[ -d "$d" ]]; then
    lib_dirs+=("$d")
  fi
done

# 1. No print( or debugPrint( in app lib/ or engine lib/
if [[ ${#lib_dirs[@]} -gt 0 ]]; then
  hits=$(grep -rnE --include='*.dart' '\b(print|debugPrint)\s*\(' "${lib_dirs[@]}" || true)
  check_hits "print/debugPrint in lib" "$hits"
fi

# 2. No package:http/ or package:dio/ anywhere in Dart sources or pubspec.yaml
if [[ ${#existing_dirs[@]} -gt 0 ]]; then
  hits=$(grep -rnE --include='*.dart' 'package:(http|dio)/' "${existing_dirs[@]}" || true)
  check_hits "package:http or package:dio" "$hits"
fi
pubspecs=(pubspec.yaml)
if [[ -f packages/quish_engine/pubspec.yaml ]]; then
  pubspecs+=(packages/quish_engine/pubspec.yaml)
fi
hits=$(grep -rnE '^\s*(http|dio):' "${pubspecs[@]}" || true)
check_hits "http or dio dependency" "$hits"

# 3. No dart:io in lib/ outside lib/net/, lib/data/db/, lib/platform/ (or in engine lib/)
if [[ -d lib ]]; then
  hits=$(grep -rnE --include='*.dart' 'dart:io' lib | grep -vE '^lib/(net|data/db|platform)/' || true)
  check_hits "dart:io outside allowed lib/ dirs" "$hits"
fi
if [[ -d packages/quish_engine/lib ]]; then
  hits=$(grep -rnE --include='*.dart' 'dart:io' packages/quish_engine/lib || true)
  check_hits "dart:io in engine lib" "$hits"
fi

# 4. No raw network types outside lib/net/
if [[ ${#lib_dirs[@]} -gt 0 ]]; then
  hits=$(grep -rnE --include='*.dart' '\b(HttpClient|Socket|SecureSocket|RawSocket|InternetAddress)\b' "${lib_dirs[@]}" | grep -vE '^lib/net/' || true)
  check_hits "network APIs outside lib/net/" "$hits"
fi

exit "$failed"
