package cmd

import (
	"context"
	"regexp"
	"strings"
	"testing"
	"time"

	"github.com/jufianto/batlog/internal/battery"
	"github.com/jufianto/batlog/internal/energy"
	"github.com/jufianto/batlog/internal/pmset"
)

// morning is one Mac's battery and apps, a reading a minute from 09:00 to
// 11:05: on the charger, unplugged 09:15 → 10:15 with Docker busy, charging,
// then unplugged 10:30 → 11:00 with Xcode busy.
type morning struct {
	min  int               // minutes since midnight
	used map[string]uint64 // joules per app since the Mac started
}

func (m *morning) battery() battery.Snapshot {
	s := battery.Snapshot{HasWatts: true, Watts: 10}
	switch {
	case m.min < 555: // until 09:15
		s.Percent, s.OnAC = 100, true
	case m.min < 615: // until 10:15: 20 % in an hour, harder in the second half
		s.Percent = 100 - (m.min-555)/3
		if m.min >= 585 {
			s.Watts = 20
		}
	case m.min < 630: // until 10:30
		s.Percent, s.OnAC, s.Charging = 80+(m.min-615), true, true
	case m.min < 660: // until 11:00: 15 % in half an hour
		s.Percent = 95 - (m.min-630)/2
	default:
		s.Percent, s.OnAC, s.Charging = 80+(m.min-660), true, true
	}
	return s
}

// work adds the minute's energy to each app's counters.
func (m *morning) work() {
	if m.min >= 555 && m.min < 615 {
		m.used["docker"] += 30
		m.used["chrome"] += 15
		m.used["windowserver"] += 5
		return
	}
	m.used["xcode"] += 100
}

// readings are cumulative counters, as the kernel keeps them, with members
// only for coalitions the recorder has not named yet.
func (m *morning) readings(named func(uint64) bool) []energy.Reading {
	var rs []energy.Reading
	for i, a := range []struct{ key, path string }{
		{"docker", "/Applications/Docker.app/Contents/MacOS/com.docker.backend"},
		{"chrome", "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"},
		{"windowserver", "/System/Library/PrivateFrameworks/SkyLight.framework/Resources/WindowServer"},
		{"xcode", "/Applications/Xcode.app/Contents/MacOS/Xcode"},
	} {
		// 5000 J from before recording began: never anyone's battery cost.
		r := energy.Reading{Coalition: uint64(i + 1), CPU: (5000 + m.used[a.key]) * 1e9}
		if !named(r.Coalition) {
			r.Members = []energy.Member{{PID: 100 + i, Path: a.path}}
		}
		rs = append(rs, r)
	}
	return rs
}

// TestRecordThenAsk is DRAIN-01 (docs/qa/scenarios.md) from the recorder's
// first tick to the answer: what `daemon run` writes is what `history` and
// `top --session` read. Only the battery, the counters and the clock are fake.
func TestRecordThenAsk(t *testing.T) {
	stubDaemon(t)
	oldPmset, oldTick := readPmset, tickEvery
	t.Cleanup(func() { readPmset, tickEvery = oldPmset, oldTick })
	readPmset = func(context.Context) ([]pmset.Reading, error) { return nil, nil }
	tickEvery = time.Millisecond

	// Reading the battery moves the clock a minute, so the loop's speed does
	// not matter. After 11:05 the recorder is stopped, as by launchd.
	ctx, stop := context.WithTimeout(context.Background(), 30*time.Second)
	defer stop()
	const start, end = 540, 665
	m := &morning{min: start - 1, used: map[string]uint64{}}
	now = func() time.Time { return time.Unix(histAt(max(m.min, start)), 0) }
	readBattery = func(ctx context.Context) (battery.Snapshot, error) {
		if m.min == end {
			stop()
			return battery.Snapshot{}, context.Canceled
		}
		m.min++
		m.work()
		return m.battery(), nil
	}
	readEnergy = func(named func(uint64) bool) ([]energy.Reading, error) { return m.readings(named), nil }

	log, err := runCtx(t, ctx, "daemon", "run")
	if err != nil || m.min != end {
		t.Fatalf("recorder stopped at minute %d, want %d: %v\n%s", m.min, end, err, log)
	}
	for _, bad := range []string{"skipped", "failed", "warning"} {
		if strings.Contains(log, bad) {
			t.Fatalf("recorder log has %q:\n%s", bad, log)
		}
	}

	hist, err := run(t, "history")
	if err != nil {
		t.Fatal(err)
	}
	want := "battery sessions\n" +
		"  0926-0915   09:15 → 10:15   1h 00m awake   100% → 80%   20.0 %/hr\n" +
		"  0926-1030   10:30 → 11:00   30m awake      95% → 80%    30.0 %/hr\n"
	if !strings.Contains(hist, want) {
		t.Fatalf("DRAIN-01 history:\n%s\nwant it to contain:\n%s", hist, want)
	}

	// The ID is copied from what history printed, as a person does.
	row := regexp.MustCompile(`(?m)^  (\S+) +09:15 → 10:15`).FindStringSubmatch(hist)
	if row == nil {
		t.Fatalf("no ID for the 09:15 session in:\n%s", hist)
	}
	got, err := run(t, "top", "--session", row[1])
	if err != nil {
		t.Fatal(err)
	}
	// 30, 15 and 5 J a minute of 50, over the 20 % used. Xcode ran only
	// outside this session, so it is not listed.
	want = "⚡ session 0926-0915 · 09:15 → 10:15 · 1h 00m awake · 100% → 80% (20.0 %/hr)\n" +
		" #   APP              SHARE   BATTERY COST\n" +
		" 1   Docker           60%     ≈ 12% of battery\n" +
		" 2   Google Chrome    30%     ≈ 6%\n" +
		" 3   WindowServer ⚙   10%     ≈ 2%\n" +
		topFootnote + "\n" +
		"heaviest 30 min: 09:45 → 10:15 · 20.0 W average\n"
	if got != want {
		t.Errorf("DRAIN-01 top:\n%s\nwant:\n%s", got, want)
	}
}
