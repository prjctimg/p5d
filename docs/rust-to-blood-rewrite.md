# p5d: Rust to Blood rewrite

Date: 2026-12-31

This documents the p5d rewrite from Rust to [Blood](https://blood-lang.org) (Blood 0.0.25, `blood build --release`).

## Why

p5d is a small, editor-agnostic dev server/debug daemon for p5.js sketchspaces. The Rust version worked, but carried a heavy dependency/runtime stack for a daemon whose job is mostly: serve files, inject a reload hook, stream browser logs, and expose a small CDP/control API.

The Blood rewrite keeps the same CLI and HTTP surface while compiling to a much smaller native binary.

## Codebase

| | Rust (v0.1.5) | Blood (v0.2.0) |
|---|---:|---:|
| Main source | `src/main.rs` (3488 lines) | `src/main.blood` (2685 lines) |
| Assets | `assets/inject/*.js`, `assets/types/p5.d.ts` (embedded via `include_str!`) | same asset files on disk; daemon serves/injects JS via `/__p5d/*.js` and reads types from `assets/types/` |
| Build | `cargo build --release` | `blood build --release -o p5d` |
| Runtime deps (Rust) | tokio, axum, hyper, reqwest, tungstenite, walkdir, etc. | Blood std + `http` package |

Notes:
- TS type handling is no longer hardcoded in source: `p5.d.ts` is read from disk (`assets/types/p5.d.ts`) and `global.d.ts` is generated at runtime (port of the Rust generator).
- Injected console/livereload scripts are served as JS endpoints (`/__p5d/console.js`, `/__p5d/livereload.js`) instead of inlining raw script bodies into HTML.

## Binary size

Measured on aarch64-linux (release builds, stripped ELF):

| | Rust (v0.1.5) | Blood (v0.2.0) | Change |
|---|---:|---:|---:|
| Binary (uncompressed) | 8.9 MB | 899 KB | ~9.9x smaller |
| Release archive (aarch64-linux) | 3.53 MB (`.tar.gz`) | 624 KB (`.tar.gz`) | ~5.7x smaller |
| Release archive (x86_64-linux) | 3.72 MB | 630 KB | ~5.9x smaller |
| Release archive (aarch64-darwin) | 3.78 MB | 610 KB | ~6.2x smaller |
| Release archive (x86_64-windows) | 3.44 MB (`.zip`) | 701 KB (`.zip`) | ~4.9x smaller |

## Performance (crude local benchmark)

Machine: aarch64 Linux (same host), local loopback, 5 runs (`--version`) / 20 runs (`/api/health`, warmed).

| | Rust (v0.1.5) | Blood (v0.2.0) |
|---|---:|---:|
| `p5d --version` median | 11.51 ms | 6.35 ms |
| `GET /api/health` median | 3.17 ms | 3.59 ms |

This is a rough sanity check, not a full benchmark suite. The main observed win is startup/binary size; steady-state local HTTP latency is roughly in the same range.

## Logging / p5.nvim compatibility

`p5d` prints browser console logs to stdout immediately when received (`POST /api/console/log`), which is the path editors/clients (including p5.nvim) rely on for timely logs.

Rewrite logging adjustments made for consistency:

- Browser log lines use the same emoji/level-label/message shape as daemon logs (`emoji label message`), matching the Rust `vlog/print_browser_log` text style (timestamps still controlled by `--timestamps`).
- Logs are emitted immediately on receipt (no delayed flush for the stdout line).
- `/api/console/stream` remains available (JSONL snapshot) and `/api/health` still reports buffer size.

Remaining known gaps (not logging-related):

- WS live-reload is real (`--lr-port`) but currently single-client (Blood linear `Fd` ownership constraint).
- CDP is minimal/snapshot (connect/disconnect/status/evaluate + basic debug/stream), not full background pump/breakpoints/network streaming parity.
- No OS signal cleanup hook.
- ANSI color parity is incomplete.

## Termux

Termux runs on Android/bionic. The `aarch64-termux` release artifact is a glibc aarch64-linux build (same arch), so it does **not** run directly on the Termux host; run it inside a glibc `proot-distro` environment. The code is Termux-path-safe (TMPDIR-aware temp dir, no hardcoded `/tmp`/`/usr/share`, `curl`/`wget` fallback) and `install.sh` detects Termux to warn about proot-distro.
