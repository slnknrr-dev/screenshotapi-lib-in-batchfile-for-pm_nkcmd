# screenshot: screen captures to PNG, JPG or BMP for nkcmd

| field | value |
|---|---|
| kind | package |
| name | screenshot |
| version | 0.1.0 |
| category | desktop |
| builds | ps |
| abi | 1 |

Saves the whole desktop, one monitor or a rectangle to an image file. A package for [nkcmd](https://github.com/slnknrr-dev/nkcmd-cli-in-batchfile-for-sysadmin), the command set for Windows in one batch file: it does nothing on its own, run it through `nkcmd`. Builds: PowerShell.

## Install

```bat
nkcmd pm add screenshot
```

From a local file instead of the index: `nkcmd pm add screenshot.nkpkg` (built by `build.cmd` or downloaded from the releases).

## Use

```
nkcmd screenshot <out.png|.jpg|.bmp>                    every monitor; OK|FAIL SAVE <path>; errorlevel = failures
nkcmd screenshot <out> monitor <n>                      one monitor, n as in "nkcmd monitor"
nkcmd screenshot <out> region <x> <y> <width> <height>  a rectangle in screen pixels
```

```bat
call nkcmd screenshot "%USERPROFILE%\Desktop\shot.png" monitor 0
```

The capture is in real pixels also on scaled displays (the process declares itself DPI-aware). The first run compiles a small helper into `%LOCALAPPDATA%\nkcmd.cli\native` once; later runs load it. It needs an interactive desktop: a service or a locked session captures black or fails.

From another batch file, call it with `call nkcmd screenshot ...`. `for /f` reads the output but loses the errorlevel; read the errorlevel from a direct `call`. An errorlevel below zero is an error of nkcmd or of the call: -1 bad arguments, -5 not supported by this Windows.

## Build and test

```bat
build.cmd                 :: dist\screenshot.nkpkg from every src\screenshot.<host>.bat; version from the table above
tests\test-screenshot.cmd      :: errorlevel = failed checks
```

Both use `nkcmd.cmd` from the `NKCMD` variable or from the nkcmd repository next to this one.

## Release

`.github/workflows/release.yml` tests and builds on every push to `main`. When the version in the table above has no release yet, it creates `v<version>` with `screenshot.nkpkg` and `SHA256SUMS` and tells the nkcmd index (optional secret `NKCMD_DISPATCH_TOKEN`; without it the index finds the release within 15 minutes). The repository carries the topic `nkcmd-package`.

## License

MIT, see [LICENSE](LICENSE).
