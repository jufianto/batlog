#!/usr/bin/env bash
# An isolated batlog for verification: own binary, own data folder with known history, no way to reach launchd.
#   instance.sh start                 prints RUN, SESSION and EVIDENCE
#   instance.sh doctor <RUN>          read-only: is this run worth driving?
#   instance.sh cli <RUN> <args...>   runs batlog on the run's data, with its exit code
#   instance.sh sql <RUN> <select>    a second, read-only view of what is stored
#   instance.sh stop <RUN>            ends the run's tmux server and removes its scratch; evidence stays
set -euo pipefail
skill=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$skill/../../.." && pwd)
usage="usage: instance.sh start | doctor <RUN> | cli <RUN> <args...> | sql <RUN> <select> | stop <RUN>"
cmd=${1:?$usage}
run=${2:-}
if [[ $cmd != start ]]; then
  [[ $(basename "$run") == batlog-verify.* && -d $run ]] || { echo "not a run folder: '$run'. $usage" >&2; exit 2; }
fi
# Everything batlog runs goes through this: HOME and BATLOG_HOME in the run folder, and a PATH with ioreg, pmset and
# a launchctl that only says no.
batlog() {
  env -i HOME="$run/home" BATLOG_HOME="$run/data" PATH="$run/bin" LANG=en_US.UTF-8 TERM="${TERM:-dumb}" "$run/batlog" "$@"
}
# Not `sqlite3 -readonly`: that cannot open a WAL database once batlog has closed it and removed the -wal file.
sql() { sqlite3 -init /dev/null -bail -cmd 'PRAGMA query_only=1' "$run/data/batlog.db" "$1"; }

case $cmd in
start)
  tmp=${TMPDIR:-/tmp}
  run=$(mktemp -d "${tmp%/}/batlog-verify.XXXXXX")
  evidence=${EVIDENCE:-$root/.verify-evidence/$(date +%Y%m%d-%H%M%S)}
  mkdir -p "$evidence" "$run/home" "$run/data" "$run/bin"
  echo "$evidence" >"$run/evidence"
  ln -s /usr/sbin/ioreg /usr/bin/pmset "$run/bin/"
  printf '#!/bin/sh\necho "launchctl is blocked in a verification run" >&2\nexit 113\n' >"$run/bin/launchctl"
  chmod +x "$run/bin/launchctl"
  version=verify-$(git -C "$root" describe --always --dirty)
  (cd "$root" && CGO_ENABLED=0 go build -ldflags "-X github.com/jufianto/batlog/cmd.version=$version" -o "$run/batlog" .)
  batlog daemon run --once >"$evidence/first-tick.log" # the app's own migrations make the schema
  env -i PATH=/usr/bin:/bin sqlite3 -bail "$run/data/batlog.db" <"$skill/seed.sql"
  "$0" doctor "$run"
  echo "RUN=$run"
  echo "SESSION=$(date -v-1d +%m%d)-0900"
  echo "EVIDENCE=$evidence"
  ;;
doctor)
  version=$(batlog --version)
  want=verify-$(git -C "$root" describe --always --dirty)
  [[ $version == *"$want" ]] || { echo "doctor: $version, but the checkout is $want: stale build" >&2; exit 1; }
  status=$(batlog daemon status --json)
  grep -qF "\"database\":\"$run/data/batlog.db\"" <<<"$status" || { echo "doctor: batlog is not on the scratch database: $status" >&2; exit 1; }
  grep -qF '"state":"not_installed"' <<<"$status" && grep -qF '"loaded":false' <<<"$status" ||
    { echo "doctor: batlog can see a recorder service, so the launchd fence is broken: $status" >&2; exit 1; }
  seeded=$(sql "select (select count(*) from samples) >= 9000 and (select count(*) from health) >= 101 and (select count(*) from apps where name = 'Docker Desktop') = 1")
  [[ $seeded == 1 ]] || { echo "doctor: the seed data is missing" >&2; exit 1; }
  echo "doctor: ok ($version, $run/data/batlog.db)"
  ;;
cli)
  shift 2
  if [[ " $* " == *" daemon "* && " $* " == *install\ * ]]; then
    echo "cli: 'daemon install' and 'daemon uninstall' are never run here: launchd has one batlog service per user, the real one" >&2
    exit 3
  fi
  batlog "$@"
  ;;
sql) sql "${3:?$usage}" ;;
stop)
  sock=$run/tmux.sock
  if [[ -S $sock ]] && pid=$(tmux -S "$sock" display-message -p '#{pid}' 2>/dev/null); then
    panes=$(tmux -S "$sock" list-panes -a -F '#{?pane_dead,,#{pane_pid}}')
    tmux -S "$sock" kill-server
    for p in $pid $panes; do
      for _ in $(seq 25); do kill -0 "$p" 2>/dev/null || break; sleep 0.2; done
      ! kill -0 "$p" 2>/dev/null || { echo "stop: process $p did not exit; $run kept" >&2; exit 1; }
    done
    echo "ended: tmux $pid, panes" $panes
  fi
  evidence=$(cat "$run/evidence")
  rm -rf "$run"
  echo "stopped; evidence stays in $evidence"
  ;;
*) echo "$usage" >&2; exit 2 ;;
esac
