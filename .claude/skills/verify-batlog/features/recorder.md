# Recording in the background

A recorder writes the battery level and each app's energy once a minute. Every other command reads what it wrote.

## Sub-features

- `recorder-run` writes a sample a minute and each app's energy, until it is stopped.
- `recorder-status` says whether recording is on, and what to do if not.
- `recorder-install` starts it at every login. **Not driven here**: see SKILL.md.

## How to get to it (user POV)

- `batlog daemon install`, once; then `batlog daemon status`, `logs`, `uninstall`.
- `batlog daemon run` is what launchd runs; by hand it is for debugging.

## Driving it with term.sh

Preconditions: a fresh run, on a Mac with a battery. Takes about 65 seconds.

- **Before.** `instance.sh sql "$RUN" "select count(*) from samples; select count(*) from apps" | tee "$EVIDENCE/rows-before.txt"`. The second number is 3, the seed's apps.
- **Record two ticks.** `term.sh "$RUN" "open daemon run" "wait batlog daemon started" "shot $EVIDENCE/recorder.txt"; sleep 62; term.sh "$RUN" "key C-c" "wait batlog daemon stopped" "exit 0"`.
- **Stored.** `instance.sh sql "$RUN" "select count(*) from samples; select count(*) from apps; select datetime(ts,'unixepoch','localtime'), pct, on_ac from samples order by ts desc limit 2" | tee "$EVIDENCE/rows-after.txt"`. Two more samples, 60 s apart, with the percent `pmset -g batt` shows, and more apps than 3.
- **Status.** `instance.sh cli "$RUN" daemon status` says `not installed`, gives the `batlog daemon install` hint and names the database under `$RUN`.

## Gotchas

- The first tick only sets the energy baseline: app energy appears with the second, hence the minute.
- It adds a real battery reading after the seed's, so later recipes see a new session. Use a fresh run for them.
- It reads the real energy counters without changing them. The real recorder keeps its own and is not affected.
- `daemon logs` says `no log yet`: run by hand, the recorder writes to the terminal.
