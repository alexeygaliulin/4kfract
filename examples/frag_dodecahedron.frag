#info 4kfract u778: A dodecahedral Kaleidoscopic IFS -- Mandelbulber's examples/dodecahedron.fract as a --frag fragment
#info The Kaleidoscopic IFS (Mandelbulber formula 10) written out: absolute-value folds,
#info then a fold about each declared plane, then a scale about an offset.  The DE is the
#info analytic linear one -- the running derivative is just scale^n -- which is what
#info Mandelbulber's analyticFunctionIFS does for this formula.
#info
#info THE FOLD UNIFORMS ARE NAMED AS MANDELBULBER NAMES THEM, and that is deliberate:
#info mbsym.lua reads a scene's symmetry group from exactly these names, so
#info --display-3d-model frame finds the same group here that it finds in the .fract.
#info See MS.from_frag.  Changing a direction changes the object AND the group it reports.
#define providesInit
#include "MathUtils.frag"
#include "DE-Raytracer.frag"

#group IFS
// u778: THIS SAYS THE DE BELOW IS THE KALEIDOSCOPIC IFS, which is what lets mbsym
// measure candidate symmetries with its own port of that map.  It is a claim, not a
// licence: orbitmodel checks the port against the render's own surface points before
// any op is used, so a fragment that declares this wrongly gets no group, not a wrong one.
uniform bool IFS_kaleidoscopic; checkbox[true]
uniform int Iterations; slider[1,24,250]
uniform float Bailout; slider[1,100,1000]
uniform bool IFS_abs_x; checkbox[true]
uniform bool IFS_abs_y; checkbox[true]
uniform bool IFS_abs_z; checkbox[true]
uniform float IFS_scale; slider[1,2.62,4]
uniform vec3 IFS_offset; slider[(-4,-4,-4),(1,1,1),(4,4,4)]
uniform bool IFS_enabled_0; checkbox[true]
uniform vec3 IFS_direction_0; slider[(-1,-1,-1),(0.808981,0.308771,-0.50021),(1,1,1)]
uniform bool IFS_enabled_1; checkbox[true]
uniform vec3 IFS_direction_1; slider[(-1,-1,-1),(-0.50021,0.808981,0.308771),(1,1,1)]
uniform bool IFS_enabled_2; checkbox[true]
uniform vec3 IFS_direction_2; slider[(-1,-1,-1),(0.308771,-0.50021,0.808981),(1,1,1)]

float DE(vec3 pos) {
    vec3 z = pos;
    float dr = 1.0;
    float r = length(z);
    int n = 0;
    for (int i = 0; i < Iterations; i++) {
        if (IFS_abs_x) z.x = abs(z.x);
        if (IFS_abs_y) z.y = abs(z.y);
        if (IFS_abs_z) z.z = abs(z.z);
        if (IFS_enabled_0) {
            float t0 = dot(z, normalize(IFS_direction_0));
            if (t0 < 0.0) z -= 2.0 * t0 * normalize(IFS_direction_0);
        }
        if (IFS_enabled_1) {
            float t1 = dot(z, normalize(IFS_direction_1));
            if (t1 < 0.0) z -= 2.0 * t1 * normalize(IFS_direction_1);
        }
        if (IFS_enabled_2) {
            float t2 = dot(z, normalize(IFS_direction_2));
            if (t2 < 0.0) z -= 2.0 * t2 * normalize(IFS_direction_2);
        }
        z = z * IFS_scale - IFS_offset * (IFS_scale - 1.0);
        dr *= IFS_scale;
        n = i + 1;
        r = length(z);
        if (i < 4) orbitTrap = min(orbitTrap, abs(vec4(z, r * r)));
        if (r > Bailout) break;
    }
    // the analytic linear DE: the derivative of a pure scaling is scale^n, and dr carries it
    return r / dr;
}

#preset Default
FOV = 0.5
Eye = 1.48602,-2.97203,0.990677
Target = 0,0,0
Up = -0.128,0.256,0.958
Detail = -2.6
FudgeFactor = 0.9
MaxRaySteps = 400
BaseColor = 1,1,1
OrbitStrength = 0.6
X = 0.9,0.6,0.5,0.7
Y = 0.9,0.8,0.4,0.5
Z = 0.6,0.7,1,0.5
R = 0.35,0.6,0.9,0.12
IFS_kaleidoscopic = true
Iterations = 24
Bailout = 100
IFS_scale = 2.62
IFS_offset = 1,1,1
IFS_direction_0 = 0.808981,0.308771,-0.50021
IFS_direction_1 = -0.50021,0.808981,0.308771
IFS_direction_2 = 0.308771,-0.50021,0.808981
#endpreset
