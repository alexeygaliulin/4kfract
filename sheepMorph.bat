setlocal
set frctsrc=c:\dev\source\
if exist cgi-bin\4kfract.lua set frctsrc=cgi-bin\
set flame_dir=flames\
if not "%3" == "" set flame_dir=%3\
set loopn=500
if not "%2" == "" set loopn=%2
set path=%path%;c:\dev\4kfract;c:\dev\server;c:\dev\luajit;C:\util\MP4Tools\bin\
set kfract=4kfract.lua
if exist cgi-bin\4kfract_loader.ljbc set frctsrc=cgi-bin\
if exist cgi-bin\4kfract_loader.ljbc set kfract=4kfract_loader.ljbc
set outdir=.
if exist fractals set outdir=fractals
luajit.exe %frctsrc%%kfract% -outdir:%outdir% -import-dir:%flame_dir% -esheep-morph:%1 -loop:%loopn% -chaos-throttle:8 --perf -perf-label:morph -perf-log:perf_esheep.jsonl -chaos-color-accum:exact --flame-tone -esheep-morph-stagger:0.4 -skip --video-script -mp4 -video-brightness:0.05 -video-scale:1 %4 %5 %6 %7 %8 %9
endlocal
