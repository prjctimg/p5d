# p5d

![](image.png)

A friendly, editor-agnostic dev server and debugger daemon for p5.js
sketchspaces.

`p5d` reloads the preview when a watched file (such as the `sketch.js`) is
changed. All browser logs are streamed back to `stdout` allowing the user to see
pretty printed logs. A few CDP proxy endpoints for debugging are available for
other clients to use too.

When run inside an existing sketchspace (a directory containing `p5.json` or
`sketch.js`), `p5d` ensures the usual support files (types, tsconfig, asset
loader) are present. To scaffold a new sketchspace explicitly, use `p5d init`.

## Install

The easiest way is to use the pipe to shell script:

```sh
curl -fsSL https://raw.githubusercontent.com/prjctimg/p5d/main/install.sh | bash
```

### Prebuilt binaries

Download a release archive from GitHub Releases and place `p5d` on your `PATH`.

### Build from source

```sh
cargo build --release
# binary at target/release/p5d
```

## Usage

```sh
p5d [port] [options]
p5d init [name]
```

Commands:

- `init [name]` - create/initialize a sketchspace folder (creates `p5.json`,
  `sketch.js`, `tsconfig.json`, and type definitions)

Options:

- `[port]` - server port (default: `8000`)
- `--dir, --watch-dir <path>` - sketch directory to serve (default: current
  directory)
- `--host <addr>` - bind address (default: `127.0.0.1`)
- `--lr-port <port>` - live reload WebSocket port (default: `12002`)
- `--lr-debounce <ms>` - live reload debounce in milliseconds (default: `300`)
- `--lr-extensions <exts>` - comma-separated file extensions to watch (default:
  `.js,.css,.html,.json`)
- `--lr-exclude <names>` - comma-separated directory/file names to exclude
  (default: `.git,node_modules,dist,build`)
- `--lr-disabled` - disable live reload
- `--cdp-port <port>` - Chrome DevTools Protocol port (default: `9222`)
- `--verbose, --debug, -v` - enable verbose logging
- `--timestamps / --no-timestamps` - show or hide timestamps in printed logs
  (default: hidden)
- `--color / --no-color` - force or disable colored output
- `-h, --help` - show help
- `-V, --version` - show version

Examples:

```sh
p5d init my-sketch
p5d 8000 --dir ./my-sketch
p5d 8080 --dir ./my-sketch --cdp-port 9222
```

## HTTP API

- `GET /api/health` - server health
- `POST /api/console/log` - ingest browser console logs
- `GET /api/console/stream` - stream formatted console logs (text/plain,
  heartbeat)
- `GET /api/cdp/status` - CDP connection status
- `POST /api/cdp/connect` - connect to Chrome DevTools Protocol
- `DELETE /api/cdp/connect` - disconnect CDP
- `GET /api/cdp/stream` - NDJSON CDP event stream
- `POST /api/cdp/evaluate` - evaluate JavaScript in the browser context
- `POST /api/cdp/properties` - inspect runtime object properties
- `GET /api/cdp/debug/state` - current debugger state
- `GET /api/cdp/debug/stack` - current paused stack
- `POST /api/cdp/debug/break` - set a breakpoint
- `POST /api/cdp/debug/remove` - remove a breakpoint
- `GET /api/cdp/debug/breakpoints` - list breakpoints
- `POST /api/cdp/debug/continue` - resume execution
- `POST /api/cdp/debug/pause` - pause execution
- `POST /api/cdp/debug/pauseExceptions` - configure pause-on-exceptions behavior
- `POST /api/cdp/debug/step` - step over
- `POST /api/cdp/debug/stepIn` - step into
- `POST /api/cdp/debug/stepOut` - step out
- `DELETE /api/cdp/network` - clear captured network entries
- `POST /api/cdp/page/reload` - reload the page
- `GET /api/cdp/page/screenshot` - capture a screenshot

## Editor integrations

`p5d` is protocol-first and has no editor-specific logic. Any editor can:

1. Start `p5d --dir <sketch> <port>`
2. Open `http://localhost:<port>`
3. Stream logs from `/api/console/stream` or `/api/cdp/stream`
4. Use `/api/cdp/*` endpoints for debug tooling

[p5.nvim](https://github.com/prjctimg/p5.nvim) is a Neovim integration built on
top of `p5d`.

## License

(c) [prjctimg](https://prjctimg.me). Released under GPL-3.0
