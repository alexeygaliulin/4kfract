setlocal
set frctsrc=c:\dev\source\
if exist cgi-bin\4kfract.lua set frctsrc=cgi-bin\
set path=%path%;c:\dev\server;c:\dev\4kfract;c:\dev\luajit
set kfract=4kfract.lua
if exist cgi-bin\4kfract_loader.ljbc set frctsrc=cgi-bin\
if exist cgi-bin\4kfract_loader.ljbc set kfract=4kfract_loader.ljbc
set xaosxpf=xaos\
if exist C:\util\XaoS-4.3.6\examples\ set xaosxpf=C:\util\XaoS-4.3.6\examples\
if not "%2" == "" if not "%2" == "antialias" if not "%2" == "x3d" set xaosxpf=%2\
if "%2" == "antialias" set antialias=-antialias:2
if "%3" == "antialias" set antialias=-antialias:2
if "%2" == "x3d" set x3d=--xaos-3d-palette
if "%3" == "x3d" set x3d=--xaos-3d-palette
if not "%3" == "antialias" if not "%3" == "x3d" set p3=%3
if not "%3" == "c3" luajit %frctsrc%%kfract% --julia --no-auto-denoise --jpeg-encoder C:\util\MP4Tools\bin\ffmpeg.exe %p3% --shade-bail:40 --vary --raytrace --raytrace-ambient:0.4 --raytrace-diffuse:1 --raytrace-bright:0.6 --raytrace-shadows --raytrace-gpu -raytrace-shell:0.1 --iso -iso-angle:25 -iso-fold-thresh:42 -iso-scale:0.5 -raytrace-rotate-y:115 -raytrace-rotate-z:25 -raytrace-rotate-x:105 --iso-keep-flat -xpf-import:%xaosxpf%%1 %4 %5 %6 %7 %8 %9 %antialias% %x3d%
if "%3" == "c3" luajit %frctsrc%%kfract% --julia --no-auto-denoise --jpeg-encoder C:\util\MP4Tools\bin\ffmpeg.exe --shade-bail:40 --vary --raytrace --raytrace-ambient:0.4 --raytrace-diffuse:1 --raytrace-bright:0.6 --raytrace-shadows --raytrace-gpu -raytrace-shell:0.1 --iso -iso-angle:25 -iso-fold-thresh:42 -iso-scale:0.5 -raytrace-rotate-y:115 -raytrace-rotate-z:25 -raytrace-rotate-x:105 --iso-keep-flat --complex3d -3rdAxisFunc:sin(x*y) -xpf-import:%xaosxpf%%1 --3rd-axis-rel %4 %5 %6 %7 %8 %9 %antialias% %x3d%
endlocal
