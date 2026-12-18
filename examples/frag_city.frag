#info 4kfract u588: a SCENE, not an object -- an endless Menger city on a ground
#info plane, lit by the fragment's own shading.  Written for --frag, in the GLSL
#info subset glsl2cl accepts (no arrays, no initialiser lists, no array parameters).
#info
#info The point of this file beside frag_bulb.frag: the .frag importer is not a
#info viewer for single solids.  A fragment is a whole distance field, so it can
#info be a WORLD -- here the horizontal plane is folded (mod) into cells, each
#info cell holds a Menger sponge whose height comes from the cell's own index,
#info and the ground runs out to the horizon under all of it.
#define providesInit
#include "MathUtils.frag"
#include "DE-Raytracer.frag"

#group City
uniform int Iterations; slider[1,4,8]
uniform float Spacing; slider[2,6,20]
uniform float GroundY; slider[0,1.2,6]
uniform float TowerScale; slider[0.2,0.75,2]
uniform float HeightMin; slider[0.2,0.8,4]
uniform float HeightVar; slider[0,2.2,8]
uniform float Lean; slider[0,0.08,0.5]
uniform float TrapMix; slider[0,0.75,1]

mat3 lean;
void init() { lean = rotationMatrix3(normalize(vec3(1.0, 0.0, 0.35)), Lean * 20.0); }

// a box, signed
float sdBox(vec3 p, vec3 b) {
    vec3 q = abs(p) - b;
    return min(max(q.x, max(q.y, q.z)), 0.0) + length(max(q, vec3(0.0)));
}

// one cell's index -> a repeatable number in 0..1 (no texture, no array)
float cellHash(vec2 id) {
    return fract(sin(dot(id, vec2(127.1, 311.7))) * 43758.5453);
}

// the classic Menger cross-subtraction, carrying an orbit trap
float menger(vec3 p, float h) {
    float d = sdBox(p, vec3(TowerScale, h, TowerScale));
    float s = 1.0;
    for (int m = 0; m < Iterations; m++) {
        vec3 a = mod(p * s, 2.0) - 1.0;
        s *= 3.0;
        vec3 r = abs(1.0 - 3.0 * abs(a));
        float da = max(r.x, r.y);
        float db = max(r.y, r.z);
        float dc = max(r.z, r.x);
        float c = (min(da, min(db, dc)) - 1.0) / s;
        d = max(d, c);
        orbitTrap = min(orbitTrap, abs(vec4(r * 0.5, d * 4.0)));
    }
    return d;
}

float DE(vec3 pos) {
    // the ground is NOT folded: it is one plane under the whole scene
    float ground = pos.y + GroundY;

    // fold the horizontal plane into cells; the cell INDEX survives the fold
    // and decides the tower, so the city repeats without repeating itself
    vec2 id = floor((pos.xz + vec2(Spacing * 0.5)) / Spacing);
    vec3 q = pos;
    q.x = mod(pos.x + Spacing * 0.5, Spacing) - Spacing * 0.5;
    q.z = mod(pos.z + Spacing * 0.5, Spacing) - Spacing * 0.5;

    float hv = cellHash(id);
    float h  = HeightMin + HeightVar * hv;
    q.y = pos.y + GroundY - h;          // stand the tower on the ground
    q = q * lean;                       // and lean it, a little

    // the fold makes the tower distance an OVER-estimate near a cell edge
    // (the neighbour's height is different), so it is scaled back: a
    // conservative step costs time and an optimistic one costs the picture,
    // which here came out as stripes across the ground.
    float tower = menger(q, h) * 0.5;
    // the ground gets a trap of its OWN.  Without this it inherits whatever
    // the last tower left in orbitTrap, and the plane comes out ringed with
    // concentric bands that have nothing to do with the geometry -- the
    // first version of this file was striped from here to the horizon.
    if (ground < tower) orbitTrap = vec4(0.30, 0.42, 0.85, 0.22);
    return min(ground, tower);
}

#preset Default
FOV = 0.55
Eye = 15.5,-0.15,-19.0
Target = 0,1.4,0
Up = 0,1,0
Detail = -2.6
FudgeFactor = 0.4
MaxRaySteps = 320
MaxDistance = 120
BaseColor = 1,1,1
OrbitStrength = 0.55
X = 0.9,0.5,0.35,0.6
Y = 0.35,0.75,1,0.5
Z = 1,0.85,0.4,0.45
R = 0.3,0.55,1,0.2
BackgroundColor = 0.12,0.16,0.26
Iterations = 4
Spacing = 6
GroundY = 1.2
TowerScale = 0.75
HeightMin = 0.8
HeightVar = 2.2
Lean = 0.08
TrapMix = 0.75
#endpreset

#preset Street
FOV = 0.7
Eye = 2.4,-0.85,-7.0
Target = 0.2,0.2,0
Up = 0,1,0
Detail = -2.8
FudgeFactor = 0.4
MaxRaySteps = 400
MaxDistance = 140
OrbitStrength = 0.95
Iterations = 5
Spacing = 5
GroundY = 1.2
TowerScale = 0.62
HeightMin = 1.2
HeightVar = 3.4
Lean = 0.04
#endpreset
