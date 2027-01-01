# How long a charge lasted

`batlog history` lists each time the Mac ran on battery and each charge, with lengths and drain.

## Sub-features

- `history-week` lists the battery sessions and charges of the last 7 days.
- `history-id` gives each session an ID that `top --session` takes.
- `history-usage` rejects a wrong flag with exit 2.

## How to get to it (user POV)

- `batlog history`, with `--today` (default), `--week`, `--since 3d` or `--events`.
- `batlog ui`, view 1: see [ui.md](ui.md).

## Driving it with instance.sh

Preconditions: a fresh run.

- **Week.** `{ instance.sh cli "$RUN" history --week; echo "exit $?"; } 2>&1 | tee "$EVIDENCE/history.txt"`. The `$SESSION` row reads `3h 00m awake   100% → 10%   30.0 %/hr`; the other days read `4h 00m awake   100% → 40%   15.0 %/hr`. Yesterday's 12:00 charge reads `10% → 100%   full in 1h 30m`. Exit 0.
- **Headline.** The same output says `first charge` at 40%, `last on battery    yesterday 09:00  (at 100%)` and `battery lasted     3h 00m`.
- **Wrong flag.** `instance.sh cli "$RUN" history --bogus; echo "exit $?"` prints `batlog: unknown flag: --bogus`, exit 2.

## Gotchas

- Totals and "so far" figures grow with the clock. Assert yesterday's rows, not the totals line.
- `--today` has little in it: today is on AC in the seed, and empty before 08:00.
- The last charge turns into `(data gap)` once the seed is a few minutes old: nothing is recording. That is correct.
- A range that starts before the seed (`--since 30d`) adds real plug events from this Mac's `pmset` log, tagged `(pmset)`.
