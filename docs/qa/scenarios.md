# Scenarios and feature index

Jobs from [ux-personas.md](../reference/ux-personas.md), one scenario each, all for Jufi at a terminal. How to drive a
feature by hand: [verify-batlog](../../.claude/skills/verify-batlog/features/README.md). Numbers are from its seed data.

## Scenarios

| ID | Job | Steps | Expected |
|---|---|---|---|
| STATUS-01 | "How full am I, and how long have I got?" | `batlog status` | Percent and source match macOS; drain and time left, or `collecting…` when it is too soon to say |
| DRAIN-01 | "That charge went fast. What drained it?" | `batlog history --week`, copy yesterday's ID, `batlog top --session <id>` | Docker Desktop first, 50%, ≈ 45% of battery; the costs add up to the 90% used |
| LAST-01 | "How long does my battery really last?" | `batlog history --week` | Yesterday 3h 00m at 30.0 %/hr, other days 4h 00m at 15.0 %/hr; sleep is not counted |
| HEALTH-01 | "Is the battery wearing out?" | `batlog health --trend` | Health, cycles, condition, and the decline: −0.60 %/month |
| REC-01 | "Keep recording, and don't make me think about it." | `batlog daemon install`, log out and in, `batlog daemon status` | `running`; a sample a minute, and no day missing |

## Feature index

No test runs the built program end to end. The `cmd` tests run the real command on a real SQLite file, with the battery,
launchctl and the clock faked. `cmd/journey_test.go` goes from the recorder's loop to `history` and `top --session`; the
others start from rows a test wrote.

| Feature | Scenario | Automated test | Manual check |
|---|---|---|---|
| Status | STATUS-01 | `cmd/status_test.go`, `internal/status`, `internal/battery` | `features/status-and-health.md` |
| Top apps | DRAIN-01 | `cmd/journey_test.go` (`TestRecordThenAsk`), `cmd/top_test.go`, `internal/top` | `features/what-drained-it.md`; against Activity Monitor: [CONTRIBUTING](../../CONTRIBUTING.md) |
| History | LAST-01 | `cmd/history_test.go`, `internal/history` | `features/battery-sessions.md` |
| Health | HEALTH-01 | `cmd/health_test.go`, `internal/health` | `features/status-and-health.md` |
| Recorder | REC-01 | `cmd/daemon_test.go`, `cmd/journey_test.go`, `internal/recorder`, `internal/launchd`, `internal/store`, `internal/energy` | The loop: `features/recorder.md`. Install, login and upgrade: by hand, on a Mac whose recording may stop |
| Full-screen view | DRAIN-01, by keyboard | `internal/ui` (golden screens), `cmd/ui_test.go` (same numbers as the commands) | `features/ui.md` |
| Report | not written yet | `cmd/report_test.go`, `internal/report` | |
| Export | not written yet | `cmd/export_test.go` | |
