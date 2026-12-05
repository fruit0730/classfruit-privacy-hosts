#!/system/bin/sh

MODDIR=${0%/*}
DATA_DIR=/data/adb/classfruit_hosts
BASE_HOSTS="$MODDIR/base.hosts"
CUSTOM_LIST="$DATA_DIR/custom.txt"
OUTPUT_HOSTS="$DATA_DIR/hosts"
TMP_HOSTS="$DATA_DIR/hosts.new"

mkdir -p "$DATA_DIR" 2>/dev/null
[ -f "$CUSTOM_LIST" ] || : > "$CUSTOM_LIST"

base_is_sane() {
  [ -f "$BASE_HOSTS" ] || return 1
  size=$(wc -c < "$BASE_HOSTS" 2>/dev/null | tr -d ' ')
  [ -n "$size" ] && [ "$size" -gt 0 ] && [ "$size" -le 1048576 ] || return 1
  head -n 2 "$BASE_HOSTS" 2>/dev/null | grep -q 'ClassFruit 隐私 Hosts'
}

same_file() {
  a=$(stat -c %d:%i "$1" 2>/dev/null)
  b=$(stat -c %d:%i "$2" 2>/dev/null)
  [ -n "$a" ] && [ "$a" = "$b" ]
}

normalize_domain() {
  printf '%s' "$1" | tr 'A-Z' 'a-z' | sed -e 's#^https\{0,1\}://##' -e 's#[/:].*$##' -e 's#\.$##'
}

valid_domain() {
  d="$1"
  [ -n "$d" ] || return 1
  [ ${#d} -le 253 ] || return 1
  printf '%s' "$d" | grep -Eq '^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?(\.[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?)+$'
}

list_domains() {
  awk '!/^[[:space:]]*#/ && NF { print $1 }' "$CUSTOM_LIST" | while IFS= read -r raw; do
    d=$(normalize_domain "$raw")
    valid_domain "$d" && printf '%s\n' "$d"
  done | sort -u
}

count_base() {
  awk '$1 == "127.0.0.1" && $2 != "localhost" { n++ } END { print n + 0 }' "$BASE_HOSTS"
}

generate_hosts() {
  base_is_sane || return 1
  if same_file "$BASE_HOSTS" "$OUTPUT_HOSTS"; then
    return 1
  fi
  {
    echo "# classfruit_generated"
    cat "$BASE_HOSTS"
    echo
    echo "# ============ WebUI 自定义拦截 ============"
    list_domains | while IFS= read -r d; do
      echo "127.0.0.1 $d"
      echo "::1 $d"
    done
  } > "$TMP_HOSTS" || return 1
  cat "$TMP_HOSTS" > "$OUTPUT_HOSTS" || return 1
  rm -f "$TMP_HOSTS"
  return 0
}

is_effective() {
  head -n 1 /system/etc/hosts 2>/dev/null | grep -q '^# classfruit_generated$' &&
    ls -Z /system/etc/hosts 2>/dev/null | grep -q 'u:object_r:system_file:s0'
}

apply_hosts() {
  generate_hosts || return 1
  chmod 644 "$OUTPUT_HOSTS" 2>/dev/null
  chcon u:object_r:system_file:s0 "$OUTPUT_HOSTS" 2>/dev/null
  if ! is_effective; then
    mount --bind "$OUTPUT_HOSTS" /system/etc/hosts 2>/dev/null || return 1
  fi
  return 0
}

case "$1" in
  status)
    if ! base_is_sane; then
      printf 'effective=0\nbase=0\ncustom=0\ntotal=0\nerror=base_invalid\n'
      exit 4
    fi
    effective=0
    is_effective && effective=1
    base=$(count_base)
    custom=$(list_domains | wc -l | tr -d ' ')
    total=$((base + custom))
    printf 'effective=%s\nbase=%s\ncustom=%s\ntotal=%s\n' "$effective" "$base" "$custom" "$total"
    ;;
  list)
    list_domains
    ;;
  add)
    base_is_sane || { echo "base_invalid"; exit 4; }
    d=$(normalize_domain "$2")
    valid_domain "$d" || { echo "invalid"; exit 3; }
    if list_domains | grep -Fxq "$d"; then
      echo "exists"
    else
      echo "$d" >> "$CUSTOM_LIST"
      apply_hosts || { echo "apply_failed"; exit 5; }
      echo "ok"
    fi
    ;;
  remove)
    base_is_sane || { echo "base_invalid"; exit 4; }
    d=$(normalize_domain "$2")
    valid_domain "$d" || { echo "invalid"; exit 3; }
    awk -v d="$d" '!/^[[:space:]]*#/ && $1 == d { next } { print }' "$CUSTOM_LIST" > "$CUSTOM_LIST.tmp"
    cat "$CUSTOM_LIST.tmp" > "$CUSTOM_LIST"
    rm -f "$CUSTOM_LIST.tmp"
    apply_hosts || { echo "apply_failed"; exit 5; }
    echo "ok"
    ;;
  clear)
    base_is_sane || { echo "base_invalid"; exit 4; }
    : > "$CUSTOM_LIST"
    apply_hosts || { echo "apply_failed"; exit 5; }
    echo "ok"
    ;;
  apply)
    base_is_sane || { echo "base_invalid"; exit 4; }
    apply_hosts || { echo "apply_failed"; exit 5; }
    echo "ok"
    ;;
  *)
    echo "usage: ctl.sh status|list|add <domain>|remove <domain>|clear|apply"
    exit 2
    ;;
esac
