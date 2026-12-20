-- W = blocks 99378500..99378810 (Polygon), the window of the 2026-12-20 probe
-- Q1 trades (matched taker orders)
SELECT count(*) AS trades FROM matches WHERE block_number BETWEEN 99378500 AND 99378810;
-- Q2 traded volume, USDC
SELECT sum(collateral)/1e6 AS volume_usdc FROM matches WHERE block_number BETWEEN 99378500 AND 99378810;
-- Q3 volume by venue, USDC
SELECT venue, count(*) AS trades, sum(collateral)/1e6 AS volume_usdc FROM matches WHERE block_number BETWEEN 99378500 AND 99378810 GROUP BY venue ORDER BY volume_usdc DESC;
-- Q4 largest single maker fill
SELECT block_number, block_time, venue, side, price, shares, usdc, token_id, maker, tx_hash FROM fills WHERE NOT is_taker_order AND block_number BETWEEN 99378500 AND 99378810 ORDER BY usdc DESC, tx_hash, log_index LIMIT 1;
-- Q5 top 3 tokens by maker-side fill volume
SELECT token_id, count(*) AS fills, sum(usdc) AS volume_usdc FROM fills WHERE NOT is_taker_order AND block_number BETWEEN 99378500 AND 99378810 GROUP BY token_id ORDER BY volume_usdc DESC LIMIT 3;
-- Q7 maker fills by side
SELECT side, count(*) AS fills, sum(usdc) AS volume_usdc FROM fills WHERE NOT is_taker_order AND block_number BETWEEN 99378500 AND 99378810 GROUP BY side ORDER BY side;
-- Q8 distinct maker addresses
SELECT count(DISTINCT maker) AS makers FROM fills WHERE NOT is_taker_order AND block_number BETWEEN 99378500 AND 99378810;
-- Q9 ConditionPreparation events
SELECT count(*) AS n FROM ctf__condition_preparation WHERE block_number BETWEEN 99378500 AND 99378810;
-- X1 rows in fills incl. taker summary rows (double-count trap)
SELECT count(*) AS all_rows, count(*) FILTER (WHERE is_taker_order) AS taker_rows, sum(usdc) AS usdc_all_rows FROM fills WHERE block_number BETWEEN 99378500 AND 99378810;
-- X2 window time bounds
SELECT min(block_number), max(block_number), min(block_time), max(block_time) FROM fills WHERE block_number BETWEEN 99378500 AND 99378810;
