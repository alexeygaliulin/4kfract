setlocal
if exist cgi-bin\4kfract.lua set frctsrc=cgi-bin\
if exist %1\4kfract.lua set frctsrc=%1\
set path=%path%;c:\dev\server;c:\dev\4kfract;c:\dev\luajit;%1;%1\..
if not exist %frctsrc%4kfract.lua set frctsrc=c:\dev\source\
if exist cgi-bin\4kfract_loader.ljbc set frctsrc=cgi-bin\
set kfract=4kfract.lua
if exist cgi-bin\4kfract_loader.ljbc set kfract=4kfract_loader.ljbc
set outdir=.
if exist fractals set outdir=fractals
if exist %2 set outdir=%2
luajit.exe %frctsrc%%kfract% -outdir:%outdir% --julia --vary -c:0.017,0.003 -cre-step:-0.0005 -cim-step:0.0005 -complex3d -3rdAxisFunc:"sin(x*y)" --display-3d --screenshot -display-detail:4 --display-autofit -display-autofit-thr:80 -display-bright:2.5 -iso-max-mb:2400 --smooth-layers -raytrace-despike:1 --no-auto-denoise --jpeg-encoder C:\util\MP4Tools\bin\ffmpeg.exe --shade-bail:40 --raytrace --raytrace-ambient:0.4 --raytrace-diffuse:1 --raytrace-bright:0.6 --raytrace-shadows --raytrace-gpu -raytrace-shell:0.1 --iso -iso-angle:25 -iso-fold-thresh:37 -iso-scale:0.3 -raytrace-rotate-y:115 -raytrace-rotate-z:25 -raytrace-rotate-x:105 --iso-keep-flat "z=fn4((fn3(1/(fn2(((c-fn1(z))^6)^4))))^5)" --random-fn -loop:400 --noinfinity -spir-view --stereo -spir-colors:78+90spectrum103+103_65 -iter:186 --raytrace-spir-relief --spir-window --iso-spir-relief
endlocal
