#info 4kfract u544: a small FragM-style fragment for --frag (written for 4kfract)
#info A power-N Mandelbulb with a rotation and an orbit trap; the includes are FragM's
#info standard ones -- 4kfract uses its built-in stand-ins when the Examples folder is absent.
#define providesInit
#include "MathUtils.frag"
#include "DE-Raytracer.frag"
#group Bulb
uniform int Iterations; slider[1,10,40]
uniform float Power; slider[2,8,16]
uniform float Bailout; slider[1,4,20]
uniform vec3 RotVector; slider[(0,0,0),(0,1,1),(1,1,1)]
uniform float RotAngle; slider[0,0,180]
uniform bool Julia; checkbox[false]
uniform vec3 JuliaC; slider[(-2,-2,-2),(0.3,-0.5,0.2),(2,2,2)]

mat3 rot;
void init() { rot = rotationMatrix3(normalize(RotVector), RotAngle); }

// z -> z^Power in spherical coordinates, the running derivative carried along
void powN(inout vec3 z, float r, inout float dr) {
    float theta = acos(z.z / r) * Power;
    float phi = atan(z.y, z.x) * Power;
    dr = pow(r, Power - 1.0) * Power * dr + 1.0;
    z = pow(r, Power) * vec3(sin(theta) * cos(phi), sin(phi) * sin(theta), cos(theta));
}

float DE(vec3 pos) {
    vec3 z = pos;
    float dr = 1.0;
    float r = length(z);
    for (int i = 0; i < Iterations && r < Bailout; i++) {
        powN(z, r, dr);
        z += Julia ? JuliaC : pos;
        z *= rot;
        r = length(z);
        if (i < 4) orbitTrap = min(orbitTrap, abs(vec4(z, r * r)));
    }
    return 0.5 * log(r) * r / dr;
}

#preset Default
FOV = 0.5
Eye = 1.9,1.6,-2.2
Target = 0,0,0
Up = 0,1,0
Detail = -3
FudgeFactor = 1
MaxRaySteps = 160
BaseColor = 1,1,1
OrbitStrength = 0.7
X = 0.5,0.6,0.6,0.7
Y = 1,0.6,0,0.4
Z = 0.8,0.78,1,0.5
R = 0.4,0.7,1,0.12
Iterations = 10
Power = 8
RotAngle = 0
#endpreset

#preset Twisted
FOV = 0.5
Eye = 0.4,2.6,-1.9
Target = 0,0,0
Up = 0,0,1
Detail = -3
MaxRaySteps = 200
OrbitStrength = 0.85
Power = 5
RotVector = 0.3,1,0.2
RotAngle = 30
Julia = true
JuliaC = 0.3,-0.5,0.2
#endpreset
