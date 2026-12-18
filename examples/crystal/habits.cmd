@echo off
rem habits.cmd -- u856 (P-10843): the equilibrium-shape habits of --gen wulff
rem as 3D DE objects with the SAME point group, through the qjulia KIFS fold
rem families.  tetra carries C3v (the N=3 habit), cube carries C4v (N=4);
rem a 6-fold prism has no exact KIFS family and is deliberately absent.
rem Run from anywhere; images land beside the script.
setlocal
set HERE=%~dp0
set ROOT=%HERE%..\..
set LJ=luajit

echo === the 2D exact habits (sci) ===
%LJ% "%ROOT%\sci.lua" --gen wulff --gen-a 0.10 --gen-b 3 --out "%HERE%habit_n3" %*
%LJ% "%ROOT%\sci.lua" --gen wulff --gen-a 0.10 --gen-b 4 --out "%HERE%habit_n4" %*

echo === the same point groups as 3D DE crystals (qjulia KIFS) ===
%LJ% "%ROOT%\4kfract.lua" --qjulia --qformula kifs --kifs-fold tetra --kifs-scale 2 --qde fragm --output "%HERE%habit_n3_3d.jpg" -width:900 -height:900 %*
%LJ% "%ROOT%\4kfract.lua" --qjulia --qformula kifs --kifs-fold cube --kifs-scale 2 --qde fragm --output "%HERE%habit_n4_3d.jpg" -width:900 -height:900 %*
endlocal
