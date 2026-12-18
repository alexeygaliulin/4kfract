%% Escape-time sets and Newton's method, vectorised

% Mandelbrot set
[X, Y] = meshgrid(linspace(-2.2, 0.8, 600), linspace(-1.5, 1.5, 600));
C = X + 1i*Y;
Z = zeros(size(C));
M = zeros(size(C));
maxit = 200;
for k = 1:maxit
    Z = Z.^2 + C;
    M(abs(Z) > 2 & M == 0) = k;
end
imagesc(M)

% a Julia set of z^3 + c
c = 0.4 + 0.1i;
[Xj, Yj] = meshgrid(linspace(-1.5, 1.5, 600), linspace(-1.5, 1.5, 600));
Zj = Xj + 1i*Yj;
for k = 1:150
    Zj = Zj.^3 + c;
end
imagesc(abs(Zj) < 2)

% Newton's method for z^4 - 1
f  = @(z) z.^4 - 1;
df = @(z) 4*z.^3;
[Xn, Yn] = meshgrid(linspace(-1.5, 1.5, 600));
Zn = Xn + 1i*Yn;
for k = 1:40
    Zn = Zn - f(Zn)./df(Zn);
end
imagesc(angle(Zn))
