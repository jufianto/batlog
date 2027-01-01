---
name: verify-batlog
description: Build batlog and drive it on a scratch data folder with known history, to prove a change the way a Mac user at a terminal sees it. Covers the commands, the full-screen `batlog ui` and the recorder loop. Use after changing anything batlog prints, draws, stores or records, before calling it done, or to reproduce a bug. Never the installed batlog or its data.
---

# Verify batlog

Surface: the `batlog` command and `batlog ui`, in a terminal. macOS only; the live readings need a Mac with a battery.

**Never touch the real one.** batlog may be recording on this Mac. Do not run the `batlog` on `PATH`, and do not open
`~/Library/Application Support/batlog`. Everything goes through the two scripts below, which set `BATLOG_HOME` and
`HOME` to a scratch folder.

**Not covered here: `batlog daemon install` and `uninstall`.** launchd has one batlog service per user,
`dev.jufi.batlog`, and no setting moves it, so either command would stop the real recorder. The scripts refuse both,
and the run has a `launchctl` that only fails. Go tests cover them with a fake launchctl (`cmd/daemon_test.go`,
`internal/launchd`); the real thing is a check by hand.

## Launch

From the repo root:

```sh
.claude/skills/verify-batlog/instance.sh start
```

Builds the checkout, lets batlog create its own database, replaces the contents with `seed.sql` and runs the doctor.
Ready is the `doctor: ok` line. It prints three values; shell variables do not survive between agent calls, so copy
them into each command:

- `RUN`: the scratch folder.
- `SESSION`: yesterday's battery session ID, such as `1231-0900`.
- `EVIDENCE`: where proof goes, `.verify-evidence/<time>/` (git-ignored) unless you set `EVIDENCE=/some/dir`.

Seed, in local time: ordinary days are unplugged 09:00 at 100%, plugged in 13:00 at 40%, full 14:00. **Yesterday** is
the bad one: unplugged 09:00 at 100%, plugged in 12:00 at 10%, full 13:30, half the energy from Docker Desktop. Today
is on AC. Health falls from 92.0% to 90.0% over 100 days. No accounts, no network.

The build is a snapshot: after changing code, `stop` and `start` again. Runs can work side by side.

## Doctor

```sh
.claude/skills/verify-batlog/instance.sh doctor "$RUN"
```

Read-only. Checks the build against the checkout, that batlog is on the scratch database and cannot see the real
service, and the seed. It cannot see uncommitted edits made after `start`.

## Drive

One command, with its real exit code:

```sh
.claude/skills/verify-batlog/instance.sh cli "$RUN" history --week
```

Anything that needs a terminal (`ui`, the recorder loop, colour):

```sh
.claude/skills/verify-batlog/term.sh "$RUN" "open ui" "wait 1 Battery ·" "key w" "wait $SESSION" "text"
```

Steps run in order and stop at the first failure, which prints the screen. The program stays open between calls, in
the run's own tmux server.

| Step | Does |
|---|---|
| `open ARGS` | runs `batlog ARGS` in a fresh 120x40 terminal (`TERM_SIZE=80x24` changes it) |
| `key KEY` | one key, tmux names: `2`, `w`, `Down`, `Enter`, `Escape`, `C-c` |
| `wait TEXT` / `gone TEXT` | up to 10 s, on one line of the screen |
| `text` | prints the screen |
| `shot FILE` | saves the screen as text, and with colour codes as `FILE.ansi` |
| `size WxH` | resizes the window |
| `exit CODE` | the program ended by itself with this code |

Recipes per feature: [features/README.md](features/README.md).

## Evidence

Put in `$EVIDENCE` the command, its output and its exit code, and for the UI a `shot` before and after the key:

```sh
{ .claude/skills/verify-batlog/instance.sh cli "$RUN" history --week; echo "exit $?"; } 2>&1 | tee "$EVIDENCE/history.txt"
```

For a change to what is stored, add a second view: `instance.sh sql "$RUN" "select …"` (refuses writes). Take it before
`stop`: the database goes with the run. Seed by changing `seed.sql`, never by writing the rows you are about to prove.

Evidence can hold this Mac's battery reading and, from the recorder, the names of its running apps. Do not commit it or
paste it in a public issue.

## Cleanup

```sh
.claude/skills/verify-batlog/instance.sh stop "$RUN"
```

Ends the run's tmux server and whatever ran in it, and removes `RUN`. `EVIDENCE` stays. Run it after a failed attempt
too.

## Keep it true

Re-run `/create-verification-skill` when the way batlog starts or finds its data changes. Add a feature file when a
command or a view is added, and extend `seed.sql` after a migration.
