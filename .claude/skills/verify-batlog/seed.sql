-- Verification data, relative to today's local date. Only ever run on a scratch database (instance.sh start).
-- Nine ordinary days, then yesterday: unplugged 09:00 at 100%, plugged in 12:00 at 10% (30 %/hr), full 13:30.
-- Ordinary day: unplugged 09:00 at 100%, plugged in 13:00 at 40% (15 %/hr), full 14:00.
-- Every day awake 08:00-23:00 and asleep between; today on AC at 100% since 08:00.
BEGIN;
DELETE FROM samples; DELETE FROM app_energy; DELETE FROM apps; DELETE FROM health; DELETE FROM runs; DELETE FROM daily_rollup;
DELETE FROM meta WHERE key <> 'schema_version';

INSERT INTO samples(ts, pct, on_ac, charging, watts, raw_cur_mah, raw_max_mah)
WITH RECURSIVE day(ago) AS (SELECT 10 UNION ALL SELECT ago - 1 FROM day WHERE ago > 0),
minute(m) AS (SELECT 480 UNION ALL SELECT m + 1 FROM minute WHERE m < 1379),
-- off/plug/full: minutes of the day it was unplugged, plugged in and full; low: percent at the plug-in
shape AS (SELECT ago, 540 AS off,
  CASE ago WHEN 1 THEN 720 ELSE 780 END AS plug, CASE ago WHEN 1 THEN 810 ELSE 840 END AS full,
  CASE ago WHEN 1 THEN 10 ELSE 40 END AS low FROM day),
tick AS (SELECT CAST(strftime('%s', 'now', 'localtime', 'start of day', '-' || ago || ' days', '+' || m || ' minutes', 'utc') AS INTEGER) AS ts,
  CASE WHEN ago = 0 OR m < off OR m >= full THEN 100.0
       WHEN m < plug THEN 100.0 - (100.0 - low) * (m - off) / (plug - off)
       ELSE low + (100.0 - low) * (m - plug) / (full - plug) END AS pct,
  (ago = 0 OR m < off OR m >= plug) AS on_ac, (ago > 0 AND m >= plug AND m < full) AS charging, ago
  FROM shape, minute)
SELECT ts, CAST(round(pct) AS INTEGER), on_ac, charging, CASE WHEN on_ac THEN 0 WHEN ago = 1 THEN 21.0 ELSE 10.5 END,
  CAST(round(pct * 54) AS INTEGER), 5400
FROM tick WHERE ts <= CAST(strftime('%s', 'now') AS INTEGER);

INSERT INTO apps(id, name, is_system) VALUES (1, 'Docker Desktop', 0), (2, 'Google Chrome', 0), (3, 'WindowServer', 1);
-- Joules per 15-minute bucket. Yesterday Docker 50%, Chrome 30%, WindowServer 20%; other days 10%, 60%, 30%.
INSERT INTO app_energy(ts, app_id, cpu_nj)
SELECT b.ts, a.id, 1000000000 * CASE
  WHEN b.ts >= CAST(strftime('%s', 'now', 'localtime', 'start of day', '-1 day', 'utc') AS INTEGER)
   AND b.ts < CAST(strftime('%s', 'now', 'localtime', 'start of day', 'utc') AS INTEGER)
  THEN CASE a.id WHEN 1 THEN 5000 WHEN 2 THEN 3000 ELSE 2000 END
  ELSE CASE a.id WHEN 1 THEN 500 WHEN 2 THEN 3000 ELSE 1500 END END
FROM (SELECT DISTINCT ts - ts % 900 AS ts FROM samples) b, apps a;

-- A hundred days of health, 92.0% falling to 90.0% of a 6000 mAh design.
INSERT INTO health(day, cycles, raw_max_mah, nominal_mah, design_mah, temp_c, condition)
WITH RECURSIVE day(ago) AS (SELECT 100 UNION ALL SELECT ago - 1 FROM day WHERE ago > 0)
SELECT date('now', 'localtime', '-' || ago || ' days'), 300 - ago, CAST(round(5400 + 1.2 * ago) AS INTEGER), 5700, 6000, 30.5, 'Normal' FROM day;

INSERT INTO runs(started) SELECT MIN(ts) FROM samples;
INSERT INTO meta(key, value) SELECT 'last_tick', MAX(ts) FROM samples;
COMMIT;
