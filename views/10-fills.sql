-- One row per OrderFilled across the three exchanges (V2 CTF, V2 NegRisk, V3).
-- A match emits one row per maker order plus one summary row for the taker order, whose taker is
-- the exchange contract itself (is_taker_order). Every row is kept; drop is_taker_order rows to
-- count each matched share once from the makers' side.
--
-- side is the order's side: 0 = BUY (the maker pays pUSD, makerAmountFilled, for outcome
-- tokens, takerAmountFilled), 1 = SELL (the reverse). price = pUSD / outcome tokens, both with
-- 6 decimals, so it is unitless and between 0 and 1. shares and usdc are human units (/ 1e6);
-- collateral and fee stay raw integers so that sum(collateral) is exact.
--
-- Footguns: price, shares and usdc cast the raw text amounts to DOUBLE (exact below 2^53 raw
-- units); casting the *_dec columns instead makes the engine refuse min/max/sum over them, since a
-- *_dec value is NULL on overflow. collateral and fee are the *_dec columns, which sum exactly.
-- tokenId is a full-width uint256, so token_id is the text column (tokenId_dec is NULL).
-- One branch per side, no CASE over the amounts.
CREATE VIEW fills AS
  SELECT 'exchange' AS venue, address AS exchange, 'v2' AS version,
         block_number, block_timestamp, to_timestamp(block_timestamp) AS block_time, log_index, tx_hash,
         "orderHash" AS order_hash, maker, taker, 'BUY' AS side, "tokenId" AS token_id,
         CAST("makerAmountFilled" AS DOUBLE) / NULLIF(CAST("takerAmountFilled" AS DOUBLE), 0) AS price,
         CAST("takerAmountFilled" AS DOUBLE) / 1e6 AS shares,
         CAST("makerAmountFilled" AS DOUBLE) / 1e6 AS usdc,
         "makerAmountFilled_dec" AS collateral, "fee_dec" AS fee, taker = address AS is_taker_order
  FROM "exchange__order_filled" WHERE side = '0'
  UNION ALL
  SELECT 'exchange' AS venue, address AS exchange, 'v2' AS version,
         block_number, block_timestamp, to_timestamp(block_timestamp) AS block_time, log_index, tx_hash,
         "orderHash" AS order_hash, maker, taker, 'SELL' AS side, "tokenId" AS token_id,
         CAST("takerAmountFilled" AS DOUBLE) / NULLIF(CAST("makerAmountFilled" AS DOUBLE), 0) AS price,
         CAST("makerAmountFilled" AS DOUBLE) / 1e6 AS shares,
         CAST("takerAmountFilled" AS DOUBLE) / 1e6 AS usdc,
         "takerAmountFilled_dec" AS collateral, "fee_dec" AS fee, taker = address AS is_taker_order
  FROM "exchange__order_filled" WHERE side = '1'
  UNION ALL
  SELECT 'neg_risk_exchange' AS venue, address AS exchange, 'v2' AS version,
         block_number, block_timestamp, to_timestamp(block_timestamp) AS block_time, log_index, tx_hash,
         "orderHash" AS order_hash, maker, taker, 'BUY' AS side, "tokenId" AS token_id,
         CAST("makerAmountFilled" AS DOUBLE) / NULLIF(CAST("takerAmountFilled" AS DOUBLE), 0) AS price,
         CAST("takerAmountFilled" AS DOUBLE) / 1e6 AS shares,
         CAST("makerAmountFilled" AS DOUBLE) / 1e6 AS usdc,
         "makerAmountFilled_dec" AS collateral, "fee_dec" AS fee, taker = address AS is_taker_order
  FROM "neg_risk_exchange__order_filled" WHERE side = '0'
  UNION ALL
  SELECT 'neg_risk_exchange' AS venue, address AS exchange, 'v2' AS version,
         block_number, block_timestamp, to_timestamp(block_timestamp) AS block_time, log_index, tx_hash,
         "orderHash" AS order_hash, maker, taker, 'SELL' AS side, "tokenId" AS token_id,
         CAST("takerAmountFilled" AS DOUBLE) / NULLIF(CAST("makerAmountFilled" AS DOUBLE), 0) AS price,
         CAST("makerAmountFilled" AS DOUBLE) / 1e6 AS shares,
         CAST("takerAmountFilled" AS DOUBLE) / 1e6 AS usdc,
         "takerAmountFilled_dec" AS collateral, "fee_dec" AS fee, taker = address AS is_taker_order
  FROM "neg_risk_exchange__order_filled" WHERE side = '1'
  UNION ALL
  SELECT 'exchange_v3' AS venue, address AS exchange, 'v3' AS version,
         block_number, block_timestamp, to_timestamp(block_timestamp) AS block_time, log_index, tx_hash,
         "orderHash" AS order_hash, maker, taker, 'BUY' AS side, "tokenId" AS token_id,
         CAST("makerAmountFilled" AS DOUBLE) / NULLIF(CAST("takerAmountFilled" AS DOUBLE), 0) AS price,
         CAST("takerAmountFilled" AS DOUBLE) / 1e6 AS shares,
         CAST("makerAmountFilled" AS DOUBLE) / 1e6 AS usdc,
         "makerAmountFilled_dec" AS collateral, "fee_dec" AS fee, taker = address AS is_taker_order
  FROM "exchange_v3__order_filled" WHERE side = '0'
  UNION ALL
  SELECT 'exchange_v3' AS venue, address AS exchange, 'v3' AS version,
         block_number, block_timestamp, to_timestamp(block_timestamp) AS block_time, log_index, tx_hash,
         "orderHash" AS order_hash, maker, taker, 'SELL' AS side, "tokenId" AS token_id,
         CAST("takerAmountFilled" AS DOUBLE) / NULLIF(CAST("makerAmountFilled" AS DOUBLE), 0) AS price,
         CAST("makerAmountFilled" AS DOUBLE) / 1e6 AS shares,
         CAST("takerAmountFilled" AS DOUBLE) / 1e6 AS usdc,
         "takerAmountFilled_dec" AS collateral, "fee_dec" AS fee, taker = address AS is_taker_order
  FROM "exchange_v3__order_filled" WHERE side = '1'
;
