%% Iterated maps, written the usual MATLAB ways

% --- Henon map, indexed form
a = 1.4; b = 0.3;
N = 100000;
x = zeros(1, N); y = zeros(1, N);
x(1) = 0.1; y(1) = 0.1;
for n = 1:N-1
    x(n+1) = 1 - a*x(n)^2 + y(n);
    y(n+1) = b*x(n);
end
plot(x, y, '.', 'MarkerSize', 1)

% --- Peter de Jong map, scalar form with temporaries
pa = 1.4; pb = -2.3; pc = 2.4; pd = -2.1;
u = 0; v = 0;
U = zeros(1, 200000); V = U;
for k = 1:200000
    un = sin(pa*v) - cos(pb*u);
    vn = sin(pc*u) - cos(pd*v);
    u = un; v = vn;
    U(k) = u; V(k) = v;
end

% --- Thomas' cyclically symmetric attractor by Euler steps
bt = 0.208186; dt = 0.01;
X = 0.1; Y = 0; Z = 0;
for k = 1:200000
    X = X + dt*(sin(Y) - bt*X);
    Y = Y + dt*(sin(Z) - bt*Y);
    Z = Z + dt*(sin(X) - bt*Z);
end

% --- logistic map
r = 3.8;
p = 0.2;
for k = 1:500
    p = r*p*(1 - p);
end
