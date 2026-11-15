# Wallet voucher-path memory fix (node 0.3.4)

Unofficial fix from the yayguru Windows builds. It is a clean patch series on
top of the upstream `0.3.4` tag and does not depend on any Windows change:
`build/patches/memfix-0.3.4/0001..0004` (`git am` applies them to `0.3.4`).

## Symptom

A mining node's resident memory kept growing while it followed the chain.
On the Windows test laptop the old builds reached about 5 GB after roughly
8 hours (about 600 MB/h). This "before" figure is an observation from those
runs, not a controlled measurement; the controlled numbers are in the
benchmark below.

## Root cause

The wallet keeps one state per block. `apply_voucher` cloned every tracked
voucher's Merkle path (`VoucherPaths`) into each new per-block state, so the
memory used by paths grew with blocks x tracked vouchers, even when the set of
tracked vouchers no longer changed.

## Fix

| Patch | Change |
|---|---|
| 0001 wallet: share voucher paths between per-block states | per-block states share the path data instead of cloning it; a path is copied only when it really changes |
| 0002 mmr: push lazy paths through a map | the MMR updates paths through a lazy map and shares peak folding with `frontier_root` |
| 0003 mmr: shorten doc | doc only |
| 0004 test(wallet) | regression test `voucher_path_memory_stays_flat_after_tracked_set_is_stable`: 32 tracked vouchers, then 3000 more blocks; asserts that anonymous RSS stays flat and prints a `MEMTEST` line |

## Benchmark (controlled, before/after)

Box run 2026-11-15, rustc/cargo 1.99.0, `--release`, one test thread,
same machine and the same test on both sides:

- before: `0.3.4` + test only (patch 0004)
- after: `0.3.4` + patches 0001-0004

| | baseline anon RSS | after 3000 blocks | growth | test |
|---|---|---|---|---|
| before | 1032 kB | 115564 kB | **+114532 kB** | FAILED (assert) |
| after | 540 kB | 1816 kB | **+1276 kB** | ok |

About 90x less growth for the same workload. With the fix, the whole
`logos-blockchain-wallet` and `logos-blockchain-mmr` test suites pass
(23 passed + 1 ignored, and 20 passed).

Reproduce:

```sh
git checkout 0.3.4 && git am build/patches/memfix-0.3.4/*.patch
cargo test --release -p logos-blockchain-wallet voucher_path_memory_stays_flat -- --nocapture --test-threads 1
```

## Field data (Windows laptop, fixed builds)

`memwatch` sampled the node process (`logos_host`, private bytes) every
5 minutes while mining in Basecamp, 2026-11-14/15 (times CET). Only the
Following phase is used for the trend; bootstrap and reconnect spikes are
excluded.

| Process | Following window | Private MB | Trend |
|---|---|---|---|
| 16884 | 16:26-16:46, 0.3 h | 883 -> 879 | -12 MB/h (short window) |
| 16300 | 17:02-19:52, 2.8 h | 872 -> 1333 | +163 MB/h, but a transient spike: back to 897 MB at 20:50 |
| 11128 | 21:08-23:33, 2.4 h | 881 -> 913 | +13 MB/h |
| 15728 | 23:41-02:31, 2.8 h | 876 -> 944 | +24 MB/h |
| 15728 | same process at 10:41, 11 h after start | 971 | about +3 MB/h over the last 8 h |

So the node stays near 0.9-1.0 GB for 11 hours with the fix, against
roughly 5 GB after 8 hours with the old builds.

## Status

Shipped in the yayguru Windows module since `v0.3.4-windows.2` (also
`build/patches/node-0.3.4-v12-memfix.patch`). Not sent upstream from here.
