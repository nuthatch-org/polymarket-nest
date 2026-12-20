# Question set v1 (pinned regression suite)

Contributed by 孤星 (Lone Star), who wrote these ten questions and their SQL ground truth while
testing this nest over MCP on 2026-12-20 (nuthatch 5.25.6).

The window is fixed: Polygon blocks 99378500 to 99378810 (2026-12-20 13:27:54 to 13:35:39 UTC),
all sealed, so the answers do not move with the tip.

- `polymarket_nest_qset_v1.md` / `.json`: the questions, expected answers and the trap each one tests.
- `queries.sql`: the ground-truth SQL. `ground_truth_raw.txt`: its raw output.
- `gamma_lookup.txt`: the token_id to market lookups used for Q6.

## Running it

`--backfill` is relative to the tip, so on a fresh store set every contract's `start_block` in
`nuthatch.toml` to `99378500` (or use a store that already covers the window), sync past block
99378810 with your own RPC, then:

```sh
npx -y nuthatch-indexer sql --dir . "SELECT count(*) FROM matches WHERE block_number BETWEEN 99378500 AND 99378810"   # Q1; the rest are in queries.sql
```

Compare with `ground_truth_raw.txt`: counts exact, USDC within 0.01. To test an agent, ask each
question in plain English over MCP with no hint about views or units, and score against the
expected answers in `polymarket_nest_qset_v1.md`.
