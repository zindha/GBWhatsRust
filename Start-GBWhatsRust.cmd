@echo off
setlocal EnableExtensions DisableDelayedExpansion
if /I "%HTTP_PROXY%"=="http://127.0.0.1:41987" set "HTTP_PROXY="
if /I "%HTTPS_PROXY%"=="http://127.0.0.1:41987" set "HTTPS_PROXY="
if /I "%ALL_PROXY%"=="http://127.0.0.1:41987" set "ALL_PROXY="
set "GBWhatsRustExe=%~dp0target\plus-base\release\gbwhatsrust-native.exe"
if not exist "%GBWhatsRustExe%" set "GBWhatsRustExe=%~dp0target\plus-base\debug\gbwhatsrust-native.exe"
if not exist "%GBWhatsRustExe%" (
  echo GBWhatsRust has not been built.
  echo Run cargo build --locked --target-dir target\plus-base --bin gbwhatsrust-native -j 1
  echo Previous packages remain in dist; this launcher never falls back to the old application.
  exit /b 1
)
start "GBWhatsRust" /D "%~dp0" "%GBWhatsRustExe%" %*
