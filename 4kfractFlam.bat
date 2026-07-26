setlocal
set frctsrc=c:\dev\source\
if exist cgi-bin\4kfract.lua set frctsrc=cgi-bin\
set chaos_preset=fern
if not "%1" == "" set chaos_preset=%1
set flame_preset=swirl
if not "%2" == "" set flame_preset=%2
set loopn=500
if not "%3" == "" set loopn=%3
set path=%path%;c:\dev\server;c:\dev\4kfract;c:\dev\luajit
set kfract=4kfract.lua
if exist cgi-bin\4kfract_loader.ljbc set frctsrc=cgi-bin\
if exist cgi-bin\4kfract_loader.ljbc set kfract=4kfract_loader.ljbc
set outdir=.
if exist fractals set outdir=fractals
luajit.exe %frctsrc%%kfract% -outdir:%outdir% --flame -flame-var:%flame_preset% -chaos-preset:%chaos_preset% -chaos-cycles:10 -chaos-julia:0.3:loop:0.001 -loop:%loopn% -chaos-view:-1.205,0.566,-1.453,1.189 -chaos-quality:fast -chaos-zoom:1.1:loop:0.01 -palette:cn103 -chaos-gamma:2.7 -brightness:75 -resume
endlocal
