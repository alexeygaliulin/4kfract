setlocal
rem parameters : 1 - flame file name , 2 - flame directory , 3 - system drive / programs root ,
rem 4 - debug - for extra info / or pass additional parameter to 4kfract ,
rem 5 - nocpu - do not lunch cpu walkers / or pass extra argument parameter to the program ,
rem 6 -  / or another parameter for flame fractal
rem 7-9 - more argument parameters for renderer
set path=%path%;\dev\luajit\;%3\util\MP4Tools\bin\;c:\progra~1\MP4Tools\bin\;c:\progra~2\MP4Tools\bin\
set flamedir=\fract\flames\
if not "%2" == "" set flamedir=%2
set source=%3\dev\source\
if exist cgi-bin set source=cgi-bin\
if not "%JWildfire%" == "" goto JWildfire
if exist %3\progra~1\JWildfire\ set JWildfire=\progra~1\JWildfire\
if exist %3\progra~2\JWildfire\ set JWildfire=\progra~2\JWildfire\
if exist %3\util\JWildfire\ set JWildfire=\util\JWildfire\
if exist %3\util\JWildfire\850\ set JWildfire=\util\JWildfire\850\
if exist %3\util\JWildfire\9\ set JWildfire=\util\JWildfire\9\
:JWildfire
if exist C:\util\JWildfire\src\ set JWFSRC=C:\util\JWildfire\src\
if "%4" == "debug" set dbgopt=-chaos-debug-stats
if "%4" == "debug" set perfopt=-perf
if not "%4" == "debug" set addpar=%4
rem --chaos-color-stats
if not "%5" == "nocpu" set cpucl=--chaos-cpu-cl
if not "%5" == "nocpu" set extrapar=%5
if not "%6" == "composite" set composite=%6
if "%6" == "composite" set composite=-raytrace-composite
luajit %source%4kfract.lua -outdir:. -import-dir:%flamedir% -chaos-color-accum:exact -jpeg-encoder:ffmpeg.exe -jwf-home:%JWildfire% --flame-auto-port -flame-java-src:%JWFSRC% -flame-tone:jwf --chaos-alias-select -chaos-cwf-mathopt:1 -chaos-jwf-tm-cpu-budget:80 --chaos-3d --chaos-3d-persp %cpucl% -raytrace-solid -raytrace-solid-ao -flame-solid-render --raytrace-solid-camview -chaos-hybrid:0.7 --chaos-hybrid-opaque -chaos-quality:300 -chaos-progressive-fit -chaos-progressive-auto:0.23,1 -chaos-launch-timeout:90 -flame-solid-filter -raytrace-camview-maxrel:0.3 -raytrace-camview-median:0.3 -jwf-import:%1 --flame-solid-filter -flame-apo-rotate:matrix %composite% --display-3d %addpar% %extrapar% %7 %8 %9 %dbgopt% %perfopt%
endlocal
