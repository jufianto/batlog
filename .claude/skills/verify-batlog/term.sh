#!/usr/bin/env bash
# Drives batlog in a real terminal (the run's own tmux server; the user's tmux is never touched).
#   term.sh <RUN> '<step>' ['<step>' ...]
# Steps: "open ARGS" (batlog ARGS in a new window, closing the last one), "key KEY" (tmux names: 2, Down, Enter,
# Escape, q), "wait TEXT", "gone TEXT", "text", "shot FILE" (plain text, plus FILE.ansi with colour), "size WxH",
# "exit CODE" (the program ended by itself with this code).
set -euo pipefail
run=${1:?usage: term.sh <RUN> '<step>'...}
shift
[[ $(basename "$run") == batlog-verify.* && -d $run ]] || { echo "not a run folder: $run" >&2; exit 2; }
t() { env -u TMUX tmux -u -f /dev/null -S "$run/tmux.sock" "$@"; }
screen() { t capture-pane -p -t batlog; }
fail() { echo "FAILED: $1"; echo "--- on screen ---"; screen || true; exit 1; } >&2

for step in "$@"; do
  verb=${step%% *} arg=${step#* }
  case $verb in
  open)
    [[ " $arg " != *" daemon "*install\ * ]] || { echo "term: daemon install and uninstall are never run here" >&2; exit 3; }
    t kill-session -t batlog 2>/dev/null || true
    IFS=x read -r w h <<<"${TERM_SIZE:-120x40}"
    # remain-on-exit keeps the last screen and the exit code readable; its "Pane is dead" line would scroll the output.
    # shellcheck disable=SC2086
    t new-session -d -s batlog -x "$w" -y "$h" "sleep 0.3; exec env -i HOME='$run/home' BATLOG_HOME='$run/data' PATH='$run/bin' LANG=en_US.UTF-8 TERM=\"\$TERM\" '$run/batlog' $arg" \; set-option -t batlog remain-on-exit on \; set-option -t batlog remain-on-exit-format '' \; set-option -t batlog status off
    ;;
  key) t send-keys -t batlog "$arg" ;;
  size) t resize-window -t batlog -x "${arg%x*}" -y "${arg#*x}" ;;
  wait | gone)
    ok=
    for _ in $(seq "${TERM_WAIT:-100}"); do
      if screen | grep -qF -- "$arg"; then found=wait; else found=gone; fi
      [[ $found != "$verb" ]] || { ok=1; break; }
      sleep 0.1
    done
    [[ $ok ]] || fail "$step"
    ;;
  text) screen ;;
  shot) screen >"$arg"; t capture-pane -p -e -t batlog >"$arg.ansi" ;;
  exit)
    dead=
    for _ in $(seq 50); do
      dead=$(t display-message -p -t batlog '#{pane_dead} #{pane_dead_status}')
      [[ $dead == 1* ]] && break
      sleep 0.1
    done
    [[ $dead == "1 $arg" ]] || fail "$step: got '$dead' (1 = ended, then its code)"
    ;;
  *) echo "unknown step: $step" >&2; exit 2 ;;
  esac
  sleep 0.1
  echo "ok: $step"
done
