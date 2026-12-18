// frag_mengerSponge_3dmax -- u810: a preset for frag_3dmax.arg, and nothing
// else.  This is a PRESET FILE, not a fragment: --frag-presets reads the
// #preset block out of it and applies it to the fragment the .arg names.
//
// WHY IT EXISTS.  Her report: "frag_3dmax.arg example renders white, which
// hides most of the detail."  She is right, and the cause is in the
// fragment's own Default preset:
//
//     BaseColor = 1,1,1
//     OrbitStrength = 0.6
//
// A white base colour, lit by DE-Raytracer's own lighting, leaves the
// recursion to be carried by shading alone -- and a Menger sponge is mostly
// flat faces, so there is very little shading to carry it.  The holes, which
// are the whole point of the object, come out as pale grey squares on pale
// grey.
//
// Measured first: none of 4kfract's own tone flags touches this.
// --brightness 0.35 .. 0.6 and --gamma 2.4 / 2.6 all produced a picture
// identical to the default, because FragM's BufferShader post runs from the
// PRESET's values and the generic flags do not reach it.  The preset is
// therefore the only place the fix can be.
//
// What is changed, and why each one:
// Compared at 400x400 over four settings (BaseColor 0.38 / 0.16 / 0.10 /
// 0.22 with OrbitStrength 0.92 / 1.15 / 1.35 / 1.25): the mean brightness
// barely moves -- 141 to 146 of 255 -- because DE-Raytracer's own lighting
// dominates it.  What moves is whether the levels are TOLD APART, and the
// last of the four does that best: the orbit bands pick out which face
// belongs to which generation, and a hole three levels down no longer looks
// like a hole one level down.
//
//   BaseColor      a dark neutral, so the orbit colouring has somewhere to
//                  go and the lit faces are not already at white
//   OrbitStrength  up, so depth in the iteration becomes colour -- which on
//                  this object is what distinguishes a near face from the
//                  inside of a hole three levels down
//   CycleColors    on, with a few cycles: the hues separate the levels
//   Detail         finer, because a sponge's interest is in the small holes
//   X Y Z R        the orbit-trap weights, moved off the fragment's own
//                  near-neutral set so the cycling has contrast to work with
//
// The camera is the fragment's own: this changes how it LOOKS, not where it
// is looked at from.
#preset Default3dmax
FOV = 0.5
Eye = 1.536385,-2.661097,1.774065
Target = 0.015891,-0.128977,-0.192256
Up = -0.285,0.475,0.832
Detail = -3.0
FudgeFactor = 0.9
MaxRaySteps = 500
BaseColor = 0.22,0.20,0.26
OrbitStrength = 1.25
CycleColors = 1
Cycles = 3.2
X = 0.95,0.35,0.20,0.95
Y = 0.25,0.75,0.35,0.70
Z = 0.20,0.35,0.90,0.60
R = 0.90,0.55,0.20,0.35
Iterations = 20
Bailout = 10
Scale = 3
Shift = 2,2,2
ZCut = 1
#endpreset
