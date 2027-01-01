# batlog verification map

Start with `../SKILL.md` (launch, doctor, steps). Every recipe starts from a fresh run. `instance.sh` and `term.sh` below
stand for `.claude/skills/verify-batlog/instance.sh` and `.../term.sh`.

| Feature | File |
|---|---|
| How long a charge lasted (`history`) | [battery-sessions.md](battery-sessions.md) |
| What drained it (`top`) | [what-drained-it.md](what-drained-it.md) |
| Now, and battery health (`status`, `health`) | [status-and-health.md](status-and-health.md) |
| The full-screen view (`ui`) | [ui.md](ui.md) |
| Recording in the background (`daemon`) | [recorder.md](recorder.md) |

Not mapped yet: `report`, `export`, shell completion, `--json` shapes (Go tests check those).

Expected numbers come from the seed by hand: 90% in 3 hours is 30.0 %/hr; Docker Desktop's 50% share of 90% used is 45%.
An entry point you did not drive is reported as not verified.
