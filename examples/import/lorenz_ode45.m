% Lorenz attractor with ode45 and a function file (lorenz_rhs.m beside it)
sigma = 10; rho = 28; beta = 8/3;
tspan = [0 100];
y0 = [1; 1; 1];
opts = odeset('RelTol', 1e-8);
[t, y] = ode45(@(t, y) lorenz_rhs(t, y, sigma, rho, beta), tspan, y0, opts);
figure; plot3(y(:,1), y(:,2), y(:,3)); grid on
title('Lorenz attractor')
