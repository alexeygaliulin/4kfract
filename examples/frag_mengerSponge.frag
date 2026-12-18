#info 4kfract u778: the Menger sponge -- Mandelbulber's examples/mengerSponge.fract as a --frag
#info fragment.  This is formula 7 (MengerSpongeIteration), NOT the Kaleidoscopic IFS, and the
#info iteration below is that kernel line for line: absolute values, then a sorting network that
#info puts the largest component in x, then a scale by three and a shift.
#info
#info ON ITS SYMMETRY.  The three swaps ARE folds -- about x=y, x=z and y=z, whose normals are
#info (1,-1,0), (1,0,-1) and (0,1,-1) -- so with the three absolute values this map is invariant
#info under the full octahedral group O_h, order 48, exactly as examples/octahedron.fract is.
#info But mbsym measures a candidate op by ITERATING ITS OWN PORT of the Kaleidoscopic IFS, and
#info that port is not this map, so it would be measuring the wrong object.  This fragment
#info therefore does NOT declare IFS_kaleidoscopic, and --display-3d-model frame builds the
#info frame's own surface here without a group.  Making the sponge's 48 ops available means
#info giving mbsym this iteration too, which is a decision for a measurement and not for a
#info comment: see notes/u778.
#define providesInit
#include "MathUtils.frag"
#include "DE-Raytracer.frag"

#group Menger
uniform int Iterations; slider[1,20,250]
uniform float Bailout; slider[1,10,1000]
uniform float Scale; slider[1,3,8]
uniform vec3 Shift; slider[(-4,-4,-4),(2,2,2),(4,4,4)]
uniform float ZCut; slider[0,1,4]

float DE(vec3 pos) {
    vec3 z = pos;
    float dr = 1.0;
    float r = length(z);
    for (int i = 0; i < Iterations; i++) {
        z = abs(z);
        // the sorting network: largest component into x, smallest into z.  Each swap is a
        // reflection in a diagonal plane, which is why this map is octahedrally symmetric.
        if (z.x - z.y < 0.0) { float t = z.x; z.x = z.y; z.y = t; }
        if (z.x - z.z < 0.0) { float t = z.x; z.x = z.z; z.z = t; }
        if (z.y - z.z < 0.0) { float t = z.y; z.y = z.z; z.z = t; }
        z *= Scale;
        z.x -= Shift.x;
        z.y -= Shift.y;
        if (z.z > ZCut) z.z -= Shift.z;
        dr *= Scale;
        r = length(z);
        if (i < 4) orbitTrap = min(orbitTrap, abs(vec4(z, r * r)));
        if (r > Bailout) break;
    }
    return r / dr;
}

#preset Default
FOV = 0.5
Eye = 1.536385,-2.661097,1.774065
Target = 0.015891,-0.128977,-0.192256
Up = -0.285,0.475,0.832
Detail = -2.6
FudgeFactor = 0.9
MaxRaySteps = 400
BaseColor = 1,1,1
OrbitStrength = 0.6
X = 0.9,0.7,0.5,0.6
Y = 0.8,0.8,0.5,0.5
Z = 0.6,0.7,1,0.5
R = 0.35,0.6,0.9,0.12
Iterations = 20
Bailout = 10
Scale = 3
Shift = 2,2,2
ZCut = 1
#endpreset
