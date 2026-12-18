@echo off
rem flamehunt.bat -- DeviantArt flame hunt in your default browser (u211/u212).
rem If the 4kfract server is already running on the port (default 8765, the
rem form's own), just opens the hunt page on it -- since u212 the server runs
rem any sibling *_cgi.lua named in the URL.  Otherwise starts the server
rem (with the normal 4kfract_cgi.lua, which still serves the form) and opens
rem the page.  Needs luajit on PATH and curl.exe (Windows 10 1803+).
rem   flamehunt.bat            port 8765
rem   flamehunt.bat 9000       another port
setlocal
cd /d "%~dp0"
set PORT=%1
if "%PORT%"=="" set PORT=8765
set URL=http://127.0.0.1:%PORT%/cgi-bin/flamehunt_cgi.lua
where curl >nul 2>nul || echo WARNING: curl.exe not found on PATH -- the hunt cannot fetch anything.
curl -s -m 2 -o nul "http://127.0.0.1:%PORT%/" >nul 2>nul
if not errorlevel 1 (
  echo server already up on port %PORT% -- opening the page
  start "" "%URL%"
  goto :eof
)
start "4kfract server (port %PORT%)" luajit 4kfract_server.lua --port %PORT% --no-browser
timeout /t 2 /nobreak >nul
start "" "%URL%"
endlocal
