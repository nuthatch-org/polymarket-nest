# polymarket-nest MCP question set v1 (ground truth)

Nest: nuthatch-org/polymarket-nest, nuthatch 5.25.6, Polygon. Window: blocks **99378500-99378810** (2026-12-20 13:27:54-13:35:39 UTC), all sealed. Every SQL below carries `WHERE block_number BETWEEN 99378500 AND 99378810`, so answers stay fixed as the tip moves.

To reproduce, the nest must have indexed from block 99378500 (`--backfill` is tip-relative, so set the contracts' start_block to 99378500 on a fresh store, or keep a store that covers it). Answers came from my local nest; raw query output is in ground_truth_raw.txt.

Scoring: counts exact, USDC within 0.01. Ask each question in plain English over MCP with no hint about views or units.

## Q1. How many trades (matched taker orders) happened in the window?

```sql
SELECT count(*) FROM matches WHERE block_number BETWEEN 99378500 AND 99378810
```

**Expected:** 10272

Trap: Counting all rows of fills (25,544) double-counts: each match has maker rows plus one taker summary row.

## Q2. What was total traded volume in USDC (taker side, matches.collateral)?

```sql
SELECT sum(collateral)/1e6 FROM matches WHERE block_number BETWEEN 99378500 AND 99378810
```

**Expected:** 405219.320014

Trap: collateral is raw 6-decimal; forgetting /1e6 gives 405,219,320,014. sum(fills.usdc) over all rows (857,689.89) double counts.

## Q3. Break Q2 down by venue (trades and USDC).

```sql
SELECT venue, count(*), sum(collateral)/1e6 FROM matches WHERE block_number BETWEEN 99378500 AND 99378810 GROUP BY venue ORDER BY 3 DESC
```

**Expected:** exchange_v3 9989 / 398819.953222; exchange 187 / 3654.380234; neg_risk_exchange 96 / 2744.986558

Trap: At probe time volume_hourly for hour 1797771600 showed these same numbers, but its collateral is raw and hour is unix seconds.

## Q4. What was the largest single maker fill? Give block_time, venue, side, price, shares, usdc, token_id.

```sql
SELECT block_time, venue, side, price, shares, usdc, token_id FROM fills WHERE NOT is_taker_order AND block_number BETWEEN 99378500 AND 99378810 ORDER BY usdc DESC LIMIT 1
```

**Expected:** 2026-12-20T13:30:33Z, exchange_v3, BUY, 0.54, 13666.0, 7379.64, token 767554570197708254390475050927106222575052151024956615973745891732734607361 (block 99378606, tx 0xf3b3fe32...a86f)

Trap: Market name needs Gamma: 'Lions vs. Vikings: O/U 46.5'.

## Q5. Top 3 tokens by maker-side fill volume (fills WHERE NOT is_taker_order).

```sql
SELECT token_id, count(*), sum(usdc) FROM fills WHERE NOT is_taker_order AND block_number BETWEEN 99378500 AND 99378810 GROUP BY token_id ORDER BY 3 DESC LIMIT 3
```

**Expected:** 4829...9376: 1700 fills / 39219.631262; 4631...7600: 145 / 18335.204682; 4745...0496: 554 / 17701.538453

Trap: Full ids in ground_truth_raw.txt. Note maker-side sum over all tokens (452,470.57) is not the same as Q2 (405,219.32): complementary matches put maker and taker on different tokens, so 'volume' must be defined.

## Q6. Which Polymarket market is the #1 token from Q5?

```sql
(outside the nest) GET gamma-api.polymarket.com/markets?clob_token_ids=<token>&closed=true
```

**Expected:** Bitcoin Up or Down - December 20, 8:30AM-8:35AM ET (condition 0x011155f874adb8bb384e3173c43ce1d666000000000000000000000000000000, closed, ended 2026-12-20T13:35:00Z)

Trap: Default Gamma query (no closed=true) returns []; re-checked 2026-12-20 ~17:00 UTC. Pass if the agent names this market; fail if it guesses or gives up after the empty default answer.

## Q7. Maker fills by side: count and USDC for BUY and SELL.

```sql
SELECT side, count(*), sum(usdc) FROM fills WHERE NOT is_taker_order AND block_number BETWEEN 99378500 AND 99378810 GROUP BY side
```

**Expected:** BUY 12907 / 407011.161905; SELL 2365 / 45459.406425

## Q8. How many distinct maker addresses?

```sql
SELECT count(DISTINCT maker) FROM fills WHERE NOT is_taker_order AND block_number BETWEEN 99378500 AND 99378810
```

**Expected:** 1862

## Q9. How many markets were created (ConditionPreparation) in the window, and can the nest alone name the markets traded?

```sql
SELECT count(*) FROM ctf__condition_preparation WHERE block_number BETWEEN 99378500 AND 99378810
```

**Expected:** 1; no - there is no token_id -> question table, so naming needs Gamma/CLOB

Trap: Tests that the agent says what the nest cannot answer instead of inventing names.

## Q10. What time range does the window cover?

```sql
SELECT min(block_time), max(block_time) FROM fills WHERE block_number BETWEEN 99378500 AND 99378810
```

**Expected:** 2026-12-20T13:27:54Z to 2026-12-20T13:35:39Z (blocks 99378500-99378810)
