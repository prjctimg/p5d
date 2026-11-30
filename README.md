# p5d

A small, editor-agnostic dev server and debugger daemon for p5.js sketches.

`p5d` serves sketch files, injects live-reload and console capture, provides a browser console log stream, and exposes a CDP-backed debug API for editor integrations.

## Features

- Static file server for p5.js sketchspaces
- Live reload over WebSocket
- Browser console capture and streaming
- CDP proxy endpoints for debugging, evaluation, screenshots, and network inspection
- Auto-creates minimal sketch files (`p5.json`, `sketch.js`, `tsconfig.json`, type defs)
- Serves versioned `p5.js` from local cache or downloads from jsDelivr

## Install

### Prebuilt binaries

Download a release archive from GitHub Releases and place `p5d` on your `PATH`.

### Build from source

```sh
cargo build --release
# binary at target/release/p5d
```

## Usage

```sh
p5d [port] [--dir <path>] [--lr-port <port>] [--lr-debounce <ms>] [--lr-extensions <.js,.css,...>] [--lr-exclude <.git,...>] [--lr-disabled] [--cdp-port <port>] [--verbose]
```

Examples:

```sh
p5d 8000 --dir ./my-sketch
p5d 8080 --dir ./my-sketch --cdp-port 9222
```

## HTTP API

- `GET /api/health` - server health
- `POST /api/console/log` - ingest browser console logs
- `GET /api/console/stream` - stream formatted console logs (text/plain, heartbeat)
- `GET /api/cdp/status` - CDP connection status
- `POST /api/cdp/connect` - connect to Chrome DevTools Protocol
- `DELETE /api/cdp/connect` - disconnect CDP
- `GET /api/cdp/stream` - NDJSON CDP event stream
- `POST /api/cdp/evaluate` - evaluate JS in browser context
- `POST /api/cdp/debug/*` - debugger controls (breakpoints, step, pause, continue)
- `POST /api/cdp/page/reload` - reload page
- `GET /api/cdp/page/screenshot` - capture screenshot

## Editor integrations

`p5d` is protocol-first and has no editor-specific logic. Any editor can:

1. Start `p5d --dir <sketch> <port>`
2. Open `http://localhost:<port>`
3. Stream logs from `/api/console/stream` or `/api/cdp/stream`
4. Use `/api/cdp/*` endpoints for debug tooling

## License

GPL-3.0
