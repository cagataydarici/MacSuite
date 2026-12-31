#!/bin/bash
# Otomatik QA duman testi: birim testleri, CLI salt-okunur tarama ve kritik sekmelerin açılış kontrolü.
set -euo pipefail
cd "$(dirname "$0")/.."

echo "→ Birim testleri…"
swift test 2>&1 | grep -E "Executed [0-9]+ tests" | tail -n 1

echo "→ CLI salt-okunur tarama…"
.build/debug/temizmac scan --category developer --min-size 1000000 >/dev/null
echo "  CLI tarama: ok"

if [ ! -x ".build/debug/MacSuiteApp" ]; then
  echo "Hata: .build/debug/MacSuiteApp yok (önce swift build)."
  exit 1
fi

OUT="${TMPDIR:-/tmp}/macsuite-qa"
mkdir -p "$OUT"
for lang in "" de es ja; do
  LABEL="${lang:-default}"
  for section in overview settings privacy processes storage; do
    LOG="$OUT/${LABEL}-$section.log"
    MACSUITE_SECTION="$section" MACSUITE_LANGUAGE="$lang" .build/debug/MacSuiteApp > "$LOG" 2>&1 &
    PID=$!
    sleep 3
    if kill -0 "$PID" 2>/dev/null; then
      STATUS="ok"
    else
      STATUS="FAIL"
    fi
    kill "$PID" 2>/dev/null || true
    wait "$PID" 2>/dev/null || true
    echo "  $LABEL/$section: $STATUS"
    if [ "$STATUS" = "FAIL" ]; then
      echo "--- $section log ---"
      cat "$LOG"
      exit 1
    fi
  done
done

echo "✔ QA smoke geçti (loglar: $OUT)"
