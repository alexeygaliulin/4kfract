#info 4kfract u547: a small 2D FragM-style fragment for --frag (written for 4kfract)
#info color(vec2) is evaluated per pixel at Center / Zoom; 4kfract's built-in 2D.frag stand-in
#info supplies the camera when FragM's Examples folder is absent.
#include "2D.frag"
#group Julia
uniform int Iterations; slider[10,200,2000]
uniform vec2 C; slider[(-2,-2),(-0.8,0.156),(2,2)]
uniform bool Julia; checkbox[true]
uniform float Bailout; slider[2,64,1000]
uniform vec3 Phase; slider[(0,0,0),(0.0,0.6,1.0),(6.3,6.3,6.3)]
uniform float Freq; slider[0.01,0.35,2]

vec2 cmul(vec2 a, vec2 b) { return vec2(a.x*b.x - a.y*b.y, a.x*b.y + a.y*b.x); }

vec3 color(vec2 p) {
    vec2 z = Julia ? p : vec2(0.0);
    vec2 c = Julia ? C : p;
    int i = 0;
    for (i = 0; i < Iterations; i++) {
        z = cmul(z, z) + c;
        if (dot(z, z) > Bailout*Bailout) break;
    }
    if (i >= Iterations) return vec3(0.0);
    // smooth escape count
    float s = float(i) + 1.0 - log2(log2(dot(z, z))*0.5);
    return 0.5 + 0.5*cos(Freq*s + Phase);
}

#preset Default
Center = 0,0
Zoom = 0.6
AntiAlias = 2
Iterations = 300
C = -0.8,0.156
Julia = true
#endpreset

#preset Mandelbrot
Center = -0.6,0
Zoom = 0.55
AntiAlias = 2
Julia = false
Iterations = 400
#endpreset

#preset Seahorse
Center = -0.7445,0.1325
Zoom = 60
AntiAlias = 2
Julia = false
Iterations = 800
Freq = 0.12
#endpreset
