# Now, and battery health

`batlog status` says how full the battery is and how long it will last. `batlog health` says how worn it is.

## Sub-features

- `status-now` shows percent, power source, watts and the app using the most energy.
- `health-now` shows real capacity against design, cycles and condition.
- `health-trend` shows the decline per month.

## How to get to it (user POV)

- `batlog status`; `batlog health`, with `--trend`.
- `batlog ui`: the sidebar and view 4, see [ui.md](ui.md).

## Driving it with instance.sh

Preconditions: a fresh run, on a Mac with a battery.

- **Status.** `{ pmset -g batt; instance.sh cli "$RUN" status; echo "exit $?"; } 2>&1 | tee "$EVIDENCE/status.txt"`. The percent and the power source match what `pmset` says. Exit 0.
- **Health and trend.** `{ instance.sh cli "$RUN" health --trend; echo "exit $?"; } 2>&1 | tee "$EVIDENCE/health.txt"`. The last line is the seed's: `91.8% → 90.0%   ≈ −0.60 %/month`. Exit 0.

## Gotchas

- Level, watts, cycles and capacity are **this Mac's real battery**, read through `ioreg`; there is no way to point it at
  a fake one. Only the trend and the "worst now" app come from the seed, so the health figure and the trend disagree.
- `drain` says `collecting…` on battery: the seed has no battery time today. The drain maths is covered by Go tests.
- Percent can differ from `pmset` by 1 when the two reads fall on either side of a step.
