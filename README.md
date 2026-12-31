# p5d

<p align='center'>

<img src='image.png'/>

<blockquote>p5d running on the left with the preview in <a href='https://terminal-browser.com'>terminal-browser</a></blockquote>
</p>

A friendly, editor-agnostic dev server and debugger daemon for p5.js
sketchspaces.

`p5d` reloads the preview when a watched file (such as the `sketch.js`) is
changed. All browser logs are streamed back to `stdout` allowing the user to see
pretty printed logs. A few CDP proxy endpoints for debugging are available for
other clients to use too.

When ran inside an existing sketchspace (a directory containing `p5.json` or
`sketch.js`), `p5d` ensures the usual support files (types, tsconfig, asset
loader) are present.

## Install

The easiest way is to use the pipe to shell script:

```sh
curl -fsSL https://raw.githubusercontent.com/prjctimg/p5d/main/install.sh | bash
```

Or grab a release archive from GitHub Releases and place `p5d` on your `PATH`.

```sh
blood build --release -o p5d
# binary at ./p5d
```

Requires [Blood](https://blood-lang.org) 0.0.24+ and Clang 16+.

### Termux

Termux runs on Android/bionic (not glibc). The `aarch64-linux` / `aarch64-termux` release builds are glibc aarch64 binaries, so they run on Termux **inside a proot glibc distro** (not directly on the Termux host):

```sh
pkg install proot-distro
proot-distro install ubuntu
proot-distro login ubuntu
# inside ubuntu: install clang + blood, then install/run p5d
```

The code uses `std.sys.temp_dir()` and relative/plugin-root paths (no hardcoded `/tmp`/`/usr/share`), and `install.sh` detects Termux to warn about the proot-distro requirement.

## Usage

```sh
p5d [port] [options]
p5d init [name]
```

Commands:

- `init [name]` - create/initialize a sketchspace folder (creates `p5.json`,
  `sketch.js`, `tsconfig.json`, and type definitions)

### Options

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
- `--timestamps, --no-timestamps` - show or hide timestamps in printed logs
  (default: hidden)
- `--color / --no-color` - force or disable colored output
- `-h, --help` - show help
- `-V, --version` - show version

Here's a simple example:

```sh
p5d init my-sketch
p5d 8000 --dir ./my-sketch
p5d 8080 --dir ./my-sketch --cdp-port 9222
```

### HTTP API

`p5d` exposes an HTTP API that allows other clients to access browser devtools
data.

Stream console logs:

```sh
curl -N http://127.0.0.1:8000/api/console/stream
```

Check server health:

```sh
curl http://127.0.0.1:8000/api/health
```

#### GET

- `/api/console/stream` - stream formatted console logs (text/plain, heartbeat)
- `/api/cdp/debug/breakpoints` - list breakpoints
- `/api/cdp/debug/state` - current debugger state
- `/api/cdp/debug/stack` - current paused stack
- `/api/cdp/status` - CDP connection status
- `/api/cdp/stream` - NDJSON CDP event stream
- `/api/cdp/page/screenshot` - capture a screenshot
- `/api/health` - server health

#### POST

- `/api/console/log` - ingest browser console logs
- `/api/cdp/connect` - connect to Chrome DevTools Protocol
- `/api/cdp/evaluate` - evaluate JavaScript in the browser context
- `/api/cdp/properties` - inspect runtime object properties
- `/api/cdp/debug/break` - set a breakpoint
- `/api/cdp/debug/remove` - remove a breakpoint
- `/api/cdp/debug/continue` - resume execution
- `/api/cdp/debug/pause` - pause execution
- `/api/cdp/debug/pauseExceptions` - configure pause-on-exceptions behavior
- `/api/cdp/debug/step` - step over
- `/api/cdp/debug/stepIn` - step into
- `/api/cdp/debug/stepOut` - step out
- `/api/cdp/page/reload` - reload the page

#### DELETE

- `/api/cdp/network` - clear captured network entries
- `/api/cdp/connect` - disconnect CDP

## Editor integrations

`p5d` has no editor-specific logic. Any client with access to the shell can
integrate with it.

See [p5.nvim](https://github.com/prjctimg/p5.nvim) to see `p5d` in action.

> [!note]
>
> Support for other editor plugins for `p5.js` is the long term goal, reducing
> the loc to maintain since the basic features are included in the daemon by
> default.
>
> Hoping to see other community integrations with Emacs, Vim, Helix,
> `flow-control`,
> [VSCode](https://marketplace.visualstudio.com/items?itemName=samplavigne.p5-vscode).

## License

(c) [prjctimg](https://prjctimg.me). Released under GPL-3.0
