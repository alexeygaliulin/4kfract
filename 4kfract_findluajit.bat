@echo off
rem ==========================================================================
rem 4kfract_findluajit.bat -- work out WHERE luajit.exe is, once, so that
rem every other .bat here can stop hoping it is on the PATH.
rem
rem     call 4kfract_findluajit.bat          find it, set LUAJIT / LUAJITDIR
rem     call 4kfract_findluajit.bat /quiet   the same, without the report
rem     call 4kfract_findluajit.bat /path    find it AND put LUAJITDIR on the
rem                                          user's PATH (HKCU\Environment)
rem     4kfract_findluajit.bat /?            this text
rem
rem WHY THIS EXISTS (u808, her report).  4kfractlaunch.bat ran a bare
rem `luajit.exe', which works from a console whose PATH has it and fails from
rem a FILE ASSOCIATION, because Explorer starts the verb's command with the
rem environment it has, not the one she set up in a shell.  The association
rem then dies with "'luajit.exe' is not recognized", or worse, silently, and
rem the double-click looks like it did nothing.
rem
rem So: resolve the full path here and let the caller use "%LUAJIT%".  That
rem is the part that actually fixes the association, and it needs no registry
rem write and no sign-out.  /path additionally puts the folder on the user's
rem PATH, which is what makes a bare `luajit' work in HER OWN shells and in
rem flamehunt.bat / shaderhunt.bat, which both want it on the PATH; it takes
rem effect in NEW processes.
rem
rem THE SEARCH ORDER is hers, fixed, first hit wins, and the script says
rem which one it took:
rem     1.  luajit.exe beside this file          (a packaged installation)
rem     2.  .\luajit\luajit.exe
rem     3.  ..\luajit\luajit.exe                 (c:\dev\luajit beside
rem                                               c:\dev\4k_fract)
rem     4.  %LUAJIT_HOME%\luajit.exe             (if she has set one)
rem     5.  c:\dev\luajit\luajit.exe             (her development tree)
rem     6.  whatever `where luajit.exe' finds    (the PATH, last)
rem
rem Sets, on success:   LUAJIT     the full path to luajit.exe
rem                     LUAJITDIR  the folder it is in
rem Exit code 0 found, 3 not found.  The variables are set in the CALLER's
rem environment on purpose -- this file is meant to be `call'ed.
rem ==========================================================================
setlocal EnableExtensions EnableDelayedExpansion
set "HERE=%~dp0"
set "QUIET="
set "DOPATH="
if /i "%~1"=="/quiet" set "QUIET=1"
if /i "%~1"=="/path"  set "DOPATH=1"
if /i "%~2"=="/quiet" set "QUIET=1"
if /i "%~2"=="/path"  set "DOPATH=1"
if /i "%~1"=="/?"     goto :usage
if /i "%~1"=="--help" goto :usage

set "FOUND="
set "HOW="

call :try "%HERE%luajit.exe"                   "beside this file"
if not defined FOUND call :try "%HERE%luajit\luajit.exe"     "in .\luajit"
if not defined FOUND call :try "%HERE%..\luajit\luajit.exe"  "in ..\luajit"
if not defined FOUND if defined LUAJIT_HOME call :try "%LUAJIT_HOME%\luajit.exe" "in %%LUAJIT_HOME%%"
if not defined FOUND call :try "c:\dev\luajit\luajit.exe"    "in c:\dev\luajit"
if not defined FOUND (
  for /f "delims=" %%P in ('where luajit.exe 2^>nul') do (
    if not defined FOUND call :try "%%~fP" "on the PATH"
  )
)

if not defined FOUND goto :notfound

for %%D in ("%FOUND%") do set "DIR=%%~dpD"
rem strip the trailing backslash, so the PATH entry looks like everyone else's
if "%DIR:~-1%"=="\" set "DIR=%DIR:~0,-1%"

if not defined QUIET (
  echo   luajit : "%FOUND%"  ^(%HOW%^)
)

if defined DOPATH call :addpath

endlocal & set "LUAJIT=%FOUND%" & set "LUAJITDIR=%DIR%"
exit /b 0


rem ---------------------------------------------------------------- :try ---
rem One candidate.  It must EXIST and it must RUN: a 32-bit stub, a zero-byte
rem placeholder or a name that happens to match are all things that pass
rem `if exist' and then fail at the moment it matters, which is inside a
rem double-click where nobody sees the error.
:try
if not exist "%~1" exit /b 1
"%~1" -v >nul 2>nul
if errorlevel 1 (
  if not defined QUIET echo   skipped "%~1" -- it is there but will not run
  exit /b 1
)
set "FOUND=%~f1"
set "HOW=%~2"
exit /b 0


rem ------------------------------------------------------------- :addpath ---
rem Append DIR to the USER's PATH (HKCU\Environment), not the machine's: no
rem elevation, and it is hers to undo.
rem
rem NOT `setx': setx truncates the value at 1024 characters without a word,
rem and a PATH is routinely longer than that.  Losing someone's PATH to save
rem a line of script is not a trade worth making.  reg add writes the whole
rem value, and the ORIGINAL TYPE is kept -- rewriting a REG_EXPAND_SZ PATH as
rem REG_SZ would freeze every %VAR% already in it.
:addpath
set "UPATH="
set "UTYPE=REG_EXPAND_SZ"
rem `find /i "REG_"', not "Path": the VALUE of a PATH contains the word
rem path all over it, and matching on that picks up the wrong line.
for /f "tokens=2,*" %%A in ('reg query "HKCU\Environment" /v Path 2^>nul ^| find /i "REG_"') do (
  set "UTYPE=%%A"
  set "UPATH=%%B"
)
if not defined UPATH (
  rem No user PATH at all yet.  That is normal on a fresh profile; the
  rem machine PATH is a separate value and is left alone.
  set "UPATH="
)
echo ;!UPATH!; | find /i ";%DIR%;" >nul
if not errorlevel 1 (
  echo   PATH   : already has "%DIR%" -- left alone.
  exit /b 0
)
if defined UPATH (set "NEWPATH=!UPATH!;%DIR%") else (set "NEWPATH=%DIR%")
reg add "HKCU\Environment" /v Path /t !UTYPE! /d "!NEWPATH!" /f >nul
if errorlevel 1 (
  echo   PATH   : could not be written -- the association still works, because
  echo            the launcher uses the full path above.
  exit /b 1
)
echo   PATH   : "%DIR%" added to your user PATH ^(!UTYPE!^).
rem Tell the shell that the environment changed, so a new Explorer window or
rem console picks it up without signing out.  Harmless where PowerShell is
rem missing; the value is written either way.
powershell -NoProfile -Command ^
 "Add-Type -Namespace W -Name N -MemberDefinition '[DllImport(\"user32.dll\",SetLastError=true,CharSet=CharSet.Auto)]public static extern System.IntPtr SendMessageTimeout(System.IntPtr hWnd,uint Msg,System.IntPtr wParam,string lParam,uint fuFlags,uint uTimeout,out System.UIntPtr lpdwResult);' -ErrorAction SilentlyContinue; $r=[System.UIntPtr]::Zero; [void][W.N]::SendMessageTimeout([System.IntPtr]0xffff,0x1A,[System.IntPtr]::Zero,'Environment',2,3000,[ref]$r)" >nul 2>nul
if errorlevel 1 (
  echo            Programs already running keep the old PATH; new ones get it.
) else (
  echo            Broadcast to the shell; programs started from now on see it.
)
exit /b 0


:notfound
echo.
echo luajit.exe was not found.  Looked, in order:
echo     "%HERE%luajit.exe"
echo     "%HERE%luajit\luajit.exe"
echo     "%HERE%..\luajit\luajit.exe"
if defined LUAJIT_HOME echo     "%LUAJIT_HOME%\luajit.exe"
echo     "c:\dev\luajit\luajit.exe"
echo     anywhere on the PATH ^(`where luajit.exe'^)
echo.
echo Put luajit.exe in one of those, or set LUAJIT_HOME to the folder that
echo holds it, and run this again.
echo.
endlocal & set "LUAJIT=" & set "LUAJITDIR="
exit /b 3


:usage
echo 4kfract_findluajit.bat          find luajit.exe, set LUAJIT / LUAJITDIR
echo 4kfract_findluajit.bat /quiet   the same, without the report
echo 4kfract_findluajit.bat /path    also add its folder to the user PATH
endlocal
exit /b 0
