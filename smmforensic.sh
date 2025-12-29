#!/usr/bin/env bash
set -euo pipefail

# CONFIG
RED="\033[31m"
GRN="\033[32m"
RST="\033[0m"

TS="$(date -u +%Y%m%dT%H%M%SZ)"
REPORT="./SMM_COMPARISON_REPORT_${TS}.txt"

# Table widths
W1=26
W2=30
W3=30
W4=10
W5=52

# UTILS
require_root() {
  [[ "${EUID:-$(id -u)}" -eq 0 ]] || {
    echo "[-] Run as root"
    exit 1
  }
}

line() {
  printf "+-%-*s-+-%-*s-+-%-*s-+-%-*s-+-%-*s-+\n" \
    "$W1" "$(printf '%*s' "$W1" '' | tr ' ' '-')" \
    "$W2" "$(printf '%*s' "$W2" '' | tr ' ' '-')" \
    "$W3" "$(printf '%*s' "$W3" '' | tr ' ' '-')" \
    "$W4" "$(printf '%*s' "$W4" '' | tr ' ' '-')" \
    "$W5" "$(printf '%*s' "$W5" '' | tr ' ' '-')" \
  | tee -a "$REPORT"
}

# ✅ ONLY FIX: %s → %b
row() {
  printf "| %-*b | %-*b | %-*b | %-*b | %-*b |\n" \
    "$W1" "$1" \
    "$W2" "$2" \
    "$W3" "$3" \
    "$W4" "$4" \
    "$W5" "$5" \
  | tee -a "$REPORT"
}

hash_dir() {
  local d="$1"
  [[ -d "$d" ]] || { echo "NA"; return; }
  find "$d" -type f -maxdepth 4 2>/dev/null \
    | sort \
    | while read -r f; do
        printf "%s=%s\n" "$f" "$(sha256sum "$f" 2>/dev/null | awk '{print $1}')"
      done \
    | sha256sum | awk '{print $1}'
}

# SIGNAL COLLECTION
get_smramc()     { setpci -s 00:00.0 88.b 2>/dev/null || echo "NA"; }
get_bios_cntl()  { setpci -s 00:1f.0 dc.b 2>/dev/null || echo "NA"; }
hash_acpi()      { hash_dir /sys/firmware/acpi/tables; }
hash_efi()       { hash_dir /sys/firmware/efi/efivars; }
hash_power()     { hash_dir /sys/class/powercap; }
hash_cpufreq()   { hash_dir /sys/devices/system/cpu/cpufreq; }

hash_dmesg() {
  dmesg 2>/dev/null \
    | grep -iE 'SMI|SMM|SMRAM|TCO|watchdog|firmware|ACPI Error' \
    | sha256sum | awk '{print $1}'
}

smi_rate() {
  local p='SMI|TCO|iTCO|watchdog'
  local b a
  b=$(grep -Ei "$p" /proc/interrupts | awk '{s+=$2} END{print s+0}')
  sleep 5
  a=$(grep -Ei "$p" /proc/interrupts | awk '{s+=$2} END{print s+0}')
  echo $(((a - b) / 5))
}

# OPTION 1: BASELINE
create_baseline() {
  require_root
  local OUT="./SMM_BASELINE_${TS}.txt"

  {
    echo "SMRAMC=$(get_smramc)"
    echo "BIOS_CNTL=$(get_bios_cntl)"
    echo "ACPI_HASH=$(hash_acpi)"
    echo "EFI_HASH=$(hash_efi)"
    echo "POWERCAP_HASH=$(hash_power)"
    echo "CPUFREQ_HASH=$(hash_cpufreq)"
    echo "DMESG_FW_HASH=$(hash_dmesg)"
    echo "SMI_RATE=$(smi_rate)"
  } > "$OUT"
}

# OPTION 2: COMPARE
compare_baselines() {
  read -rp "Enter FULL PATH to baseline A: " A
  read -rp "Enter FULL PATH to baseline B: " B

  [[ -f "$A" && -f "$B" ]] || {
    echo "[-] One or both baseline paths invalid"
    exit 1
  }

  declare -A BA BB
  while IFS='=' read -r k v; do BA["$k"]="$v"; done < "$A"
  while IFS='=' read -r k v; do BB["$k"]="$v"; done < "$B"

  : > "$REPORT"

  line
  row "SIGNAL" "BASELINE A" "BASELINE B" "STATUS" "INTERPRETATION"
  line

  for k in "${!BA[@]}"; do
    a="${BA[$k]}"
    b="${BB[$k]:-MISSING}"

    if [[ "$a" != "$b" ]]; then
      row "$k" "$a" "$b" "${RED}ALERT${RST}" \
        "${RED}Invariant / behavioral drift (possible SMM data-only attack)${RST}"
    else
      row "$k" "$a" "$b" "OK" "No drift detected"
    fi
  done

  line
  echo "[+] Comparison report written to $REPORT"
}

# INTERACTIVE MENU (CASE STATEMENT)
echo ""
echo "===== SMM Data-Only Attack Detector ====="
echo "1) Create immutable SMM baseline"
echo "2) Compare two SMM baselines"
echo ""

read -rp "Select option (1 or 2): " CHOICE

case "$CHOICE" in
  1)
    create_baseline
    ;;
  2)
    compare_baselines
    ;;
  *)
    echo "Invalid option"
    exit 1
    ;;
esac
