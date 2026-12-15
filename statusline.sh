#!/bin/bash
# A simple Claude Code status line. Needs: bash and jq.
# Claude Code sends session info as JSON on stdin; we print one line.
# Shows: model + effort | 5-hour and weekly usage (with time to reset) | context | folder + git branch | memory | temperature | Docker | time

export LC_NUMERIC=C   # so numbers print as 11.4, not 11,4
input=$(cat)
if ! command -v jq >/dev/null 2>&1; then
  printf '⚠️ install jq to see the status line (brew install jq / sudo apt install jq) │ ⏰ %s' "$(date +%H:%M)"
  exit 0
fi
j() { printf '%s' "$input" | jq -r "$1 // empty" 2>/dev/null; }

model=$(j '.model.display_name')
effort=$(j '.effort.level')
five=$(j '.rate_limits.five_hour.used_percentage')   # subscription plans only
week=$(j '.rate_limits.seven_day.used_percentage')   # subscription plans only
ctx=$(j '.context_window.used_percentage')
five_reset=$(j '.rate_limits.five_hour.resets_at')
week_reset=$(j '.rate_limits.seven_day.resets_at')
dir=$(j '.workspace.current_dir')
ctx_in=$(j '.context_window.total_input_tokens')
ctx_max=$(j '.context_window.context_window_size')

# Small bar: 50 -> ███░░░
bar() { local n=$(( ${1%.*} * 6 / 100 )) s="" i; for i in 1 2 3 4 5 6; do [ "$i" -le "$n" ] && s="${s}█" || s="${s}░"; done; printf '%s' "$s"; }

# Time until a limit resets: 45m, 3h, 2d
left() { local d=$(( ${1%.*} - $(date +%s) )); [ "$d" -gt 0 ] || return; if [ "$d" -lt 3600 ]; then printf ' ↻%dm' $((d/60)); elif [ "$d" -lt 86400 ]; then printf ' ↻%dh' $((d/3600)); else printf ' ↻%dd' $((d/86400)); fi; }

out="🤖 $model"
[ -n "$effort" ] && out="$out ⚡$effort"
[ -n "$five" ] && out="$out │ 5h $(bar "$five") ${five%.*}%$([ -n "$five_reset" ] && left "$five_reset")"
[ -n "$week" ] && out="$out │ 7d $(bar "$week") ${week%.*}%$([ -n "$week_reset" ] && left "$week_reset")"
# Context: tokens used / window size, e.g. "ctx 324k/1000k (32%)"
if [ -n "$ctx_in" ] && [ -n "$ctx_max" ]; then
  out="$out │ ctx $(( ${ctx_in%.*} / 1000 ))k/$(( ${ctx_max%.*} / 1000 ))k"
  [ -n "$ctx" ] && out="$out (${ctx%.*}%)"
elif [ -n "$ctx" ]; then
  out="$out │ ctx ${ctx%.*}%"
fi

# Folder and git branch (* = uncommitted changes)
if [ -n "$dir" ]; then
  f="📁 ${dir##*/}"
  b=$(git -C "$dir" branch --show-current 2>/dev/null)
  if [ -n "$b" ]; then
    [ -n "$(git -C "$dir" status --porcelain 2>/dev/null | head -1)" ] && b="$b*"
    f="$f ⎇$b"
  fi
  out="$out │ $f"
fi

# --- Machine-specific part: works on macOS and Linux; anywhere else it stays empty ---
# Every command here is optional; if one fails, that part stays empty.
mem=""; temp=""
# Icon by chip temperature (rough bands): ❄️ cool, 🌡️ warm, 🔥 hot, 💥 very hot
heat() { if [ "$1" -lt 60 ]; then printf '❄️'; elif [ "$1" -lt 80 ]; then printf '🌡️'; elif [ "$1" -lt 95 ]; then printf '🔥'; else printf '💥'; fi; }
case "$(uname 2>/dev/null)" in
  Darwin)
    # Memory in use (active + wired + compressed), in GB
    mem=$(vm_stat 2>/dev/null | awk '/page size of/ {ps=$8} /Pages active/ {a=$3} /Pages wired/ {w=$4} /occupied by compressor/ {c=$5} END {if (ps) printf "%.1f", (a+w+c)*ps/1073741824}')
    # Chip temperature: optional helper built from soc-temp.c (see README). No helper, no temperature.
    helper="$HOME/.claude/soc-temp"
    if [ -x "$helper" ]; then
      t=$(perl -e 'alarm 3; exec @ARGV' "$helper" 2>/dev/null | sed -n 's/^soc_max=\([0-9][0-9]*\)\..*/\1/p')
      [ -n "$t" ] && temp="$(heat "$t") ${t}°C"
    fi
    ;;
  Linux)
    mem=$(free -m 2>/dev/null | awk '/^Mem:/ {printf "%.1f", $3/1024}')
    t=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null)   # millidegrees; the right zone varies by machine
    case "$t" in ''|*[!0-9]*) ;; *) temp="$(heat $((t / 1000))) $((t / 1000))°C" ;; esac
    ;;
esac
[ -n "$temp" ] && out="$out │ $temp"
[ -n "$mem" ] && out="$out │ 💠 ${mem}GB"
# Running Docker containers, only if Docker answers within 1 second (perl gives the time limit)
if command -v docker >/dev/null 2>&1 && command -v perl >/dev/null 2>&1; then
  n=$(perl -e 'alarm 1; exec @ARGV' docker ps -q 2>/dev/null | wc -l | tr -d ' ')
  [ -n "$n" ] && [ "$n" -gt 0 ] && out="$out │ 🐳 $n"
fi
# ---------------------------------------------------

# Time with a short zone name (SGT, EST, EDT...). Some zones only have a number like +08,
# so we fill in a few common ones by city; set STATUSLINE_TZ to force your own label.
tz=$(date +%Z)
case "$tz" in
  [+-]*)
    zone=${TZ:-$(readlink /etc/localtime 2>/dev/null | sed 's#.*zoneinfo/##')}
    [ -z "$zone" ] && [ -f /etc/timezone ] && zone=$(cat /etc/timezone)
    case "$zone" in
      Asia/Singapore) tz=SGT ;; Asia/Kuala_Lumpur) tz=MYT ;; Asia/Manila) tz=PHT ;;
      Asia/Bangkok|Asia/Ho_Chi_Minh) tz=ICT ;; Asia/Dubai) tz=GST ;; Asia/Taipei) tz=CST ;;
    esac ;;
esac
out="$out │ ⏰ $(date +%H:%M) ${STATUSLINE_TZ:-$tz}"
printf '%s' "$out"
