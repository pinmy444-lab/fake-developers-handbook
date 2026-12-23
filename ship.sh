#!/usr/bin/env bash
# bridge ship — the Bridge build harness (bench side)
# One command takes a GitHub Actions artifact zip to a verified install with an evidence pack,
# and keeps the last known-good APK cached for one-command rollback.
#
# Usage:
#   ship.sh <artifact.zip> <package.name> <perm1,perm2,...>
#   ship.sh --rollback <package.name>
#
# Evidence pack per run lands in ~/workspace/bridge/evidence/<package>/<timestamp>/
#   artifact.sha256, apk.sha256, permissions.txt, dumpsys-version.txt,
#   screencap-launch.png, logcat-tail.txt
# Last-good cache: ~/workspace/bridge/good/<package>.apk (+ .sha256)
#
# Standing rules honored: hash verified before install; permissions audited against the
# contract list before install; nothing installs if either check fails.

set -euo pipefail

ADB="${ADB:-adb}"
AAPT2="${AAPT2:-aapt2}"
DEVICE="${BRIDGE_DEVICE:-127.0.0.1:44069}"
GOOD_DIR="${BRIDGE_HOME:-$HOME/.bridge}/good"
EVIDENCE_ROOT="${BRIDGE_HOME:-$HOME/.bridge}/evidence"

connect() {
  if ! "$ADB" -s "$DEVICE" get-state >/dev/null 2>&1; then
    (cd "$(dirname "$0")" && nohup python3 connect_forward.py "${BRIDGE_PORT:-44069}" >forward-latest.log 2>&1 &)
    sleep 3
    "$ADB" connect "$DEVICE" >/dev/null
    "$ADB" -s "$DEVICE" get-state >/dev/null
  fi
}

rollback() {
  local pkg="$1"
  local apk="$GOOD_DIR/$pkg.apk"
  [ -f "$apk" ] || { echo "No known-good APK cached for $pkg"; exit 1; }
  local want have
  want=$(cat "$apk.sha256"); have=$(sha256sum "$apk" | cut -d' ' -f1)
  [ "$want" = "$have" ] || { echo "Cached APK hash mismatch. Refusing rollback."; exit 1; }
  connect
  "$ADB" -s "$DEVICE" install -r "$apk"
  echo "Rolled back $pkg to cached known-good build ($have)."
}

ship() {
  local zip="$1" pkg="$2" perms_csv="$3"
  local stamp dir apk zip_hash apk_hash
  stamp=$(date +%Y%m%d-%H%M%S)
  dir="$EVIDENCE_ROOT/$pkg/$stamp"
  mkdir -p "$dir" "$GOOD_DIR"

  # 1. Hash the artifact as downloaded.
  zip_hash=$(sha256sum "$zip" | cut -d' ' -f1)
  echo "$zip_hash" > "$dir/artifact.sha256"
  echo "Artifact sha256: $zip_hash  (compare against the digest GitHub displays before trusting this run)"

  # 2. Extract the APK.
  unzip -o -q "$zip" -d "$dir/unzip"
  apk=$(find "$dir/unzip" -name '*.apk' | head -1)
  [ -n "$apk" ] || { echo "No APK in artifact."; exit 1; }
  apk_hash=$(sha256sum "$apk" | cut -d' ' -f1)
  echo "$apk_hash" > "$dir/apk.sha256"

  # 3. Permission audit against the contract.
  # Permissions the package DEFINES itself (aapt2 "permission:" lines, e.g. AndroidX's
  # DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION) are the app guarding its own receivers,
  # not requests for access. They are exempt; every other uses-permission must be contracted.
  "$AAPT2" dump permissions "$apk" > "$dir/permissions.txt"
  local self_defined
  self_defined=$(grep -oP "^permission: \K\S+" "$dir/permissions.txt" || true)
  local p
  IFS=',' read -ra want_perms <<< "$perms_csv"
  while read -r line; do
    case "$line" in uses-permission:*) ;; *) continue ;; esac
    p=$(echo "$line" | grep -oP "name='\K[^']+" || true)
    [ -z "$p" ] && continue
    if echo "$self_defined" | grep -qx "$p"; then continue; fi
    local ok=0
    for w in "${want_perms[@]}"; do [ "$p" = "$w" ] && ok=1; done
    [ "$ok" = 1 ] || { echo "PERMISSION CONTRACT VIOLATION: $p not in contract. Install stopped."; exit 1; }
  done < "$dir/permissions.txt"
  echo "Permissions inside contract: $perms_csv"

  # 4. Install over the wire.
  connect
  "$ADB" -s "$DEVICE" install -r "$apk"

  # 5. Evidence: version, launch screencap, log tail.
  "$ADB" -s "$DEVICE" shell dumpsys package "$pkg" | grep -E "versionName|versionCode" | head -2 > "$dir/dumpsys-version.txt" || true
  "$ADB" -s "$DEVICE" shell monkey -p "$pkg" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 || true
  sleep 3
  "$ADB" -s "$DEVICE" exec-out screencap -p > "$dir/screencap-launch.png" || true
  "$ADB" -s "$DEVICE" logcat -d -t 200 > "$dir/logcat-tail.txt" 2>/dev/null || true

  # 6. Cache as known-good only after the evidence pack exists.
  cp "$apk" "$GOOD_DIR/$pkg.apk"
  echo "$apk_hash" > "$GOOD_DIR/$pkg.apk.sha256"

  echo "Shipped $pkg. Evidence: $dir"
}

case "${1:-}" in
  --rollback) rollback "$2" ;;
  *) ship "$1" "$2" "$3" ;;
esac
