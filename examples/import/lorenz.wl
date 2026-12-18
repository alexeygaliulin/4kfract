(* Lorenz system, the classic parameters *)
sigma = 10; rho = 28; beta = 8/3;
lorenz = {
  x'[t] == sigma (y[t] - x[t]),
  y'[t] == x[t] (rho - z[t]) - y[t],
  z'[t] == x[t] y[t] - beta z[t],
  x[0] == 1, y[0] == 1, z[0] == 1
};
sol = NDSolve[lorenz, {x, y, z}, {t, 0, 100}, MaxSteps -> Infinity];
ParametricPlot3D[Evaluate[{x[t], y[t], z[t]} /. sol], {t, 0, 100}, PlotPoints -> 5000]
