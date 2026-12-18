@echo off
rem ==========================================================================
rem 4kfractlaunch.bat -- open the .arg launcher window.
rem
rem     4kfractlaunch.bat                      the window, empty
rem     4kfractlaunch.bat examples\flame3d.arg the window, on that file
rem     4kfractlaunch.bat --run FILE.arg       render it now, no window
rem     4kfractlaunch.bat --check FILE.arg     print what it would run
rem
rem THE LAYOUT, as she corrected it (u700): the .bat files live in the ROOT
rem of the installation, beside 4kfractui.bat, flamehunt.bat and
rem shaderhunt.bat -- never in cgi-bin.  The .lua scripts live in cgi-bin in
rem an installation and at the top of the development tree, which has no
rem cgi-bin at all, so both places are looked in and cgi-bin wins.
rem
rem AND WE RUN FROM THE ROOT.  %~dp0 is this file's own folder, which is the
rem root, and `cd /d' to it is not housekeeping: every shipped .arg file is
rem written for that working directory -- flame3d.arg carries
rem `-import-dir:flames -import-dir:examples' and `-outdir:.', the same way
rem 4kfractui.bat starts the server from the root with `--www .\'.  Started
rem from the folder Explorer hands a file association, flame3d.arg is
rem REFUSED ("--flame-import: cannot read loonie_knot.flame") and `-outdir:.'
rem would write the render wherever we happened to be.  The launcher moves
rem itself too; this is the belt to that braces, and it also covers
rem --no-chdir.
rem
rem u808: AND luajit.exe IS RESOLVED, NOT HOPED FOR.  This ran a bare
rem `luajit.exe' until u808 and so worked from a console and failed from
rem the .arg file association, because Explorer hands the verb its own
rem environment.  4kfract_findluajit.bat looks for it in a fixed order --
rem beside this file, .\luajit\, ..\luajit\, %LUAJIT_HOME%, c:\dev\luajit,
rem then the PATH -- and sets LUAJIT to the full path of the first one that
rem actually runs.
rem ==========================================================================
setlocal
set "HERE=%~dp0"
set "LAUNCH=%HERE%4kfract_launch.lua"
if exist "%HERE%cgi-bin\4kfract_launch.lua" set "LAUNCH=%HERE%cgi-bin\4kfract_launch.lua"
if not exist "%LAUNCH%" (
  echo.
  echo 4kfract_launch.lua was not found in "%HERE%cgi-bin", nor next to this
  echo batch file.  This .bat belongs in the installation ROOT -- the folder
  echo above cgi-bin, with 4kfractui.bat -- or beside 4kfract.lua in the
  echo development tree.
  echo.
  pause
  exit /b 2
)
rem The argument is passed on EXACTLY as given, before this cd takes effect
rem for it: the launcher resolves a relative path against the directory you
rem typed it in and only then moves, so `examples\flame3d.arg' means the
rem same thing from here as it does from anywhere else.
cd /d "%HERE%"
rem u808: NOT a bare `luajit.exe'.  Explorer runs a file association's
rem command with its OWN environment, so a luajit that is on the PATH in
rem her shell need not be on the PATH here -- which is exactly why the
rem .arg association appeared to do nothing.  The resolver finds it and
rem sets LUAJIT to the full path.
call "%HERE%4kfract_findluajit.bat" /quiet
if not defined LUAJIT (
  echo.
  echo luajit.exe was not found.  Run "%HERE%4kfract_findluajit.bat" on its
  echo own to see where it looked, or put luajit.exe beside this file.
  echo.
  pause
  exit /b 3
)
"%LUAJIT%" "%LAUNCH%" %*
rem A non-zero exit means the launcher printed a reason; hold the console so
rem it can be read rather than flashing past.
if errorlevel 1 pause
endlocal
