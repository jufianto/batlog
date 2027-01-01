# batlog user persona and UX rules

Status: Draft 2027-01-01; Jufi confirmed the users and the first job the same day, 5 tags still marked assumed
Sources: [PRD](../prd/tracker.md), [README](../../README.md), [specs](../specs/). No other user has been observed yet.

One surface, the terminal (commands and `batlog ui`), and one main persona. Others, lowest priority: developers who find
it on Homebrew (doc: PRD); none known today (Jufi, 2027-01-01).

## Jufi: the Mac user at a terminal (main persona)

- **Who:** developer on a MacBook, running heavy tools such as Docker, browsers and IDEs (doc: PRD). Owner of batlog.
- **Device:** Apple Silicon MacBook, macOS 15 (doc: README), a dark terminal at least 80x24 (assumed).
- **Digital confidence:** high in a shell; does not know battery terms such as raw capacity or coalition (assumed).
  Runs the command again with `--help` before opening the docs (assumed).
- **Language:** plain English (code: `cmd/`).
- **Jobs**, most frequent first (the first: Jufi, 2027-01-01; the order of the rest assumed):
  1. "How full am I, and how long have I got?"
  2. "That charge went fast. What drained it?" (doc: README)
  3. "How long does my battery really last?" (doc: PRD)
  4. "Is the battery wearing out?" (doc: PRD)
  5. "Keep recording, and don't make me think about it." (doc: F5)
- **Gives up when:** a number disagrees with Activity Monitor (doc: PRD); batlog itself drains the battery (doc: PRD);
  days of history are missing because recording had stopped and nothing said so (assumed).

## Rules that follow

1. An empty or failed answer says what to type next (job 5).
2. An estimate is marked as one, with `≈` or a note; what is unknown is not guessed (gives up when).
3. One number has one value in every command and view (gives up when).
4. What one command prints, the next accepts: a session ID goes straight into `top --session` (job 2).
5. Output fits 80 columns where it can, and reads the same without colour (device).

## Glossary

| Concept | Say | Don't say |
|---|---|---|
| Unplugged until plugged in | battery session | discharge cycle |
| Plugged in until unplugged | charge, charging session | AC session |
| What writes the history | recorder; `daemon` only as the command | agent, service |
| An app's part of the percent used | battery cost | energy impact |
| Time the Mac slept | asleep | gap |
| Time nothing was recorded | data gap | asleep |
