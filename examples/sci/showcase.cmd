@echo off
rem showcase.cmd -- u645: a curated run through the scientific generators,
rem one command per phenomenon, every command verified on the CPU rig.
rem Run from anywhere; images land beside the script.
rem     examples\sci\showcase.cmd [extra sci.lua flags, e.g. --res 1200x1200]
rem The grounding classes named in the echoes are defined in
rem docs/u643_formulas_and_phenomena.md.
setlocal
set HERE=%~dp0
set ROOT=%HERE%..\..
set SCI=luajit "%ROOT%\sci.lua"

echo === ODE attractors (MODEL: published dynamical systems) ===
%SCI% --gen attractor --name lorenz    --out "%HERE%lorenz"    %*
%SCI% --gen attractor --name rikitake  --out "%HERE%rikitake"  %*
%SCI% --gen attractor --name thomas    --out "%HERE%thomas"    %*
%SCI% --gen attractor --name halvorsen --out "%HERE%halvorsen" %*
%SCI% --gen attractor --name aizawa --gen-3d --out "%HERE%aizawa" %*

echo === Root-finder basins (MODEL: numerical analysis itself) ===
%SCI% --gen basin --gen-formula "(z-1)^2*(z+1)*(z^2+1)" --out "%HERE%basin_mult" %*
%SCI% --gen basin --gen-formula "32*z^6-48*z^4+18*z^2-1" --basin-method halley --out "%HERE%basin_cheb" %*

echo === The Hurst sweep (MODEL: the three roughness regimes) ===
%SCI% --gen surface --type fbm --hurst 0.3 --out "%HERE%fbm_h03" %*
%SCI% --gen surface --type fbm --hurst 0.5 --out "%HERE%fbm_h05" %*
%SCI% --gen surface --type fbm --hurst 0.8 --out "%HERE%fbm_h08" %*

echo === Forbidden symmetries (MODEL: quasicrystal interference) ===
%SCI% --gen quasicrystal --waves 5  --out "%HERE%quasi5"  %*
%SCI% --gen quasicrystal --waves 7  --out "%HERE%quasi7"  %*
%SCI% --gen quasicrystal --waves 12 --out "%HERE%quasi12" %*

echo === Plate modes and forced populations (MODEL) ===
%SCI% --gen chladni --plate-m 7 --plate-n 4 --out "%HERE%chladni74" %*
%SCI% --gen lyapunov --lyap-seq AAAAAABBBBBB --lyap-a 2.5:3.4 --lyap-b 3.4:4 --iters 400 --out "%HERE%jewel" %*

echo === Growth (MODEL: Runions space colonization + Murray's law) ===
%SCI% --gen venation --ven-domain leaf   --out "%HERE%ven_leaf"   %*
%SCI% --gen venation --ven-domain canopy --out "%HERE%ven_canopy" %*

echo === Arithmetic self-similarity (ANALOGUE; dimension self-checks in the log) ===
%SCI% --gen pascal --pascal-p 3 --pascal-rows 729 --out "%HERE%pascal3" %*
%SCI% --gen digit --digit-set vicsek --digit-depth 5 --out "%HERE%vicsek" %*
endlocal
