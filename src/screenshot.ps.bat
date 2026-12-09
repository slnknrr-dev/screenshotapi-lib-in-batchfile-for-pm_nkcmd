@rem screenshot: screen captures to PNG, JPG or BMP. nkcmd package, PowerShell build, ABI 1..1
@rem nkcmd-features: screen monitor region
@if not defined NKCMD_VER (@echo screenshot - part of nkcmd. Install it with: nkcmd pm add screenshot, then: nkcmd screenshot --help>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -1&@goto :eof)
@set /a ".screenshot.bad=((NKCMD_VER-1)|(1-NKCMD_VER))>>31"
@if not "%.screenshot.bad%" == "0" (@set ".screenshot.bad="&@echo screenshot: needs nkcmd ABI 1, this nkcmd has ABI %NKCMD_VER%>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -5&@goto :eof)
@set ".screenshot.bad="&@set "NK_SELF=%~f0"&@set NK_ARGS=%*
@"%WinDir%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:NK_SELF);iex $t.Substring($t.IndexOf('#PS'+'-BEGIN'))"
@rem the main script is a .cmd, so "set" clears the errorlevel even in this .bat: give it back in the same line
@set "NK_SELF="&@set "NK_ARGS="&@"%WinDir%\System32\cmd.exe" /D /C exit /b %ERRORLEVEL%
@goto :eof
#PS-BEGIN
$ErrorActionPreference = 'Stop'
$PKG = 'screenshot'
function Say([string]$s) { [Console]::Out.WriteLine($s) }
function Fail([string]$s) { [Console]::Error.WriteLine("${PKG}: $s"); exit -1 }
$argv = @(); foreach ($m in [regex]::Matches([string]$env:NK_ARGS, '"([^"]*)"|(\S+)')) { if ($m.Groups[1].Success) { $argv += $m.Groups[1].Value } else { $argv += $m.Groups[2].Value } }
$a = @($argv | Select-Object -Skip 1)
function Use-Native([string]$code, [string]$type) {
  if ($type -as [type]) { return }
  $dir = Join-Path $env:LOCALAPPDATA 'nkcmd.cli\native'
  $sha = [BitConverter]::ToString([Security.Cryptography.SHA1]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($code))).Replace('-', '').Substring(0, 16)
  $dll = Join-Path $dir "$PKG-$sha.dll"
  if (-not (Test-Path $dll)) {
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory $dir | Out-Null }
    $tmp = "$dll.$PID.tmp"
    Add-Type -TypeDefinition $code -OutputAssembly $tmp -OutputType Library
    try { Move-Item $tmp $dll -Force } catch { $dll = $tmp }
  }
  if (-not ($type -as [type])) { Add-Type -Path $dll }
}
function Help {
  Say 'screenshot - screen captures to PNG, JPG or BMP'
  Say '  screenshot <out.png|.jpg|.bmp>                  every monitor; OK|FAIL SAVE <path>; errorlevel = failures'
  Say '  screenshot <out> monitor <n>                    one monitor, n as in "nkcmd monitor"'
  Say '  screenshot <out> region <x> <y> <width> <height>  a rectangle in screen pixels'
}
$rest = @()
foreach ($x in $a) {
  if ($x -eq '--help' -or $x -eq '-h' -or $x -eq '/?' -or $x -eq '-?') { Help; exit 0 }
  if ($x.StartsWith('--')) { Fail "unknown option $x" }
  $rest += $x
}
if ($rest.Count -lt 1) { Fail 'no output file (see: nkcmd screenshot --help)' }
$out = [IO.Path]::GetFullPath($rest[0])
$fmt = @{ '.png' = 'Png'; '.jpg' = 'Jpeg'; '.jpeg' = 'Jpeg'; '.bmp' = 'Bmp' }[[IO.Path]::GetExtension($out).ToLower()]
if (-not $fmt) { Fail 'the file must end with .png, .jpg or .bmp' }
Use-Native 'public static class NkScreenDpi { [System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool SetProcessDPIAware(); }' 'NkScreenDpi'
[void][NkScreenDpi]::SetProcessDPIAware()
Add-Type -AssemblyName System.Drawing, System.Windows.Forms
$r = [Windows.Forms.SystemInformation]::VirtualScreen
if ($rest.Count -ge 2) {
  switch ($rest[1].ToLower()) {
    'monitor' {
      $s = @([Windows.Forms.Screen]::AllScreens)
      if ($rest.Count -lt 3 -or $rest[2] -notmatch '^\d+$' -or [int]$rest[2] -ge $s.Count) { Fail "monitor needs a number 0..$($s.Count - 1)" }
      $r = $s[[int]$rest[2]].Bounds
    }
    'region' {
      if ($rest.Count -lt 6 -or (@($rest[2..5] | Where-Object { $_ -notmatch '^-?\d+$' }).Count)) { Fail 'region needs x y width height' }
      $r = New-Object Drawing.Rectangle ([int]$rest[2]), ([int]$rest[3]), ([int]$rest[4]), ([int]$rest[5])
      if ($r.Width -le 0 -or $r.Height -le 0) { Fail 'width and height must be above zero' }
    }
    default { Fail "unknown area $($rest[1])" }
  }
}
try {
  $bmp = New-Object Drawing.Bitmap $r.Width, $r.Height
  $g = [Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($r.Location, [Drawing.Point]::Empty, $r.Size)
  $bmp.Save($out, [Drawing.Imaging.ImageFormat]::$fmt)
  $g.Dispose(); $bmp.Dispose()
  Say "OK SAVE $out"; exit 0
} catch { Say "FAIL SAVE $out"; exit 1 }
