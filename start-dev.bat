@echo off
REM ============================================================================
REM  rotki_CryptoSteuer - web dev mode starter
REM ============================================================================
REM  Starts the development environment without building an installer:
REM    - Backend (rotkehlchen) via uv run                http://127.0.0.1:4242
REM    - Frontend via Vite (open in a browser)           http://localhost:8080
REM    - Starling + Colibri (Rust services) for price queries
REM
REM  The first start compiles the Rust services (about 20 minutes); afterwards
REM  they are cached. Details: RCS.md in the repo root, section "Web-Dev-Modus".
REM
REM  Python changes become active after a backend restart (Ctrl+C in this
REM  window, then run this script again). Frontend changes hot-reload.
REM
REM  Usage: double-click start-dev.bat  or run:  cmd /c start-dev.bat
REM ============================================================================

setlocal

echo === Setting up development environment ===

REM --- Strawberry Perl (must precede the Git Bash perl in PATH; openssl needs it for the Rust build) ---
set "PATH=C:\Strawberry\perl\bin;%PATH%"

REM --- Rust toolchain (cargo is needed for Starling/Colibri; the version comes from rust-toolchain.toml) ---
set "PATH=%USERPROFILE%\.cargo\bin;%PATH%"

REM --- fnm (Node Version Manager, at the location the Winget package uses) ---
set "FNM=%LOCALAPPDATA%\Microsoft\WinGet\Packages\Schniz.fnm_Microsoft.Winget.Source_8wekyb3d8bbwe"
set "PATH=%FNM%;%PATH%"

REM --- Activate Node 24 via fnm (rotki requires ^24 <25; Node 26 does not work) ---
for /f "tokens=*" %%i in ('fnm env --shell cmd') do call %%i
call fnm use 24
if errorlevel 1 (
    echo ERROR: fnm use 24 failed
    pause
    exit /b 1
)

echo.
echo === Environment ready ===
perl --version 2>nul | findstr "version"
cargo --version
node --version
REM --- pnpm is pnpm.cmd under cmd; without `call` it would end this script ---
call pnpm --version
uv --version
echo.

REM --- Change into frontend/ of this checkout and start dev:web ---
REM --- (pnpm switches itself to the version pinned in package.json) ---
cd /d "%~dp0frontend"
echo === Starting rotki web dev mode ===
echo === Open in browser: http://localhost:8080 ===
echo === Stop with Ctrl+C ===
echo.

call pnpm run dev:web

set "EXIT_CODE=%ERRORLEVEL%"
echo.
echo === Dev mode ended (exit code %EXIT_CODE%) ===
pause
exit /b %EXIT_CODE%
