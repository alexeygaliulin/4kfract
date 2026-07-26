setlocal
if exist cgi-bin\4kfract.lua set frctsrc=cgi-bin\
set path=%path%;c:\dev\server;c:\dev\4kfract;c:\dev\luajit
if not exist %frctsrc%4kfract.lua set frctsrc=c:\dev\source\
set kfract=4kfract.lua
if exist cgi-bin\4kfract_loader.ljbc set frctsrc=cgi-bin\
if exist cgi-bin\4kfract_loader.ljbc set kfract=4kfract_loader.ljbc
set outdir=.
if exist fractals set outdir=fractals
luajit.exe %frctsrc%%kfract% -outdir:%outdir% -iter:256 --julia --vary -cre:0.013 -cim:0.003 -cycle:128 -palette:cn103 %1 -shade-bail:40 --fn-loop -loop:500 -random-fn --iso -iso-angle:15 --iso-fold-thresh:42 -iso-scale:0.20 -complex3d -3rdAxisFunc:"sin(x*y)" "z=atanh(cosh(fn2(1/fn1(z)^2)^0.5)^3)+c" --display-3d --screenshot -display-detail:4 --display-autofit -display-autofit-thr:80 -display-bright:2.5 -iso-max-mb:2400 -loop-step:0.72 -skip --raytrace --raytrace-autocenter -raytrace-autofit-margin:1.15 -raytrace-shell:0.1 -raytrace-rotate-y:115 -raytrace-rotate-z:20 --smooth-layers -raytrace-despike:1
endlocal
