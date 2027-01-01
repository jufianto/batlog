# The full-screen view

`batlog ui` shows status, sessions, apps, report and health in one window, moved through with the keyboard.

## Sub-features

- `ui-views` switches between the four views.
- `ui-session` opens a battery session: its chart, milestones and top apps.
- `ui-small` asks for a bigger window below 80x24.
- `ui-quit` gives the terminal back, exit 0.

## How to get to it (user POV)

- `batlog ui` in a terminal. `1` to `4` or Tab switch views; `t` and `w` pick today or 7 days; `?` is help.

## Driving it with term.sh

Preconditions: a fresh run.

- **Open, last 7 days.** `term.sh "$RUN" "open ui" "wait 1 Battery · today" "key w" "wait 1 Battery · last 7 days" "wait $SESSION" "shot $EVIDENCE/ui-battery.txt"`. The list shows the same rows as `history --week`, newest first.
- **Open yesterday's session.** `term.sh "$RUN" "key Down" "key Enter" "wait session $SESSION" "wait ≈ 45% of battery" "shot $EVIDENCE/ui-session.txt"`. Milestones run from `100% yesterday 09:00` to `plugged in 12:00 at 10%`.
- **Other views.** `term.sh "$RUN" "key Escape" "key 2" "wait 2 Apps ·" "wait ████" "key 3" "wait 3 Report ·" "wait ── drain" "key 4" "wait health per day" "shot $EVIDENCE/ui-health.txt"`.
- **Small window.** `term.sh "$RUN" "size 79x23" "wait make the window at least 80×24" "size 80x24" "wait health per day"`.
- **Quit.** `term.sh "$RUN" "key q" "exit 0"`.

## Gotchas

- The sidebar is always on screen and holds view names, `cycles` and an app name. Wait for a view's title or content
  (`2 Apps ·`), not for a word the sidebar also has.
- The newest row is yesterday's charge, so `Down` once reaches yesterday's battery session.
- Without a terminal it exits 1 with `batlog ui needs a terminal`: that is what `instance.sh cli "$RUN" ui` shows.
