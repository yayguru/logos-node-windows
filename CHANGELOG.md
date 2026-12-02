# Changelog

Unofficial Windows build of the Logos blockchain node. Build numbers are this project's own; the node version is upstream's.
Builds 1 to 7 were released before this repository was public (build 6 was the first signed-update release).
Times are approximate. Builds 1 to 7 bundle node 0.3.2.

## Build 16 (2026-12-02), node 0.4.0 with a second chain sync fix
Build 15 still let a node sit behind the network for up to ~16 minutes: the node downloads missing blocks one request at a
time, and that request asked many peers at once and waited until every one of them had answered or failed, with no time
limit. One peer that never answered held the download for minutes, while each newly reported tip was refused as
"already in the queue". Build 16 changes only `services/chain/chain-network` again (`build/patches/node-0.4.0-v16.patch` =
the build 15 patch plus this fix; the same change runs on the maintainer's Linux nodes since 2 Dec 2026):
- **Time limits:** 12 s per peer, 30 s per download request, and an open block stream that stops sending for 45 s is
  released, so one silent peer can no longer hold the block download.
- **Retries with other peers:** a failed download is queued again (after a short back-off) and peers that just failed are
  skipped for a while; peers that just reported a tip are asked first. After 3 failed attempts the block is dropped until
  a peer reports it again.
- **Re-reported blocks:** a block that is already queued and is reported again is moved to the front instead of refused.
- More `sync-fix:` lines in the node log (`re-queued for another peer`, `block stream stalled`, `refreshed queued peer tip`).
- Panel: build number 16. lxpost and the DLLs are the same as build 13. The update replaces the node exe, so the node
  restarts once and replays its database (a few minutes) before it answers again; mining comes back by itself.

## Build 15 (2026-12-01), node 0.4.0 with a chain sync fix
A node could stop following the tip for 9 to 29 minutes (sometimes longer) after a stall, a pause of the machine or a
burst of out-of-order blocks: the orphan queue filled up and then ignored new blocks, proposals that could not be rebuilt
were dropped, and the tip poll kept asking the same few peers. Build 15 changes only `services/chain/chain-network`
(`build/patches/node-0.4.0-v15.patch` = the build 13 patch plus this fix; the same change has run on the maintainer's
Linux nodes since 1 Dec 2026):
- **Orphan queue:** when full, the oldest queued orphan is evicted instead of ignoring the new block; the newest orphans
  are fetched first.
- **Proposals that cannot be rebuilt** from the local mempool are queued for a full block download instead of dropped.
- **Tip poll:** tops up and widens its peer sample (with backoff) when the sampled peers do not move the tip.
- New `sync-fix:` warning lines in the node log show when one of these paths runs.
- Panel: build number 15. lxpost and the DLLs are the same as build 13. The update replaces the node exe, so the node
  restarts once and replays its database (a few minutes) before it answers again; mining comes back by itself.

## Build 14 (2026-12-01), panel only: no false rollback while node 0.4.0 replays its chain
Node 0.4.0 replays its stored blocks before its API answers (`found N stored blocks to replay during chain recovery`).
On a large database that takes minutes, so an update could time out after 6 minutes and roll back a healthy node.
- **Updater:** if the new node is alive and replaying, wait up to 60 more minutes for its API instead of rolling back.
- **Start:** while the node replays, the panel no longer reports a start failure; it starts the mining helper and returns.
- **`Update-LogosNode.bat`** (release asset, replaces `Update-LogosNode-v13.bat`): put it into the node folder of any build
  (6 or later) and double-click it. It runs that folder's own signed updater against the manifest of the newest GitHub
  release, then puts the settings file back unchanged and opens the new panel.
- Node, lxpost and DLLs are the same as build 13 (an update from 13 downloads only `panel.ps1`, `README.txt`, `version.txt`).

## Build 13 (2026-12-01), node 0.4.0 for testnet v0.4.0
Logos testnet v0.4.0 is a hard fork at **7 Dec 2026, 16:10 CET** (epoch 17, slot 5,100,000). Nodes older than 0.4.0 stop
following the chain then, so every install must be on build 13 before that time.
- **Node:** upstream tag `0.4.0` (commit `445493b`) with `build/patches/node-0.4.0-v13.patch`:
  - the build 11 Blend fix (a waiting own block proposal no longer holds the PoW claims queued behind it; stale proposals
    and dead claims are dropped) and the PoW re-claim of unsettled claims, ported to the 0.4.0 era schedule;
  - no `.latest` log symlink on Windows; the channel/SDP C API used by the Basecamp module.
  - The 0.3.4 memory fix (build 12) and the leadership/epoch changes are upstream in 0.4.0, so those patches are dropped.
- **Data:** keys, wallet and `user_config.yaml` carry over unchanged (checked with `--check-config`). The node writes a
  new database next to the old one, so the first start re-syncs (about 20 minutes) and then bootstraps (about 1 hour)
  before the helper switches mining on.
- **lxpost:** rebuilt against the 0.4.0 crates (0.4.0 gas profile for the fee preview).
- **Panel:** build number 13; banner says node 0.4.0. New desktop shortcut **Update Logos Node** (created once; delete it
  and it is not recreated): one click checks the signed manifest and installs a newer build with the same verification,
  backup and automatic rollback as menu U, then opens the new panel. Command line: `LogosNode.bat --update-button`.
- **Update sources:** the panel now checks the signed manifest on the newest GitHub release *and* logos.ulti.mom, and
  takes the higher valid build (same release key for both). An `update_url` in the .ini still overrides both.
- **Builds 6 to 12:** update with menu U when logos.ulti.mom carries the new build, or use the bridge batch file (see build 14).
- No restart watchdog.

## Panel update for Basecamp API (2026-11-14), no new node binary
The control panel now treats the node as usable for **balance and inscriptions** when
`http://127.0.0.1:<http port>` answers, even if the process is Basecamp's `logos_host`
rather than this folder's `logos-blockchain-node.exe`.
- `Start-Node` does not start a second node, and does not attach mining control, if a
  foreign API is already up on the configured port.
- `Stop-Node` never sends `/pow/mining/stop` and never kills a foreign process.
- `Get-WalletKey` prefers `/pow/status` of the API in use, so the key matches the node
  you are actually talking to.
- The build number stays **11**, so the signed update channel (`logos.ulti.mom`) is
  unchanged. This is a GitHub prerelease of `panel.ps1` only. Do not install it onto
  a live Basecamp node as part of this drop (installing the module itself needs a
  restart, coordinated separately).

## Build 12 / module v0.3.4-windows.2 (2026-11-14), node 0.3.4 + build 11 + voucher path sharing
Fixes the memory leak where the node's RSS grew by hundreds of MB to several GB over a few hours (same
behaviour on Linux and Windows). The wallet kept one `WalletState` per applied block and, on every new
block, rebuilt a unique map of tracked voucher Merkle paths (cloning every path). Until LIB prune (and
during IBD) those copies accumulated.
- **Fix.** `wallet` / `mmr`: share unchanged voucher paths between per-block states (`push_with_lazy_paths`).
  A path is updated only when the new voucher settles it. This is the mem/0.3.4-instrumentation work applied
  on top of build 11, plus a regression test.
- **Evidence (debug unit test, 32 tracked vouchers, 3000 extra blocks, 3033 states kept).**
  Build 11 / current: anonymous RSS +114532 kB. After the fix: +1276 kB (~90× less, nearly flat).
  `cargo test -p logos-blockchain-wallet -p logos-blockchain-mmr`: 20 + 23 passed.
- Source: `build/patches/node-0.3.4-v12-memfix.patch`, applied after the v11 patch. Shipped as the node
  library inside yayguru/logos-blockchain-module prerelease v0.3.4-windows.2. No standalone Windows zip
  in this repository.

## Build 11 (2026-11-12), node 0.3.4 + fixes
Fixes PoW claims that stop settling after this node proposes its own block ("claims stop after my block"). The node had to
be restarted to recover; it no longer does.
- **Cause.** Blend sends this node's locally made messages from two queues, block proposals and transactions (PoW claims are
  the only transactions it carries). The head proposal was always served first (`services/blend/src/pending.rs`,
  `next_local_message`), and encapsulating it awaits a leadership proof (`edge/current_epoch.rs` and `core/mod.rs`,
  `encapsulate_next_local_message`). That proof comes from the PoL scan for winning slots; when it is late the await never
  ends, and when it is not available (`ProofNotAvailable`, mapped to `Retry`) the send branch is disabled. Either way no claim
  behind the proposal was ever sent; they piled up (Blend pending over 1,000) and expired after 100 slots. The proposal queue
  only cleared at the next epoch or a restart.
- **Fix in Blend.** A proposal keeps priority for 2 s after it is queued; after that it is still tried first on every turn,
  but only with proofs that are already there, and the next claim goes meanwhile. The budget is counted from queue time,
  so other events that wake the loop (new claims, status requests) cannot keep resetting it. A proposal older than 60 s and
  a transaction older than 90 s (its claim window has closed) are dropped instead of blocking the queue.
- **Fix in PoW.** A claim that is still unsettled 45 slots after it was first seen pending is moved back to "ready" and claimed
  again in a new transaction while its window is open. Tickets whose nullifier the ledger already records are retired before
  a claim is built, so a ticket is never paid twice and a late duplicate never spoils a new claim transaction.
- **Tests.** New tests run a stuck own proposal with 5 claims behind it (proof never comes; quota exhausted; and the loop
  being woken every 500 ms). All three fail on build 10 code ("claim 0 of 5 never left") and pass on build 11. Blend service
  lib tests: 114 passed, 1 ignored (pre-existing). PoW service lib tests: 54 passed.
- **Not yet verified.** That claims keep settling across a real own block proposal on the testnet. Why the leadership proof
  is late (most likely the PoL scan running slower than the chain on nodes with many notes) is not fixed here; that proposal
  may still go out late or be dropped after 60 s. Time limits are in seconds and assume about 1 s per slot.
- No restart-based watchdog: the panel is unchanged apart from the build number.

## Build 10 (2026-11-07), node 0.3.4 + upstream PR 3986 backport
- Blend winning-slot pre-poll (upstream PR 3986, commit `9739b5fc`) backported onto tag `0.3.4`. Did not fix the claim stall
  after an own block proposal (see build 11).

## Build 9 (2026-10-31), node 0.3.4 (unchanged)
- Renamed from "LogosMiner" to **Logos Node for Windows**: `LogosNode.bat`, `logos-node.ini`, zip `LogosNode-win64-<version>.zip`,
  and the panel's product name and texts.
- Migration for installs of builds 6 to 8: the panel adds `LogosNode.bat` next to `LogosMiner.bat` and keeps using an existing
  `logos-miner.ini`; it never renames or edits the old launcher, the settings or `data\`. The status screen shows the settings
  file in use. If both settings files exist, the old one wins unless the new one was edited. New option `--settings-file`.
- The update manifest keeps `"app": "LogosMiner"` and the same URL so build 6 to 8 panels keep updating; the panel accepts
  `LogosMiner` and `LogosNode`.
- Fix: after menu U (and after starting the node from the menu) "Press Enter" could do nothing. Likely cause: the hidden helper the
  panel starts could briefly get a console window and keep the keyboard focus while hidden. Helpers are now created hidden
  (Win32_ProcessStartup ShowWindow = 0) and the panel takes the focus back. After a successful update the panel now opens the
  new panel in a new window by itself. Panels of builds 6 to 8 still have the old behaviour while they install this update:
  click once inside the window, or just close it.

## Repository updates (no new build)
- 2026-10-31: README picture and social preview image (mock-ups with example values), ASCII banner, a pinned
  disclaimer, issue forms, a pull request checklist, supported versions in SECURITY.md.

## Build 8 (2026-10-31), node 0.3.4
- Node `logos-blockchain-node` 0.3.4 (upstream tag `0.3.4`, commit `f7ab0323`), same one-line Windows patch as before.
- An existing 0.3.2 `data\user_config.yaml` is converted on first start; the original is kept as `user_config.yaml.0.3.2.bak`.
- The panel runs `--check-config` before every start; update rollback also restores the matching config.
- Includes the Send (S) and Receive (A) menus developed as the build 7 candidate.
- First release published on GitHub, with sources, build scripts and third-party licence texts.

## Build 7 (2026-10-16 to 10-19), candidate, not released on its own
- Send (S) and Receive (A): transfers built and signed locally by `lxpost.exe`, fee shown, typed confirmation, `--dry-run`.
- Security review of the updater (signature checked before parsing, no downgrade or replay, https/file only, path allowlist).

## Build 6 (2026-10-15)
- Mining really starts: a helper re-arms `PUT /pow/mining/start` once the node is Online, and respects a manual pause.
- Mining state comes from `/pow/status`, with a fallback to the node log when the node answers 408.
- **Update menu (U)**: RSA-3072 signed manifest, per-file SHA-256, backup and automatic rollback.

## Build 5 (2026-10-15)
- Auto-claim threshold raised from 2,000,000,000 to the maximum, so mining and auto-claim do not stop at that balance.

## Build 4 (2026-10-15)
- `threads=auto`, a status screen with a bootstrap countdown, restart menu (R), auto-heal restart (at most 3 in 6 h), and a better log view.

## Build 3 (2026-10-15)
- Wallet balance (W) and Inscribe (I) menus: text, images and files.
- Works without admin rights or Developer Mode: the node's file logger, which needs symlinks, is disabled and logs go to `data\node.log`.

## Build 2 (2026-10-15)
- Claim rewards (C) fixed: retries and a progress spinner while the node's PoW endpoints are slow (HTTP 408).

## Build 1 (2026-10-14)
- First native Windows build of the node 0.3.2 with MinGW-w64: rapidsnark/GMP for MinGW, link fixes for the official
  circuits libraries, a `c_ulong` cast and NUL-trim in rust-rapidsnark.
- Panel: full node or mine-only, firewall rules, CORS pinned to loopback, ACL on `data\`.
