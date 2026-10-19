#!/usr/bin/env bash
# Terminal output helpers. Everything goes to stderr so stdout stays free for
# values scripts hand to each other. Colors are off when stderr is not a
# terminal or NO_COLOR is set. Source this, don't run it.

if [[ -t 2 && -z "${NO_COLOR:-}" ]]; then
  BOLD=$'\e[1m' DIM=$'\e[2m' RED=$'\e[31m' GREEN=$'\e[32m'
  YELLOW=$'\e[33m' CYAN=$'\e[36m' RESET=$'\e[0m'
else
  BOLD="" DIM="" RED="" GREEN="" YELLOW="" CYAN="" RESET=""
fi

banner() { printf '\n%s%s%s\n%s%s%s\n' "$BOLD" "$1" "$RESET" "$DIM" "$2" "$RESET" >&2; }
step() { printf '\n%s▸ %s%s\n' "$BOLD$CYAN" "$1" "$RESET" >&2; }
info() { printf '  %s%s%s\n' "$DIM" "$1" "$RESET" >&2; }
ok() { printf '  %s✔%s %s\n' "$GREEN" "$RESET" "$1" >&2; }
warn() { printf '  %s!%s %s\n' "$YELLOW" "$RESET" "$1" >&2; }

die() {
  printf '\n%s✘ error:%s %s\n' "$BOLD$RED" "$RESET" "$*" >&2
  exit 1
}

# run_step <label> <logfile> <command...>
# Runs the command with its output sent to <logfile>, showing a spinner and
# elapsed time. On failure the end of the log is printed and the script exits.
run_step() {
  local label="$1" logfile="$2"
  shift 2
  local frames='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏' start=$SECONDS i=0 pid status=0

  mkdir -p "$(dirname "$logfile")"
  "$@" >"$logfile" 2>&1 &
  pid=$!

  if [[ -t 2 ]]; then
    while kill -0 "$pid" 2>/dev/null; do
      printf '\r  %s%s%s %s %s%ds%s' "$CYAN" "${frames:$((i++ % ${#frames})):1}" "$RESET" \
        "$label" "$DIM" $((SECONDS - start)) "$RESET" >&2
      sleep 0.1
    done
    printf '\r\033[K' >&2
  fi

  wait "$pid" || status=$?
  if ((status == 0)); then
    ok "$label ${DIM}($((SECONDS - start))s)${RESET}"
  else
    printf '  %s✘%s %s\n\n' "$RED" "$RESET" "$label" >&2
    tail -n 25 "$logfile" >&2
    die "$label failed, full log: $logfile"
  fi
}
