% Burning ship fractal with explicit pixel loops and a while loop
xs = linspace(-2.2, 1.2, 400);
ys = linspace(-2.0, 1.0, 400);
maxit = 100;
img = zeros(numel(ys), numel(xs));
for i = 1:numel(xs)
    for j = 1:numel(ys)
        c = xs(i) + 1i*ys(j);
        z = 0;
        n = 0;
        while abs(z) <= 2 && n < maxit
            z = (abs(real(z)) + 1i*abs(imag(z)))^2 + c;
            n = n + 1;
        end
        img(j, i) = n;
    end
end
imagesc(xs, ys, img); axis xy
