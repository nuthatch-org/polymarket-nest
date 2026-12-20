# polymarket-nest

A [nuthatch](https://github.com/nuthatch-org/nuthatch) nest for **Polymarket on Polygon**. It tails
live `OrderFilled` events from the Polymarket exchanges into SQL on your own machine, from the
bundled public RPCs, with no API key, and exposes them as a `fills` view with `price` and a
`BUY`/`SELL` side.

## Two commands

```sh
npx -y nuthatch-indexer init --from https://github.com/nuthatch-org/polymarket-nest
npx -y nuthatch-indexer dev --dir polymarket-nest --detach --wait-rows --backfill 300
```

`init --from` clones the nest into `./polymarket-nest`. `dev --backfill 300` indexes the last 300
blocks, then follows the tip; `--wait-rows` returns once the first row is in. Then:

```sh
npx -y nuthatch-indexer sql --dir polymarket-nest "select * from fills limit 5"
npx -y nuthatch-indexer sql --dir polymarket-nest "select block_time, venue, side, price, shares, usdc from fills order by block_number desc limit 10"
npx -y nuthatch-indexer stop --dir polymarket-nest
```

From inside `polymarket-nest` the `--dir` flags can be dropped. Without `--backfill`, `dev`
starts from each contract's deployment block, which is a job for your own archive node
(`--rpc <url>`), not the public endpoints.

## What it indexes

**Chain:** `polygon`. **5 contracts**, **67 tables**. Addresses are from Polymarket's
[deployment page](https://docs.polymarket.com/developers/CTF/deployment-resources).

| alias | contract | version | address |
|---|---|---|---|
| `exchange` | CTF Exchange | v2 | `0xe111180000d2663c0091e4f400237545b87b996b` |
| `neg_risk_exchange` | NegRisk CTF Exchange | v2 | `0xe2222d279d744050d28e00520010520000310f59` |
| `exchange_v3` | Exchange V3 (proxy) | v3 | `0xe3333700ca9d93003f00f0f71f8515005f6c00aa` |
| `ctf` | Conditional Tokens | | `0x4d97dcd97ec945f40cf65f87097ace5ea0476045` |
| `neg_risk_adapter` | NegRisk Adapter | | `0xd91e80cf2e7be2e162c6513ced06f1dd0da35296` |

The three exchanges feed the views. `ctf` and `neg_risk_adapter` (splits, merges, redemptions,
transfers) are raw tables only; they do not slow the two commands above.

## Views

- `fills`: one row per `OrderFilled` across the three exchanges. Columns: `venue`, `exchange`
  (address), `version` (`v2`/`v3`), `block_number`, `block_timestamp` (unix seconds),
  `block_time` (UTC timestamp), `log_index`, `tx_hash`, `order_hash`, `maker`, `taker`, `side`
  (`BUY`/`SELL`), `token_id` (text), `price` (double, 0 to 1), `shares` and `usdc` (doubles, human
  units), `collateral` and `fee` (raw integers, 6 decimals), `is_taker_order`.
- `matches`: one row per `OrdersMatched`, a taker order and what it filled, with `side`
  `BUY`/`SELL` and raw `collateral` and `shares`. Count trades and volume here.
- `volume_hourly`: matched orders per venue and hour: `hour` (unix seconds), `matches`,
  `collateral` (raw, 6 decimals), plus `usdc` (human units, as in `fills`) and `hour_time` (UTC
  timestamp). To map a `token_id` to its market question, see `AGENTS.md`.

### How price and side are derived

`side` is the filled order's `uint8` side: 0 is `BUY` (the maker pays pUSD, `makerAmountFilled`,
for outcome tokens, `takerAmountFilled`), 1 is `SELL` (the reverse). Both legs have 6 decimals,
so `price` is pUSD divided by outcome tokens, between 0 and 1; `shares` is the outcome-token leg
and `usdc` the pUSD leg, each divided by 1e6. `price` is NULL if no shares moved. As in the
[sample Parquet files](https://subgraphs.nuthatch-indexer.com/pm/), a match yields one row per
maker order plus one taker summary row whose `taker` is the exchange itself (`is_taker_order`
here, `is_taker_summary` in the Parquet); filter `NOT is_taker_order` to count each share once.

```sql
-- the ten makers with the most pUSD filled
SELECT maker, count(*) AS fills, sum(usdc) AS usdc
FROM fills WHERE NOT is_taker_order
GROUP BY maker ORDER BY usdc DESC LIMIT 10;
```

Note: `shares` in `fills` used to be raw units; it is now human units. The raw pUSD amount is
still `collateral`.

## Verified

Measured on 2026-12-13 with nuthatch 5.25.5 on Linux, against the two public endpoints in
`nuthatch.toml`. One run each, not a benchmark.

- `init --from` a local copy of this repo, then `dev --detach --wait-rows --backfill 300`,
  returned with rows in 2.7 s in total, and `select * from fills limit 5` showed `BUY`/`SELL`
  sides and prices between 0 and 1.
- Cross-checked against `btc-updown-5m-1797158100.parquet` (3,115 V3 fills, blocks 98,967,385 to
  98,968,605): joined on `tx_hash` and `log_index`, all 3,115 rows matched on side, shares,
  token id, order hash, maker, taker, fee and the taker-summary flag, and price agreed to within
  5e-7 (the Parquet rounds price to 6 decimals; this view does not round).

## What it does not do

- **No market names.** `token_id` and `conditionId` are onchain ids; question text and outcome
  labels live in Polymarket's API.
- **`exchange_v3` is a proxy.** Events from before its current implementation may use an earlier
  ABI and are not decoded by this nest.
- **Raw table amounts.** In the `*__order_filled` tables amounts are raw units (6 decimals).
  `tokenId` is a full-width uint256, so use the text column: `tokenId_dec` is NULL.
- The free drpc endpoint refuses JSON-RPC batches over 10, so `dev` narrows its timestamp batches
  and says so in the log.
