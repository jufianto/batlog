# What drained it

`batlog top` ranks apps by energy, and says roughly what each one cost the battery.

## Sub-features

- `top-session` ranks the apps of one battery session, by ID or `last`.
- `top-week` ranks them over a range.
- `top-missing` explains an ID that does not exist, exit 1.

## How to get to it (user POV)

- Copy an ID from `batlog history`, then `batlog top --session <id>`; or `--session last`.
- `batlog top`, with `--today`, `--week`, `--since 12h` or `--live`.
- `batlog ui`, view 2, or Enter on a session in view 1: see [ui.md](ui.md).

## Driving it with instance.sh

Preconditions: a fresh run.

- **Find the session, then ask.** `{ instance.sh cli "$RUN" history --week; instance.sh cli "$RUN" top --session "$SESSION"; echo "exit $?"; } 2>&1 | tee "$EVIDENCE/top-session.txt"`. Docker Desktop `50%  ≈ 45% of battery`, Google Chrome `30%  ≈ 27%`, WindowServer ⚙ `20%  ≈ 18%`. The costs add up to the 90% used.
- **Last.** `instance.sh cli "$RUN" top --session last` prints the same table.
- **Week.** `instance.sh cli "$RUN" top --week` puts Google Chrome first: Docker Desktop was heavy only yesterday.
- **Missing ID.** `instance.sh cli "$RUN" top --session 0101-0000; echo "exit $?"` prints `no battery session 0101-0000 in the last 90 days`, exit 1.

## Gotchas

- `--live` reads this Mac's real apps, not the seed. It changes nothing, but its output is not repeatable.
- "Heaviest 30 min" is a tie in the seed (21.0 W throughout); the first half hour wins.
