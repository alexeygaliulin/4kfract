#info 4kfract flamekifs: the flame "crystal_octa" as a Kaleidoscopic IFS -- 6 copies of 1/2, group O_h (order 48)
#info The flame's affine IFS written as folds: absolute values, a fold about each declared plane
#info (dot(z, n) < distance: z -= 2 (dot(z, n) - distance) n), then a scale about an offset.
#info The fold uniforms carry Mandelbulber's names, so mbsym reads the symmetry group from them
#info and --display-3d-model frame completes the model with it.
#info Measured against the flame's own IFS distance: 0 of 20000 points folded to a wrong piece,
#info largest distance difference 0.000935 at 5000 points (leaf 0.000977).
#info The frame: u = 1 * (attractor - (0, 0, 0)), seen through one of its own mirrors (the flame's view is a mirror image)
#info The colour is the flame's: the fold history names the xform of each level, blended as the chaos game does.
#define providesInit
#define providesColor
#include "MathUtils.frag"
#include "DE-Raytracer.frag"

#group IFS
uniform bool IFS_kaleidoscopic; checkbox[true]
uniform int Iterations; slider[1,24,250]
uniform float Bailout; slider[1,100,1000]
uniform bool IFS_abs_x; checkbox[true]
uniform bool IFS_abs_y; checkbox[true]
uniform bool IFS_abs_z; checkbox[true]
uniform float IFS_scale; slider[1,2,8]
uniform vec3 IFS_offset; slider[(-4,-4,-4),(1,0,0),(4,4,4)]
uniform bool IFS_enabled_0; checkbox[true]
uniform vec3 IFS_direction_0; slider[(-1,-1,-1),(0.7071067812,-0.7071067812,0),(1,1,1)]
uniform float IFS_distance_0; slider[-4,0,4]
uniform bool IFS_enabled_1; checkbox[true]
uniform vec3 IFS_direction_1; slider[(-1,-1,-1),(0.7071067812,0,-0.7071067812),(1,1,1)]
uniform float IFS_distance_1; slider[-4,0,4]

const float FK_R = 1.0;      // the attractor's radius about the origin
const int FK_NMAP = 6;
// the centre of each xform's piece, in the flame's xform order
const vec3 FK_CEN[6] = vec3[6](
    vec3(-0.5, 0.0, 0.0),
    vec3(0.5, 0.0, 0.0),
    vec3(0.0, 0.5, 0.0),
    vec3(0.0, -0.5, 0.0),
    vec3(0.0, 0.0, 0.5),
    vec3(0.0, 0.0, -0.5));
const float FK_CS[6] = float[6](0.0, 0.1, 0.2, 0.3, 0.4, 0.5);
const float FK_KEEP[6] = float[6](0.5, 0.5, 0.5, 0.5, 0.5, 0.5);
const int FK_NPAL = 32;
const vec3 FK_PAL[32] = vec3[32](
    vec3(0.4314, 0.0588, 0.1373),
    vec3(0.4519, 0.0627, 0.1451),
    vec3(0.4724, 0.0667, 0.1490),
    vec3(0.4929, 0.0706, 0.1569),
    vec3(0.5133, 0.0745, 0.1608),
    vec3(0.5333, 0.0784, 0.1686),
    vec3(0.5529, 0.0824, 0.1765),
    vec3(0.5725, 0.0863, 0.1804),
    vec3(0.5922, 0.0902, 0.1882),
    vec3(0.6119, 0.0941, 0.1961),
    vec3(0.6324, 0.0980, 0.2000),
    vec3(0.6529, 0.1020, 0.2078),
    vec3(0.6734, 0.1059, 0.2118),
    vec3(0.6941, 0.1096, 0.2196),
    vec3(0.7144, 0.1137, 0.2275),
    vec3(0.7349, 0.1152, 0.2314),
    vec3(0.7529, 0.1318, 0.2455),
    vec3(0.7680, 0.1602, 0.2700),
    vec3(0.7843, 0.1885, 0.2904),
    vec3(0.7972, 0.2157, 0.3149),
    vec3(0.8138, 0.2412, 0.3373),
    vec3(0.8275, 0.2696, 0.3598),
    vec3(0.8431, 0.2979, 0.3842),
    vec3(0.8588, 0.3262, 0.4047),
    vec3(0.8745, 0.3546, 0.4291),
    vec3(0.8888, 0.3829, 0.4510),
    vec3(0.9054, 0.4113, 0.4740),
    vec3(0.9180, 0.4392, 0.4980),
    vec3(0.9346, 0.4640, 0.5189),
    vec3(0.9490, 0.4923, 0.5433),
    vec3(0.9647, 0.5207, 0.5647),
    vec3(0.9804, 0.5490, 0.5882));

float DE(vec3 pos) {
    vec3 z = pos;
    float dr = 1.0;
    float r = length(z);
    for (int i = 0; i < Iterations; i++) {
        if (IFS_abs_x) z.x = abs(z.x);
        if (IFS_abs_y) z.y = abs(z.y);
        if (IFS_abs_z) z.z = abs(z.z);
        if (IFS_enabled_0) {
            vec3 n0 = normalize(IFS_direction_0);
            float t0 = dot(z, n0) - IFS_distance_0;
            if (t0 < 0.0) z -= 2.0 * t0 * n0;
        }
        if (IFS_enabled_1) {
            vec3 n1 = normalize(IFS_direction_1);
            float t1 = dot(z, n1) - IFS_distance_1;
            if (t1 < 0.0) z -= 2.0 * t1 * n1;
        }
        z = z * IFS_scale - IFS_offset * (IFS_scale - 1.0);
        dr *= IFS_scale;
        r = length(z);
        if (i < 4) orbitTrap = min(orbitTrap, abs(vec4(z, r * r)));
        if (r > Bailout) break;
    }
    // the linear DE: the derivative of a pure scaling is scale^n; the attractor lies within FK_R of the
    // origin, so (r - FK_R) / dr never oversteps
    return max(r - FK_R, 0.0) / dr;
}

vec3 baseColor(vec3 p, vec3 nrm) {
    vec3 z = p;
    vec3 hx = vec3(1.0, 0.0, 0.0);
    vec3 hy = vec3(0.0, 1.0, 0.0);
    vec3 hz = vec3(0.0, 0.0, 1.0);
    float ci = 0.0;
    float wt = 1.0;
    for (int lev = 0; lev < 8; lev++) {
        int ax = 0; int ay = 0; int az = 0;
        if (IFS_abs_x && z.x < 0.0) { z.x = -z.x; ax = 1; }
        if (IFS_abs_y && z.y < 0.0) { z.y = -z.y; ay = 1; }
        if (IFS_abs_z && z.z < 0.0) { z.z = -z.z; az = 1; }
        int m0 = 0;
        vec3 n0 = normalize(IFS_direction_0);
        if (IFS_enabled_0) {
            float t0 = dot(z, n0) - IFS_distance_0;
            if (t0 < 0.0) { z -= 2.0 * t0 * n0; m0 = 1; }
        }
        int m1 = 0;
        vec3 n1 = normalize(IFS_direction_1);
        if (IFS_enabled_1) {
            float t1 = dot(z, n1) - IFS_distance_1;
            if (t1 < 0.0) { z -= 2.0 * t1 * n1; m1 = 1; }
        }
        // undo the folds taken, last first, on piece 1's centre and on the three axes
        vec3 c = FK_CEN[1];
        vec3 ex = vec3(1.0, 0.0, 0.0);
        vec3 ey = vec3(0.0, 1.0, 0.0);
        vec3 ez = vec3(0.0, 0.0, 1.0);
        if (m1 == 1) {
            c -= 2.0 * (dot(c, n1) - IFS_distance_1) * n1;
            ex -= 2.0 * dot(ex, n1) * n1;
            ey -= 2.0 * dot(ey, n1) * n1;
            ez -= 2.0 * dot(ez, n1) * n1;
        }
        if (m0 == 1) {
            c -= 2.0 * (dot(c, n0) - IFS_distance_0) * n0;
            ex -= 2.0 * dot(ex, n0) * n0;
            ey -= 2.0 * dot(ey, n0) * n0;
            ez -= 2.0 * dot(ez, n0) * n0;
        }
        if (az == 1) { c.z = -c.z; ex.z = -ex.z; ey.z = -ey.z; ez.z = -ez.z; }
        if (ay == 1) { c.y = -c.y; ex.y = -ex.y; ey.y = -ey.y; ez.y = -ez.y; }
        if (ax == 1) { c.x = -c.x; ex.x = -ex.x; ey.x = -ey.x; ez.x = -ez.x; }
        vec3 ct = hx * c.x + hy * c.y + hz * c.z;
        int bi = 0;
        float bd = 1.0e20;
        for (int k = 0; k < FK_NMAP; k++) {
            vec3 dv = FK_CEN[k] - ct;
            float dd = dot(dv, dv);
            if (dd < bd) { bd = dd; bi = k; }
        }
        ci += wt * FK_CS[bi];
        wt *= FK_KEEP[bi];
        vec3 nx = hx * ex.x + hy * ex.y + hz * ex.z;
        vec3 ny = hx * ey.x + hy * ey.y + hz * ey.z;
        vec3 nz = hx * ez.x + hy * ez.y + hz * ez.z;
        hx = nx; hy = ny; hz = nz;
        z = z * IFS_scale - IFS_offset * (IFS_scale - 1.0);
    }
    ci += wt * 0.5;
    ci = clamp(ci * 1.0 + 0.0, 0.0, 1.0) * float(FK_NPAL - 1);
    int i0 = int(floor(ci));
    if (i0 > FK_NPAL - 2) i0 = FK_NPAL - 2;
    float fr = ci - float(i0);
    return mix(FK_PAL[i0], FK_PAL[i0 + 1], fr);
}

#preset Default
FOV = 0.1046788984
Eye = 3.08598313,5.650680874,3.282092647
Target = 0.02102505123,-0.03057924179,0.03669561681
Up = -0.2153704642,-0.3941844695,0.8934395151
Detail = -4.314594608
FudgeFactor = 1
MaxRaySteps = 400
BaseColor = 1,1,1
OrbitStrength = 1
BackgroundColor = 0,0,0
IFS_kaleidoscopic = true
Iterations = 24
Bailout = 100
IFS_scale = 2
IFS_offset = 1,0,0
IFS_direction_0 = 0.7071067812,-0.7071067812,0
IFS_distance_0 = 0
IFS_direction_1 = 0.7071067812,0,-0.7071067812
IFS_distance_1 = 0
#endpreset
