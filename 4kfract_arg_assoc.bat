@echo off
rem ==========================================================================
rem 4kfract_arg_assoc.bat -- register the .arg extension to the 4kfract
rem launcher, so double-clicking an .arg file opens it there.
rem
rem     4kfract_arg_assoc.bat             register for THIS user (no admin)
rem     4kfract_arg_assoc.bat /admin      register for all users (needs admin)
rem     4kfract_arg_assoc.bat /uninstall  remove what this script added
rem
rem u697.  Per-user by default and on purpose: HKCU\Software\Classes needs no
rem elevation, applies at once, and is removable by the same script.  /admin
rem uses assoc and ftype, which write HKLM and therefore need an elevated
rem prompt ("Run as administrator").
rem
rem Two verbs are registered: Open (the launcher window, with the file
rem loaded) and "Render now with 4kfract" (renders it straight away, no
rem window).  Both go through 4kfractlaunch.bat, so there is one place to
rem change if luajit moves -- and because that .bat is what sets the working
rem directory to the installation root, which every shipped .arg file is
rem written for (u700).
rem
rem THE LAYOUT (u700, her correction): this script and 4kfractlaunch.bat live
rem in the ROOT of the installation, beside 4kfractui.bat -- not in cgi-bin,
rem which holds the .lua scripts.
rem
rem u808: AND LUAJIT IS FOUND BEFORE ANYTHING IS REGISTERED.  An association
rem that points at a launcher that cannot start luajit is worse than no
rem association at all: the double-click opens a console that prints
rem "'luajit.exe' is not recognized" and closes before it can be read.  So
rem 4kfract_findluajit.bat is called FIRST, the full path is printed with
rem the registration summary, and registering is refused outright if it is
rem not found.  It is also called with /path, which adds luajit's folder to
rem the user PATH (HKCU\Environment -- no elevation, and hers to undo).  That
rem is not what fixes the association -- the launcher uses the full path --
rem but it is what makes a bare `luajit' work in her own shells and in
rem flamehunt.bat / shaderhunt.bat, which both ask for it on the PATH.
rem ==========================================================================
echo on
setlocal EnableExtensions
set "HERE=%~dp0"
set "BAT=%HERE%4kfractlaunch.bat"
set "PROGID=4kfract.ArgFile"
set "MODE=user"
if /i "%~1"=="/admin" set "MODE=admin"
if /i "%~1"=="/uninstall" set "MODE=uninstall"
if /i "%~1"=="/?" goto :usage
if /i "%~1"=="--help" goto :usage

if not exist "%BAT%" (
  echo.
  echo 4kfractlaunch.bat was not found at "%BAT%".
  echo Keep both batch files together in the installation ROOT -- the folder
  echo above cgi-bin, beside 4kfractui.bat -- not in cgi-bin itself.
  echo.
  pause
  exit /b 2
)

if "%MODE%"=="uninstall" goto :uninstall

rem u808: BEFORE anything is written, find the interpreter the launcher
rem will need.  Registering a verb that cannot run is the failure she
rem reported, and it is silent, so it is refused here instead.
if not exist "%HERE%4kfract_findluajit.bat" (
  echo.
  echo 4kfract_findluajit.bat was not found at "%HERE%".
  echo It ships beside this file and 4kfractlaunch.bat, in the installation
  echo ROOT.  Keep the three together.
  echo.
  pause
  exit /b 2
)

echo.
echo This will make Windows open .arg files with the 4kfract launcher.
echo.
echo   launcher : "%BAT%"
call "%HERE%4kfract_findluajit.bat" /quiet
if not defined LUAJIT (
  call "%HERE%4kfract_findluajit.bat"
  echo.
  echo NOTHING WAS REGISTERED.  An .arg association whose launcher cannot
  echo start luajit fails silently when you double-click a file, which is
  echo worse than having no association at all.
  echo.
  pause
  exit /b 3
)
echo   luajit   : "%LUAJIT%"
if "%MODE%"=="user"  echo   scope    : this user only (HKCU\Software\Classes, no admin needed)
if "%MODE%"=="admin" echo   scope    : ALL users (assoc + ftype; needs an elevated prompt)
echo.
echo What .arg is associated with at the moment:
reg query "HKCU\Software\Classes\.arg" /ve 2>nul | find /i "REG_" || echo   (nothing for this user)
assoc .arg 2>nul || echo   (nothing machine-wide)
echo.
set /p "YN=Register .arg to the 4kfract launcher now?  [y/N] "
if /i not "%YN%"=="y" (
  echo Nothing was changed.
  exit /b 1
)

rem u808: she has said yes, so do the PATH entry now -- it is a change to
rem her environment and belongs behind the same confirmation as the
rem registry writes below, not before it.  /path is idempotent: a folder
rem already on the PATH is left alone and says so.
call "%HERE%4kfract_findluajit.bat" /path

if "%MODE%"=="admin" goto :admin

rem -- per user -------------------------------------------------------------
reg add "HKCU\Software\Classes\.arg" /ve /t REG_SZ /d "%PROGID%" /f >nul || goto :regfail
reg add "HKCU\Software\Classes\%PROGID%" /ve /t REG_SZ /d "4kfract arguments file" /f >nul || goto :regfail
reg add "HKCU\Software\Classes\%PROGID%\shell\open" /ve /t REG_SZ /d "&Open with the 4kfract launcher" /f >nul || goto :regfail
reg add "HKCU\Software\Classes\%PROGID%\shell\open\command" /ve /t REG_SZ /d "\"%BAT%\" \"%%1\"" /f >nul || goto :regfail
reg add "HKCU\Software\Classes\%PROGID%\shell\render" /ve /t REG_SZ /d "&Render now with 4kfract" /f >nul || goto :regfail
reg add "HKCU\Software\Classes\%PROGID%\shell\render\command" /ve /t REG_SZ /d "\"%BAT%\" --run \"%%1\"" /f >nul || goto :regfail
goto :done

rem -- all users ------------------------------------------------------------
:admin
assoc .arg=%PROGID% >nul || goto :adminfail
ftype %PROGID%="%BAT%" "%%1" >nul || goto :adminfail
goto :done

:done
rem Show what was actually stored.  The command value goes through two
rem levels of quoting -- cmd's and reg's -- so printing it back is the only
rem honest way to say it landed right.
echo.
echo Stored:
if "%MODE%"=="user" reg query "HKCU\Software\Classes\%PROGID%\shell\open\command" /ve
if "%MODE%"=="user" reg query "HKCU\Software\Classes\%PROGID%\shell\render\command" /ve
if "%MODE%"=="admin" ftype %PROGID%
rem Ask Explorer to re-read the association table.  Harmless if the tool is
rem not present; without it the new icon and verbs can take until the next
rem sign-in to appear.
if exist "%SystemRoot%\system32\ie4uinit.exe" "%SystemRoot%\system32\ie4uinit.exe" -show >nul 2>nul
echo.
echo Done.  Double-click an .arg file to open it in the launcher, or
echo right-click it for "Render now with 4kfract".
echo.
echo If double-clicking still opens something else, Windows is holding a
echo UserChoice for .arg that overrides this -- open Settings, Apps,
echo "Default apps", "Choose defaults by file type", and pick the launcher
echo for .arg once.  Windows protects that key with a per-user hash, so no
echo script can set it for you.
echo.
echo Undo at any time with:  4kfract_arg_assoc.bat /uninstall
echo.
pause
exit /b 0

:uninstall
echo.
echo Removing the .arg association this script created.
echo.
rem Only give the extension back if it is still pointing at us: another
rem program may have claimed it since, and taking its key away would be a
rem worse outcome than leaving ours behind.
for /f "tokens=2,*" %%A in ('reg query "HKCU\Software\Classes\.arg" /ve 2^>nul ^| find /i "REG_SZ"') do set "CUR=%%B"
if /i "%CUR%"=="%PROGID%" (
  reg delete "HKCU\Software\Classes\.arg" /f >nul 2>nul
  echo   .arg ^(this user^) removed.
) else (
  if defined CUR echo   .arg is now "%CUR%", not ours -- left alone.
)
reg delete "HKCU\Software\Classes\%PROGID%" /f >nul 2>nul
echo   %PROGID% removed.
assoc .arg 2>nul | find /i "%PROGID%" >nul && (
  echo   A machine-wide association is also present.  Remove it from an
  echo   elevated prompt with:   assoc .arg=   and   ftype %PROGID%=
)
if exist "%SystemRoot%\system32\ie4uinit.exe" "%SystemRoot%\system32\ie4uinit.exe" -show >nul 2>nul
echo.
pause
exit /b 0

:regfail
echo.
echo A registry write failed.  Nothing further was attempted; run
echo 4kfract_arg_assoc.bat /uninstall to clear anything partial.
echo.
pause
exit /b 2

:adminfail
echo.
echo assoc/ftype failed.  These write HKLM and need an elevated prompt:
echo right-click 4kfract_arg_assoc.bat and choose "Run as administrator",
echo or leave off /admin to register for this user only.
echo.
pause
exit /b 2

:usage
echo 4kfract_arg_assoc.bat            register .arg for this user (no admin)
echo 4kfract_arg_assoc.bat /admin     register .arg for all users (admin)
echo 4kfract_arg_assoc.bat /uninstall remove what this script added
echo.
echo Registering also puts luajit's folder on your user PATH; the .arg
echo association itself does not need it, because the launcher resolves
echo luajit's full path.  4kfract_findluajit.bat on its own just reports
echo where it found luajit.exe, and changes nothing.
exit /b 0
