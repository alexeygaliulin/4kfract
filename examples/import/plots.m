%% Curves, surfaces and complex functions as MATLAB plots

% a hypotrochoid over a sampled parameter
R = 5; r = 3; d = 5;
t = linspace(0, 6*pi, 4000);
x = (R - r)*cos(t) + d*cos((R - r)/r*t);
y = (R - r)*sin(t) - d*sin((R - r)/r*t);
plot(x, y)

% a butterfly curve with fplot
fplot(@(s) sin(s).*(exp(cos(s)) - 2*cos(4*s) - sin(s/12).^5), ...
      @(s) cos(s).*(exp(cos(s)) - 2*cos(4*s) - sin(s/12).^5), [0 12*pi])

% a polar rose
th = 0:0.01:2*pi;
polarplot(th, sin(5*th))

% a height field on a meshgrid
[X, Y] = meshgrid(linspace(-2, 2, 200), linspace(-2, 2, 200));
Z = X .* exp(-X.^2 - Y.^2);
surf(X, Y, Z); shading interp

% phase of a complex function on the same kind of grid
[U, V] = meshgrid(-2:0.01:2, -2:0.01:2);
W = (U + 1i*V).^3 - 1;
imagesc(angle(W)); axis xy
