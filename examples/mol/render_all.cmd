@echo off
rem render_all.cmd -- u592: render every molecule file in this folder.
rem Run from anywhere; files land beside the script as <name>_mol.jpg.
rem     examples\mol\render_all.cmd [extra sci.lua flags, e.g. --res 1200x900]
setlocal
set HERE=%~dp0
set ROOT=%HERE%..\..
for %%F in ("%HERE%*.sdf" "%HERE%*.mol" "%HERE%*.xyz") do (
  echo === %%~nxF ===
  luajit "%ROOT%\sci.lua" --gen molecule --name "%%~fF" --out "%HERE%%%~nF" %*
)
endlocal
