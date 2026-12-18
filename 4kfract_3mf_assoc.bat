@echo off
rem ==========================================================================
rem 4kfract_3mf_assoc.bat -- register the .3mf extension to 4kfract's 3D
rem viewport, so double-clicking a model opens it there.
rem
rem     4kfract_3mf_assoc.bat             register for THIS user (no admin)
rem     4kfract_3mf_assoc.bat /admin      register for all users (needs admin)
rem     4kfract_3mf_assoc.bat /uninstall  remove what this script added
rem
rem u808, her ask.  The sister of 4kfract_arg_assoc.bat and deliberately the
rem same shape: per-user by default (HKCU\Software\Classes needs no
rem elevation, applies at once, and is removable by the same script), /admin
rem for assoc + ftype, /uninstall that only gives the extension back if it is
rem still ours.
rem
rem WHY .3mf AND NOT ALSO .ply / .glb / .gltf / .usda.  --view-3d reads all
rem five, and 4kfractview.bat will open any of them -- but .3mf is the one
rem she asked for, and it is the one 4kfract itself writes by default for a
rem converted flame's model (u825).  The other four belong to tools she
rem already has: taking .ply from MeshLab or .glb from a model viewer,
rem unasked, is not a favour.  /also adds them if she wants them.
rem
rem     4kfract_3mf_assoc.bat /also       .3mf AND .ply .glb .gltf .usda
rem
rem TWO VERBS, as with .arg: Open (the model in the viewport) and "Open in
rem 4kfract, more detail" (the same with the triangle cap raised), because a
rem big export lands in the viewport decimated by default and the cap is the
rem one thing anybody wants to change.
rem
rem Both go through 4kfractview.bat, which resolves luajit's full path and
rem moves to the installation root -- the two things a registry command
rem string cannot do, and the reason the .arg association did not work until
rem u808.
rem ==========================================================================
setlocal EnableExtensions
set "HERE=%~dp0"
set "BAT=%HERE%4kfractview.bat"
set "PROGID=4kfract.Model3D"
set "MODE=user"
set "EXTS=.3mf"
if /i "%~1"=="/admin" set "MODE=admin"
if /i "%~1"=="/uninstall" set "MODE=uninstall"
if /i "%~1"=="/also" set "EXTS=.3mf .ply .glb .gltf .usda"
if /i "%~2"=="/also" set "EXTS=.3mf .ply .glb .gltf .usda"
if /i "%~1"=="/?" goto :usage
if /i "%~1"=="--help" goto :usage

if not exist "%BAT%" (
  echo.
  echo 4kfractview.bat was not found at "%BAT%".
  echo Keep the batch files together in the installation ROOT -- the folder
  echo above cgi-bin, beside 4kfractui.bat -- not in cgi-bin itself.
  echo.
  pause
  exit /b 2
)
if not exist "%HERE%4kfract_findluajit.bat" (
  echo.
  echo 4kfract_findluajit.bat was not found at "%HERE%".
  echo It ships beside this file; keep them together.
  echo.
  pause
  exit /b 2
)

if "%MODE%"=="uninstall" goto :uninstall

echo.
echo This will make Windows open 3D model files with 4kfract's viewport.
echo.
echo   viewer   : "%BAT%"
echo   types    : %EXTS%
if "%MODE%"=="user"  echo   scope    : this user only (HKCU\Software\Classes, no admin needed)
if "%MODE%"=="admin" echo   scope    : ALL users (assoc + ftype; needs an elevated prompt)

rem Find luajit BEFORE registering anything.  An association whose command
rem cannot start luajit opens a console that says so and closes before it can
rem be read, which looks exactly like a double-click that did nothing -- the
rem failure she reported for .arg.  Refuse instead.
call "%HERE%4kfract_findluajit.bat" /quiet
if not defined LUAJIT (
  call "%HERE%4kfract_findluajit.bat"
  echo.
  echo NOTHING WAS REGISTERED.
  echo.
  pause
  exit /b 3
)
echo   luajit   : "%LUAJIT%"
echo.
echo What these are associated with at the moment:
for %%E in (%EXTS%) do (
  reg query "HKCU\Software\Classes\%%E" /ve 2>nul | find /i "REG_" || echo   %%E  (nothing for this user)
)
echo.
set /p "YN=Register %EXTS% to the 4kfract viewport now?  [y/N] "
if /i not "%YN%"=="y" (
  echo Nothing was changed.
  exit /b 1
)

call "%HERE%4kfract_findluajit.bat" /path

if "%MODE%"=="admin" goto :admin

rem -- per user -------------------------------------------------------------
reg add "HKCU\Software\Classes\%PROGID%" /ve /t REG_SZ /d "3D model (4kfract viewport)" /f >nul || goto :regfail
reg add "HKCU\Software\Classes\%PROGID%\shell\open" /ve /t REG_SZ /d "&Open in the 4kfract 3D viewport" /f >nul || goto :regfail
reg add "HKCU\Software\Classes\%PROGID%\shell\open\command" /ve /t REG_SZ /d "\"%BAT%\" \"%%1\"" /f >nul || goto :regfail
reg add "HKCU\Software\Classes\%PROGID%\shell\detail" /ve /t REG_SZ /d "Open in 4kfract, &more detail" /f >nul || goto :regfail
reg add "HKCU\Software\Classes\%PROGID%\shell\detail\command" /ve /t REG_SZ /d "\"%BAT%\" \"%%1\" 4000000" /f >nul || goto :regfail
for %%E in (%EXTS%) do (
  reg add "HKCU\Software\Classes\%%E" /ve /t REG_SZ /d "%PROGID%" /f >nul || goto :regfail
)
goto :done

rem -- all users ------------------------------------------------------------
:admin
for %%E in (%EXTS%) do (
  assoc %%E=%PROGID% >nul || goto :adminfail
)
ftype %PROGID%="%BAT%" "%%1" >nul || goto :adminfail
goto :done

:done
rem Print back what was stored.  The command value goes through two levels of
rem quoting -- cmd's and reg's -- so showing it is the only honest way to say
rem it landed right.
echo.
echo Stored:
if "%MODE%"=="user" reg query "HKCU\Software\Classes\%PROGID%\shell\open\command" /ve
if "%MODE%"=="user" reg query "HKCU\Software\Classes\%PROGID%\shell\detail\command" /ve
if "%MODE%"=="admin" ftype %PROGID%
if exist "%SystemRoot%\system32\ie4uinit.exe" "%SystemRoot%\system32\ie4uinit.exe" -show >nul 2>nul
echo.
echo Done.  Double-click a .3mf to open it in the 4kfract viewport, or
echo right-click it for "Open in 4kfract, more detail".
echo.
echo If double-clicking still opens something else, Windows is holding a
echo UserChoice for that type which overrides this -- open Settings, Apps,
echo "Default apps", "Choose defaults by file type", and pick the viewer
echo once.  Windows protects that key with a per-user hash, so no script
echo can set it for you.
echo.
echo Undo at any time with:  4kfract_3mf_assoc.bat /uninstall
echo.
pause
exit /b 0

:uninstall
echo.
echo Removing the model associations this script created.
echo.
rem Only give an extension back if it is still pointing at us: another
rem program may have claimed it since, and taking its key away would be a
rem worse outcome than leaving ours behind.
for %%E in (.3mf .ply .glb .gltf .usda) do call :giveback %%E
reg delete "HKCU\Software\Classes\%PROGID%" /f >nul 2>nul
echo   %PROGID% removed.
assoc .3mf 2>nul | find /i "%PROGID%" >nul && (
  echo   A machine-wide association is also present.  Remove it from an
  echo   elevated prompt with:   assoc .3mf=   and   ftype %PROGID%=
)
if exist "%SystemRoot%\system32\ie4uinit.exe" "%SystemRoot%\system32\ie4uinit.exe" -show >nul 2>nul
echo.
pause
exit /b 0

:giveback
set "CUR="
for /f "tokens=2,*" %%A in ('reg query "HKCU\Software\Classes\%~1" /ve 2^>nul ^| find /i "REG_SZ"') do set "CUR=%%B"
if /i "%CUR%"=="%PROGID%" (
  reg delete "HKCU\Software\Classes\%~1" /f >nul 2>nul
  echo   %~1 ^(this user^) removed.
) else (
  if defined CUR echo   %~1 is now "%CUR%", not ours -- left alone.
)
exit /b 0

:regfail
echo.
echo A registry write failed.  Nothing further was attempted; run
echo 4kfract_3mf_assoc.bat /uninstall to clear anything partial.
echo.
pause
exit /b 2

:adminfail
echo.
echo assoc/ftype failed.  These write HKLM and need an elevated prompt:
echo right-click 4kfract_3mf_assoc.bat and choose "Run as administrator",
echo or leave off /admin to register for this user only.
echo.
pause
exit /b 2

:usage
echo 4kfract_3mf_assoc.bat            register .3mf for this user (no admin)
echo 4kfract_3mf_assoc.bat /also      .3mf and .ply .glb .gltf .usda too
echo 4kfract_3mf_assoc.bat /admin     register for all users (admin)
echo 4kfract_3mf_assoc.bat /uninstall remove what this script added
echo.
echo Opens the model in 4kfract's 3D viewport (--view-3d).  Nothing is
echo rendered and no fractal is computed: it shows a model that already
echo exists, 4kfract's own exports included.
endlocal
exit /b 0
