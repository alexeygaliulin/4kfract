@echo off
rem ==========================================================================
rem 4kfractview.bat -- open a 3D MODEL FILE in 4kfract's viewport.
rem
rem     4kfractview.bat model.3mf          show it
rem     4kfractview.bat model.3mf 800000   show it, with a higher triangle cap
rem     4kfractview.bat --check model.3mf  print what it would run, run nothing
rem
rem This is the counterpart of 4kfractlaunch.bat for the OTHER thing 4kfract
rem can be handed: not an .arg file describing a render, but a model to look
rem at.  --view-3d (u825, view3d.lua) reads .3mf, .glb, .gltf, .usda and .ply
rem and puts it in the 3D window; nothing is rendered and no fractal is
rem computed, so it opens in about as long as the file takes to read.
rem
rem It is what 4kfract_3mf_assoc.bat registers, and the reason it exists as
rem its own file rather than as a registry string: the command has to resolve
rem luajit, find 4kfract.lua in either layout, and move to the installation
rem root first.  Three things that belong in a file that can be read and
rem fixed, not in a REG_SZ.
rem
rem THE LAYOUT, as in 4kfractlaunch.bat (u700): this file lives in the ROOT of
rem the installation beside 4kfractui.bat; the .lua scripts live in cgi-bin in
rem an installation and at the top of the development tree, so both are looked
rem in and cgi-bin wins.
rem ==========================================================================
setlocal EnableExtensions
set "HERE=%~dp0"
set "CHECK="
if /i "%~1"=="--check" (
  set "CHECK=1"
  shift
)
if /i "%~1"=="/?"     goto :usage
if /i "%~1"=="--help" goto :usage
if "%~1"==""          goto :usage

set "MAIN=%HERE%4kfract.lua"
if exist "%HERE%cgi-bin\4kfract.lua" set "MAIN=%HERE%cgi-bin\4kfract.lua"
if not exist "%MAIN%" (
  echo.
  echo 4kfract.lua was not found in "%HERE%cgi-bin", nor next to this batch
  echo file.  This .bat belongs in the installation ROOT -- the folder above
  echo cgi-bin, with 4kfractui.bat -- or beside 4kfract.lua in the development
  echo tree.
  echo.
  pause
  exit /b 2
)

rem The model path is resolved BEFORE the cd, for the same reason the .arg
rem launcher resolves its argument first: Explorer hands over whatever the
rem user double-clicked, which is usually relative to somewhere else
rem entirely, and `cd' to the installation root would change what it means.
set "MODEL=%~f1"
if not exist "%MODEL%" (
  echo.
  echo Not found: "%~1"
  echo.
  pause
  exit /b 2
)

set "MAXARG="
if not "%~2"=="" set "MAXARG=--view-3d-max %~2"

rem u808: the full path, not a bare `luajit.exe'.  A file association runs
rem with Explorer's environment, which need not have luajit on its PATH --
rem the whole reason the .arg association did not work.
call "%HERE%4kfract_findluajit.bat" /quiet
if not defined LUAJIT (
  echo.
  echo luajit.exe was not found.  Run "%HERE%4kfract_findluajit.bat" on its
  echo own to see where it looked, or put luajit.exe beside this file.
  echo.
  pause
  exit /b 3
)

if defined CHECK (
  echo "%LUAJIT%" "%MAIN%" --view-3d "%MODEL%" %MAXARG%
  echo working directory: "%HERE%"
  exit /b 0
)

cd /d "%HERE%"
"%LUAJIT%" "%MAIN%" --view-3d "%MODEL%" %MAXARG%
rem A non-zero exit means 4kfract printed a reason -- an unreadable file, a
rem format it does not know, no OpenGL.  Hold the console so it can be read
rem rather than flashing past, which is the whole failure mode a double-click
rem is prone to.
if errorlevel 1 pause
endlocal
exit /b 0

:usage
echo 4kfractview.bat FILE          open a 3D model in the 4kfract viewport
echo 4kfractview.bat FILE N        the same, with a cap of N triangles
echo 4kfractview.bat --check FILE  print the command, run nothing
echo.
echo FILE is .3mf, .glb, .gltf, .usda or .ply.  Nothing is rendered: this
echo only shows a model that already exists -- 4kfract's own exports
echo ^(--export-3d, --frag-model, --flame-frag-export^) among them.
endlocal
exit /b 0
