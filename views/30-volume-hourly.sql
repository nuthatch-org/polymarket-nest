-- Matched taker orders and collateral per venue and hour.
-- hour is unix seconds (UTC) at the start of the hour; hour_time is the same instant as a timestamp.
-- collateral is raw pUSD units (6 decimals, exact integer sum); usdc is the same amount in human
-- units (collateral / 1e6, DOUBLE), matching fills.usdc. hour_time and usdc were appended after the
-- original four columns, which are unchanged.
CREATE VIEW volume_hourly AS
  SELECT venue,
         block_timestamp - (block_timestamp % 3600) AS hour,
         count(*) AS matches,
         sum(collateral) AS collateral,
         sum(CAST(collateral AS DOUBLE)) / 1e6 AS usdc,
         to_timestamp(block_timestamp - (block_timestamp % 3600)) AS hour_time
  FROM matches
  GROUP BY venue, block_timestamp - (block_timestamp % 3600);
