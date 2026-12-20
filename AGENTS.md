# AGENTS.md: polymarket-nest

Notes for an agent querying this nest (CLI `nuthatch-indexer sql` or MCP).

## Views and units

- `fills`: one row per `OrderFilled` on the V2, V2 NegRisk and V3 exchanges. `price` is 0 to 1.
  `shares` and `usdc` are human units. `collateral` and `fee` are raw integers with 6 decimals.
  Use `WHERE NOT is_taker_order` to count each matched share once.
- `matches`: one row per `OrdersMatched` (a taker order). `collateral` and `shares` are raw
  6-decimal integers. Count trades and volume here.
- `volume_hourly`: per `venue` and hour. `hour` is unix seconds (UTC, start of the hour),
  `hour_time` the same as a timestamp, `matches` a count, `collateral` raw pUSD (6 decimals),
  `usdc` = `collateral / 1e6` in human units, the same unit as `fills.usdc`.
- `block_timestamp` is unix seconds; `block_time` is a UTC timestamp.

## token_id -> market question

There is no token registry table in this nest. The indexed exchanges (V2 `0xe1111800...`, V2
NegRisk `0xe2222d27...`, V3 `0xe3333700...`) emit no `TokenRegistered`-style event; only the
legacy V1 exchanges did, and they are not indexed. Question text is off-chain. `token_id` in
`fills`/`matches` is the full uint256 as text, the same string the APIs take.

1. `GET https://clob.polymarket.com/markets-by-token/<token_id>` returns `condition_id`,
   `primary_token_id` and `secondary_token_id`, for open and closed markets.
2. `GET https://clob.polymarket.com/markets/<condition_id>` returns the market, including the
   question, open or closed.
3. Gamma `GET https://gamma-api.polymarket.com/markets?clob_token_ids=<token_id>` returns only
   open markets. Add `&closed=true` for resolved ones (that returns only closed markets), so ask
   both ways. Gamma `condition_ids=` behaves the same.

`condition_id` joins to `ctf__condition_preparation` and `ctf__condition_resolution`, but those
tables only hold events inside your indexed window, so a short `--backfill` usually has none.

## Traded volume

For traded volume use `matches` or `volume_hourly` (taker side). Summing maker-side `fills` gives a higher number (452,470.57 vs 405,219.32 USDC in blocks 99378500-99378810) because complementary matches put the maker and taker on different tokens.
