(* A collection of models, one per kind sci.lua can draw.
   luajit sci.lua --import examples/import/models.wl --import-list   lists them. *)

(* 1. forced Duffing oscillator: second order, depends on time *)
duffing = NDSolve[{
    x''[t] + delta x'[t] - x[t] + x[t]^3 == gamma Cos[omega t],
    x[0] == 0.1, x'[0] == 0},
  x, {t, 0, 2000}] /. {delta -> 0.25, gamma -> 0.3, omega -> 1.0};

(* 2. Henon map as a recurrence *)
henon = RecurrenceTable[{
    x[n + 1] == 1 - a x[n]^2 + y[n],
    y[n + 1] == b x[n],
    x[1] == 0.1, y[1] == 0.1},
  {x, y}, {n, 1, 200000}] /. {a -> 1.4, b -> 0.3};

(* 3. Clifford attractor with NestList on a pair *)
clifford[{x_, y_}] := {Sin[ca y] + cc Cos[ca x], Sin[cb x] + cd Cos[cb y]};
With[{ca = -1.4, cb = 1.6, cc = 1.0, cd = 0.7},
  cloud = NestList[clifford, {0.1, 0.1}, 300000]];

(* 4. logistic map, swept by r *)
r = 3.7;
logistic = NestList[r # (1 - #) &, 0.2, 500];

(* 5. a rose curve and a Lissajous figure *)
rose = PolarPlot[Cos[k \[Theta]], {\[Theta], 0, 8 Pi}] /. k -> 7/4;
liss = ParametricPlot[{Sin[3 t + Pi/2], Sin[4 t]}, {t, 0, 2 Pi}];

(* 6. a height field *)
ripple = Plot3D[Sin[x^2 + y^2]/(1 + x^2 + y^2), {x, -3, 3}, {y, -3, 3}];

(* 7. domain colouring of a rational function *)
rat = ComplexPlot[(z^3 - 1)/(z^2 + I), {z, -2 - 2 I, 2 + 2 I}];

(* 8. Newton's method for z^3 - 1 *)
newton = FixedPoint[# - (#^3 - 1)/(3 #^2) &, 0.5 + 0.5 I, 40];

(* 9. a quadratic Julia set *)
julia = JuliaSetPlot[-0.8 + 0.156 I, MaxIterations -> 300];
