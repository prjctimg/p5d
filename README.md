# p5d

<p align='center'>

<img src='image.png'/>

<blockquote>p5d running on the left with the preview in <a href='https://terminal-browser.com'>terminal-browser</a></blockquote>
</p>

A friendly, editor-agnostic dev server and debugger daemon for
[p5.js sketchspaces](https://prjctimg.me/blg/) with a tiny footprint.

## Backstory (rant,you don't need to read this)

Before it manifested as a standalone daemon, `p5d` was a (dirty) Python script
that I used in earlier versions of `p5.nvim` for the reload server. It was great
as a proof of concept, but it still had the overhead of a Python runtime and
modules had to be installed that the script relied on. Too messy and not
friendly to install, a standalone binary would remedy this.

Initially written in Rust (which is better than Blood btw), and then ported by
agents to Blood.

The built binary for `p5d` weighs ~776 KB (aarch64-linux, v0.2.0 release) and
uses ~2.0 MB RSS while serving. That's ~11.7x smaller on disk than the last
Rust release (v0.1.5, 8.85 MB) and ~4.3x less memory (8.6 MB RSS).

Then I thought it would be nice to just make the program also handle all the
stuff needed to manage sketchspaces, such that the other editors would simply
consume the binary rather than reinventing the wheel. That way, all the
improvements would be available to other editors ensuring a friendly experience
throughout.

`p5d` has no editor-specific logic. Any client with access to the shell can
integrate with it for example, [p5.nvim](https://github.com/prjctimg/p5.nvim).

> [!note]
>
> Support for other editor plugins for `p5.js` is the long term goal.
>
> Hoping to see other community integrations. If you work on something, reach
> out to me on Discord and we'll have it enlisted here for others to find it
> too!

My setup is terminal-centric, I use `terminal-browser` (in Ghostty) for
previewing my sketches or Tern and edit in `nvim` which allows me to sync the
changes back to my sketchbook. All of this without leaving the terminal.

This isn't saying my way of doing things is the best, but it makes sense when
you pair this with a [sketchbook](https://github.com/prjctimg/sketchbook) and
`p5.nvim`.

The allure of zero context switching being the motivation for all of this.

## Getting started

`p5d` reloads the preview when a watched file (such as the `sketch.js`) is
changed. All browser logs are streamed back to `stdout` allowing the user to see
pretty printed logs. A few CDP proxy endpoints for debugging are available for
other clients to use too.

When ran inside an existing sketchspace (a directory containing `p5.json` or
`sketch.js`), `p5d` ensures the usual support files (types, tsconfig, asset
loader) are present.

The easiest way to install `p5d` is to use the pipe to shell script:

```sh
curl -fsSL https://raw.githubusercontent.com/prjctimg/p5d/main/install.sh | bash
```

Or grab a release archive from GitHub Releases and place `p5d` on your `PATH`.

```sh
# requires blood 0.0.24+ and clang 16+, binary at ./p5d
blood build --release -o p5d
```

## Usage

```sh
p5d [port] [options]
p5d init [name]
```

Commands:

- `init [name]` - create/initialize a sketchspace folder (creates `p5.json`,
  `sketch.js`, `tsconfig.json`, and type definitions)

### Options

The `lr` prefix means live-reload.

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

## Contributing

All contributions are welcome!

Read [CONTRIBUTING](./CONTRIBUTING.md) for more details.

## License

(c) [prjctimg](https://prjctimg.me). Released under GPL-3.0
