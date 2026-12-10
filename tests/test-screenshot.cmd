@rem screenshot tests through nkcmd. Usage: tests\test-screenshot.cmd   (errorlevel = number of failed checks)
@rem Works on a temporary copy of nkcmd.cmd with its own LOCALAPPDATA.
@setlocal
@set "NK=%NKCMD%"
@if not defined NK set "NK=%~dp0..\..\..\nkcmd-cli-in-batchfile-for-sysadmin\main\nkcmd.cmd"
@set "T=%TEMP%\screenshot-test-%RANDOM%%RANDOM%"
@mkdir "%T%\lad"
@set "LOCALAPPDATA=%T%\lad"
@copy /y "%NK%" "%T%\nkcmd.cmd" >NUL
@set "N=%T%\nkcmd.cmd"
@set /a "FAILS=0, CHECKS=0"
@call "%~dp0..\build.cmd" >NUL
@call :rc 0 "build"
@call "%N%" pm add "%~dp0..\dist\screenshot.nkpkg" >NUL
@call :rc 0 "pm add"
@rem every check runs once per build: NKCMD_HOST puts that build first, and a command it lacks (-9) still reaches the other
@for %%H in (ps) do @call :suite %%H
@set "NKCMD_HOST="
@echo # %CHECKS% checks, %FAILS% failed
@rmdir /s /q "%T%" 2>NUL
@endlocal&@exit /b %FAILS%

:suite
@set "NKCMD_HOST=%~1"
@echo # build: %~1
@call "%N%" pm ls >"%T%\o.txt"
@call :has "+%~1 " "the %~1 build is installed"
@call "%N%" screenshot --help >"%T%\o.txt"
@call :rc 0 "--help"
@call :first "screenshot - screen captures to PNG, JPG or BMP" "--help: first line"
@call "%N%" screenshot --no-such-option >NUL 2>NUL
@call :rc -1 "unknown option: -1"

@call "%N%" screenshot "%T%\all.png" >"%T%\o.txt"
@call :rc 0 "whole desktop: 0 failures"
@rem the path is printed in its long form and %TEMP% may be 8.3 (C:\Users\RUNNER~1 on CI): compare the start and the end
@set "GOT="
@set /p GOT=<"%T%\o.txt"
@if /i "%GOT:~0,8%%GOT:~-8%" == "OK SAVE \all.png" (@call :ok "whole desktop: line") else (@call :fail "whole desktop: line (got: %GOT%)")
@set "Z=0"
@for %%F in ("%T%\all.png") do @set "Z=%%~zF"
@if %Z% GTR 1000 (@call :ok "whole desktop: an image") else (@call :fail "whole desktop: an image (%Z% bytes)")
@call "%N%" screenshot "%T%\r.bmp" region 0 0 40 30 >"%T%\o.txt"
@call :rc 0 "region"
@for %%F in ("%T%\r.bmp") do @set "Z=%%~zF"
@if %Z% GEQ 3600 (@call :ok "region: a 40x30 bitmap") else (@call :fail "region: a 40x30 bitmap (%Z% bytes)")
@call "%N%" screenshot "%T%\m.jpg" monitor 0 >"%T%\o.txt"
@call :rc 0 "monitor 0"
@call "%N%" screenshot "%T%\m.jpg" monitor 99 >NUL 2>NUL
@call :rc -1 "a missing monitor: -1"
@call "%N%" screenshot "%T%\x.gif" >NUL 2>NUL
@call :rc -1 "an unknown format: -1"
@call "%N%" screenshot "%T%\x.png" region 0 0 0 5 >NUL 2>NUL
@call :rc -1 "an empty region: -1"

@goto :eof

:rc
@set "GOT=%ERRORLEVEL%"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (errorlevel %GOT%)")
@goto :eof

:first
@set "GOT="
@set /p GOT=<"%T%\o.txt"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (got: %GOT%)")
@goto :eof

:lines
@for /f %%C in ('@type "%T%\o.txt" ^| "%WinDir%\System32\find.exe" /c /v ""') do @set "GOT=%%C"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (lines: %GOT%)")
@goto :eof

:has
@"%WinDir%\System32\findstr.exe" /l /c:"%~1" "%T%\o.txt" >NUL && (@call :ok "%~2") || (@call :fail "%~2")
@goto :eof

:ok
@set /a "CHECKS+=1"
@echo ok %CHECKS% - [%NKCMD_HOST%] %~1
@goto :eof

:fail
@set /a "CHECKS+=1, FAILS+=1"
@echo not ok %CHECKS% - [%NKCMD_HOST%] %~1
@goto :eof
