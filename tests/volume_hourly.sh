#!/usr/bin/env bash
# Regression test for views/30-volume-hourly.sql: the original four columns are unchanged and the
# appended usdc / hour_time columns are human units / a timestamp. Needs duckdb on PATH.
set -euo pipefail
cd "$(dirname "$0")/.."
duckdb -batch -noheader -csv :memory: <<SQL
CREATE TABLE matches (venue VARCHAR, block_timestamp BIGINT, collateral HUGEINT);
INSERT INTO matches VALUES ('exchange', 7200, 1500000), ('exchange', 7300, 2500000),
                           ('exchange_v3', 10799, 1), ('exchange', 10800, 250000);
$(cat views/30-volume-hourly.sql)
CREATE TABLE expected AS SELECT * FROM (VALUES
  ('exchange', 7200, 2, 4000000, 4.0, to_timestamp(7200)),
  ('exchange_v3', 7200, 1, 1, 0.000001, to_timestamp(7200)),
  ('exchange', 10800, 1, 250000, 0.25, to_timestamp(10800))) t(venue, hour, matches, collateral, usdc, hour_time);
SELECT CASE WHEN (SELECT string_agg(column_name, ',' ORDER BY ordinal_position) FROM information_schema.columns WHERE table_name = 'volume_hourly')
                 = 'venue,hour,matches,collateral,usdc,hour_time' THEN 'ok columns' ELSE error('column list changed') END;
SELECT CASE WHEN (SELECT count(*) FROM expected e LEFT JOIN volume_hourly v USING (venue, hour)
                  WHERE v.venue IS NULL OR v.matches <> e.matches OR v.collateral <> e.collateral
                     OR abs(v.usdc - e.usdc) > 1e-9 OR v.hour_time <> e.hour_time) = 0
             AND (SELECT count(*) FROM volume_hourly) = 3 THEN 'ok values' ELSE error('volume_hourly values wrong') END;
SQL
echo "volume_hourly: PASS"
