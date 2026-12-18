// 4kfract fragdialect u982c: the flame u982c_fix as a distance field -- a Godot 4 spatial raymarch shader
// GENERATED from the flame's affine IFS (flame2frag.lua model) -- do not hand-edit the numbers.
//   2 map(s), 0 element(s); bounding ball c = 0.0766395747, 0.0075611842, 0.246550966  R = 0.923397825 (frag space)
//   defaults baked below: steps = 300 (o.steps), epsilon = 0.001 (o.epsilon, frag units),
//   depth = 12, leaf = 0.003, nodes = 400, lod = 0.3 (o.depth / o.leaf / o.nodes / o.lod)
//   flame camera (frag space): eye 0.0, 0.0, 10.0  target 0.0, 0.0, 0.0  up 0, 1, 0
// SETUP: put this on a ShaderMaterial on a MeshInstance3D whose mesh CONTAINS the flame's
// bounding ball (a SphereMesh scaled to ~2.5 x IFS_R around IFS_C); the march runs in the
// node's MODEL SPACE = frag space.  Self-contained: no textures, no includes.
shader_type spatial;
render_mode unshaded, cull_back;

uniform int steps = 300;
uniform float epsilon = 0.001;

const float FLAME_FAR = 53.7949756;
const float FLAME_THICK = 0.0;
const vec3 FLAME_PAL[256] = {
    vec3(0.0000, 0.0000, 1.0000), vec3(0.0039, 0.0118, 0.9961), vec3(0.0078, 0.0235, 0.9922), vec3(0.0118, 0.0353, 0.9882),
    vec3(0.0157, 0.0471, 0.9843), vec3(0.0196, 0.0588, 0.9804), vec3(0.0235, 0.0706, 0.9765), vec3(0.0275, 0.0824, 0.9725),
    vec3(0.0314, 0.0941, 0.9686), vec3(0.0353, 0.1059, 0.9647), vec3(0.0392, 0.1176, 0.9608), vec3(0.0431, 0.1294, 0.9569),
    vec3(0.0471, 0.1412, 0.9529), vec3(0.0510, 0.1529, 0.9490), vec3(0.0549, 0.1647, 0.9451), vec3(0.0588, 0.1765, 0.9412),
    vec3(0.0627, 0.1882, 0.9373), vec3(0.0667, 0.2000, 0.9333), vec3(0.0706, 0.2118, 0.9294), vec3(0.0745, 0.2235, 0.9255),
    vec3(0.0784, 0.2353, 0.9216), vec3(0.0824, 0.2471, 0.9176), vec3(0.0863, 0.2588, 0.9137), vec3(0.0902, 0.2706, 0.9098),
    vec3(0.0941, 0.2824, 0.9059), vec3(0.0980, 0.2941, 0.9020), vec3(0.1020, 0.3059, 0.8980), vec3(0.1059, 0.3176, 0.8941),
    vec3(0.1098, 0.3294, 0.8902), vec3(0.1137, 0.3412, 0.8863), vec3(0.1176, 0.3529, 0.8824), vec3(0.1216, 0.3647, 0.8784),
    vec3(0.1255, 0.3765, 0.8745), vec3(0.1294, 0.3882, 0.8706), vec3(0.1333, 0.4000, 0.8667), vec3(0.1373, 0.4118, 0.8627),
    vec3(0.1412, 0.4235, 0.8588), vec3(0.1451, 0.4353, 0.8549), vec3(0.1490, 0.4471, 0.8510), vec3(0.1529, 0.4588, 0.8471),
    vec3(0.1569, 0.4706, 0.8431), vec3(0.1608, 0.4824, 0.8392), vec3(0.1647, 0.4941, 0.8353), vec3(0.1686, 0.5059, 0.8314),
    vec3(0.1725, 0.5176, 0.8275), vec3(0.1765, 0.5294, 0.8235), vec3(0.1804, 0.5412, 0.8196), vec3(0.1843, 0.5529, 0.8157),
    vec3(0.1882, 0.5647, 0.8118), vec3(0.1922, 0.5765, 0.8078), vec3(0.1961, 0.5882, 0.8039), vec3(0.2000, 0.6000, 0.8000),
    vec3(0.2039, 0.6118, 0.7961), vec3(0.2078, 0.6235, 0.7922), vec3(0.2118, 0.6353, 0.7882), vec3(0.2157, 0.6471, 0.7843),
    vec3(0.2196, 0.6588, 0.7804), vec3(0.2235, 0.6706, 0.7765), vec3(0.2275, 0.6824, 0.7725), vec3(0.2314, 0.6941, 0.7686),
    vec3(0.2353, 0.7059, 0.7647), vec3(0.2392, 0.7176, 0.7608), vec3(0.2431, 0.7294, 0.7569), vec3(0.2471, 0.7412, 0.7529),
    vec3(0.2510, 0.7529, 0.7490), vec3(0.2549, 0.7647, 0.7451), vec3(0.2588, 0.7765, 0.7412), vec3(0.2627, 0.7882, 0.7373),
    vec3(0.2667, 0.8000, 0.7333), vec3(0.2706, 0.8118, 0.7294), vec3(0.2745, 0.8235, 0.7255), vec3(0.2784, 0.8353, 0.7216),
    vec3(0.2824, 0.8471, 0.7176), vec3(0.2863, 0.8588, 0.7137), vec3(0.2902, 0.8706, 0.7098), vec3(0.2941, 0.8824, 0.7059),
    vec3(0.2980, 0.8941, 0.7020), vec3(0.3020, 0.9059, 0.6980), vec3(0.3059, 0.9176, 0.6941), vec3(0.3098, 0.9294, 0.6902),
    vec3(0.3137, 0.9412, 0.6863), vec3(0.3176, 0.9529, 0.6824), vec3(0.3216, 0.9647, 0.6784), vec3(0.3255, 0.9765, 0.6745),
    vec3(0.3294, 0.9882, 0.6706), vec3(0.3333, 1.0000, 0.6667), vec3(0.3373, 0.0078, 0.6627), vec3(0.3412, 0.0196, 0.6588),
    vec3(0.3451, 0.0314, 0.6549), vec3(0.3490, 0.0431, 0.6510), vec3(0.3529, 0.0549, 0.6471), vec3(0.3569, 0.0667, 0.6431),
    vec3(0.3608, 0.0784, 0.6392), vec3(0.3647, 0.0902, 0.6353), vec3(0.3686, 0.1020, 0.6314), vec3(0.3725, 0.1137, 0.6275),
    vec3(0.3765, 0.1255, 0.6235), vec3(0.3804, 0.1373, 0.6196), vec3(0.3843, 0.1490, 0.6157), vec3(0.3882, 0.1608, 0.6118),
    vec3(0.3922, 0.1725, 0.6078), vec3(0.3961, 0.1843, 0.6039), vec3(0.4000, 0.1961, 0.6000), vec3(0.4039, 0.2078, 0.5961),
    vec3(0.4078, 0.2196, 0.5922), vec3(0.4118, 0.2314, 0.5882), vec3(0.4157, 0.2431, 0.5843), vec3(0.4196, 0.2549, 0.5804),
    vec3(0.4235, 0.2667, 0.5765), vec3(0.4275, 0.2784, 0.5725), vec3(0.4314, 0.2902, 0.5686), vec3(0.4353, 0.3020, 0.5647),
    vec3(0.4392, 0.3137, 0.5608), vec3(0.4431, 0.3255, 0.5569), vec3(0.4471, 0.3373, 0.5529), vec3(0.4510, 0.3490, 0.5490),
    vec3(0.4549, 0.3608, 0.5451), vec3(0.4588, 0.3725, 0.5412), vec3(0.4627, 0.3843, 0.5373), vec3(0.4667, 0.3961, 0.5333),
    vec3(0.4706, 0.4078, 0.5294), vec3(0.4745, 0.4196, 0.5255), vec3(0.4784, 0.4314, 0.5216), vec3(0.4824, 0.4431, 0.5176),
    vec3(0.4863, 0.4549, 0.5137), vec3(0.4902, 0.4667, 0.5098), vec3(0.4941, 0.4784, 0.5059), vec3(0.4980, 0.4902, 0.5020),
    vec3(0.5020, 0.5020, 0.4980), vec3(0.5059, 0.5137, 0.4941), vec3(0.5098, 0.5255, 0.4902), vec3(0.5137, 0.5373, 0.4863),
    vec3(0.5176, 0.5490, 0.4824), vec3(0.5216, 0.5608, 0.4784), vec3(0.5255, 0.5725, 0.4745), vec3(0.5294, 0.5843, 0.4706),
    vec3(0.5333, 0.5961, 0.4667), vec3(0.5373, 0.6078, 0.4627), vec3(0.5412, 0.6196, 0.4588), vec3(0.5451, 0.6314, 0.4549),
    vec3(0.5490, 0.6431, 0.4510), vec3(0.5529, 0.6549, 0.4471), vec3(0.5569, 0.6667, 0.4431), vec3(0.5608, 0.6784, 0.4392),
    vec3(0.5647, 0.6902, 0.4353), vec3(0.5686, 0.7020, 0.4314), vec3(0.5725, 0.7137, 0.4275), vec3(0.5765, 0.7255, 0.4235),
    vec3(0.5804, 0.7373, 0.4196), vec3(0.5843, 0.7490, 0.4157), vec3(0.5882, 0.7608, 0.4118), vec3(0.5922, 0.7725, 0.4078),
    vec3(0.5961, 0.7843, 0.4039), vec3(0.6000, 0.7961, 0.4000), vec3(0.6039, 0.8078, 0.3961), vec3(0.6078, 0.8196, 0.3922),
    vec3(0.6118, 0.8314, 0.3882), vec3(0.6157, 0.8431, 0.3843), vec3(0.6196, 0.8549, 0.3804), vec3(0.6235, 0.8667, 0.3765),
    vec3(0.6275, 0.8784, 0.3725), vec3(0.6314, 0.8902, 0.3686), vec3(0.6353, 0.9020, 0.3647), vec3(0.6392, 0.9137, 0.3608),
    vec3(0.6431, 0.9255, 0.3569), vec3(0.6471, 0.9373, 0.3529), vec3(0.6510, 0.9490, 0.3490), vec3(0.6549, 0.9608, 0.3451),
    vec3(0.6588, 0.9725, 0.3412), vec3(0.6627, 0.9843, 0.3373), vec3(0.6667, 0.9961, 0.3333), vec3(0.6706, 0.0039, 0.3294),
    vec3(0.6745, 0.0157, 0.3255), vec3(0.6784, 0.0275, 0.3216), vec3(0.6824, 0.0392, 0.3176), vec3(0.6863, 0.0510, 0.3137),
    vec3(0.6902, 0.0627, 0.3098), vec3(0.6941, 0.0745, 0.3059), vec3(0.6980, 0.0863, 0.3020), vec3(0.7020, 0.0980, 0.2980),
    vec3(0.7059, 0.1098, 0.2941), vec3(0.7098, 0.1216, 0.2902), vec3(0.7137, 0.1333, 0.2863), vec3(0.7176, 0.1451, 0.2824),
    vec3(0.7216, 0.1569, 0.2784), vec3(0.7255, 0.1686, 0.2745), vec3(0.7294, 0.1804, 0.2706), vec3(0.7333, 0.1922, 0.2667),
    vec3(0.7373, 0.2039, 0.2627), vec3(0.7412, 0.2157, 0.2588), vec3(0.7451, 0.2275, 0.2549), vec3(0.7490, 0.2392, 0.2510),
    vec3(0.7529, 0.2510, 0.2471), vec3(0.7569, 0.2627, 0.2431), vec3(0.7608, 0.2745, 0.2392), vec3(0.7647, 0.2863, 0.2353),
    vec3(0.7686, 0.2980, 0.2314), vec3(0.7725, 0.3098, 0.2275), vec3(0.7765, 0.3216, 0.2235), vec3(0.7804, 0.3333, 0.2196),
    vec3(0.7843, 0.3451, 0.2157), vec3(0.7882, 0.3569, 0.2118), vec3(0.7922, 0.3686, 0.2078), vec3(0.7961, 0.3804, 0.2039),
    vec3(0.8000, 0.3922, 0.2000), vec3(0.8039, 0.4039, 0.1961), vec3(0.8078, 0.4157, 0.1922), vec3(0.8118, 0.4275, 0.1882),
    vec3(0.8157, 0.4392, 0.1843), vec3(0.8196, 0.4510, 0.1804), vec3(0.8235, 0.4627, 0.1765), vec3(0.8275, 0.4745, 0.1725),
    vec3(0.8314, 0.4863, 0.1686), vec3(0.8353, 0.4980, 0.1647), vec3(0.8392, 0.5098, 0.1608), vec3(0.8431, 0.5216, 0.1569),
    vec3(0.8471, 0.5333, 0.1529), vec3(0.8510, 0.5451, 0.1490), vec3(0.8549, 0.5569, 0.1451), vec3(0.8588, 0.5686, 0.1412),
    vec3(0.8627, 0.5804, 0.1373), vec3(0.8667, 0.5922, 0.1333), vec3(0.8706, 0.6039, 0.1294), vec3(0.8745, 0.6157, 0.1255),
    vec3(0.8784, 0.6275, 0.1216), vec3(0.8824, 0.6392, 0.1176), vec3(0.8863, 0.6510, 0.1137), vec3(0.8902, 0.6627, 0.1098),
    vec3(0.8941, 0.6745, 0.1059), vec3(0.8980, 0.6863, 0.1020), vec3(0.9020, 0.6980, 0.0980), vec3(0.9059, 0.7098, 0.0941),
    vec3(0.9098, 0.7216, 0.0902), vec3(0.9137, 0.7333, 0.0863), vec3(0.9176, 0.7451, 0.0824), vec3(0.9216, 0.7569, 0.0784),
    vec3(0.9255, 0.7686, 0.0745), vec3(0.9294, 0.7804, 0.0706), vec3(0.9333, 0.7922, 0.0667), vec3(0.9373, 0.8039, 0.0627),
    vec3(0.9412, 0.8157, 0.0588), vec3(0.9451, 0.8275, 0.0549), vec3(0.9490, 0.8392, 0.0510), vec3(0.9529, 0.8510, 0.0471),
    vec3(0.9569, 0.8627, 0.0431), vec3(0.9608, 0.8745, 0.0392), vec3(0.9647, 0.8863, 0.0353), vec3(0.9686, 0.8980, 0.0314),
    vec3(0.9725, 0.9098, 0.0275), vec3(0.9765, 0.9216, 0.0235), vec3(0.9804, 0.9333, 0.0196), vec3(0.9843, 0.9451, 0.0157),
    vec3(0.9882, 0.9569, 0.0118), vec3(0.9922, 0.9686, 0.0078), vec3(0.9961, 0.9804, 0.0039), vec3(1.0000, 0.9922, 0.0000)
};
const int IFS_N = 2;
const int IFS_MAXD = 14;
const vec3 IFS_C = vec3(0.0766395747, 0.0075611842, 0.246550966);
const float IFS_R = 0.923397825;
const float IFS_S0 = 1.0;
const float IFS_CMEAN = 0.5;
const int FLAME_DEPTH = 12;
const float FLAME_LEAF = 0.003;
const int FLAME_NODES = 400;
const float FLAME_LOD = 0.3;

// q -> the point in child i's frame: the INVERSE of map i
vec3 flame_inv(int i, vec3 q) {
    if (i == 0) return vec3(1.66666667*q.x - 0.666666667, 1.66666667*q.y, 1.66666667*q.z - 0.166666667);
    return vec3(2.0*q.y - 0.4, -2.0*q.x - 0.6, 2.0*q.z);
}
// x = map i's ratio (its smallest stretch), y = speed x colour, z = 1 - speed
vec3 flame_map(int i) {
    if (i == 0) return vec3(0.6, 0.0, 0.7);
    return vec3(0.5, 0.3, 0.7);
}
// x = the distance (a lower bound, never over the true one), y = the colour index source
vec2 flame_walk(vec3 g) {
    vec3 q = vec3(g.x, -g.y, g.z);
    float s = IFS_S0;
    float best = 1.0e20;
    float bc = IFS_CMEAN;
    vec3 LQ[15];      // per level: the point in the node's frame
    float LS[15];     // the node's ratio
    float LB[15];     // the node's bound
    int LK[15];       // the next child to try (-1: the node was not opened yet)
    int LG[15];       // the child the greedy descent took
    float LA[15];     // the colour so far
    float LW[15];     // and the weight of what is still to come
    float LC[30];     // the bounds of the node's 2 children
    int lev = 0;
    int nodes = 0;
    bool capped = false;
    LQ[0] = q; LS[0] = s; LB[0] = s*(length(q - IFS_C) - IFS_R); LK[0] = -1; LG[0] = -1; LA[0] = 0.0; LW[0] = 1.0;
    int dmax = FLAME_DEPTH;
    if (dmax > IFS_MAXD) { dmax = IFS_MAXD; }
    vec3 c; vec3 nq; vec3 mp; float b; float nb; int nx; int i; int o;
    while (lev >= 0) {
        q = LQ[lev]; s = LS[lev];
        nx = -1;
        if (LK[lev] < 0) {
            // the node is reached: its elements, then a leaf or its nearest child
            nodes++;
            b = LB[lev];
            if (lev >= dmax || s*IFS_R < FLAME_LEAF || s*IFS_R < FLAME_LOD*b) {
                if (b < best) { best = b; bc = LA[lev] + LW[lev]*IFS_CMEAN; }
                lev--;
                continue;
            }
            if (nodes >= FLAME_NODES) { capped = true; break; }
            nb = 1.0e20;
            o = lev*IFS_N;
            c = vec3(1.66666667*q.x - 0.666666667, 1.66666667*q.y, 1.66666667*q.z - 0.166666667);
            b = 0.6*s*(length(c - IFS_C) - IFS_R); LC[o + 0] = b;
            if (b < nb) { nb = b; nx = 0; nq = c; }
            c = vec3(2.0*q.y - 0.4, -2.0*q.x - 0.6, 2.0*q.z);
            b = 0.5*s*(length(c - IFS_C) - IFS_R); LC[o + 1] = b;
            if (b < nb) { nb = b; nx = 1; nq = c; }
            LK[lev] = 0; LG[lev] = nx;
            if (nb >= best) { lev--; continue; }
        } else {
            // back at an opened node: its next child that can still be nearer
            o = lev*IFS_N;
            while (LK[lev] < IFS_N) {
                i = LK[lev]; LK[lev] = i + 1;
                b = LC[o + i];
                if (i != LG[lev] && b < best) { nb = b; nx = i; break; }
            }
            if (nx < 0) { lev--; continue; }
            nq = flame_inv(nx, q);
        }
        // down into child nx
        mp = flame_map(nx);
        LA[lev + 1] = LA[lev] + LW[lev]*mp.y;
        LW[lev + 1] = LW[lev]*mp.z;
        lev++;
        LQ[lev] = nq; LS[lev] = s*mp.x; LB[lev] = nb; LK[lev] = -1; LG[lev] = -1;
    }
    if (capped) {
        // out of work: nothing left unopened can be nearer than the smallest bound
        // of the unopened nodes along the path -- still a lower bound
        float lb = LB[lev];
        int l;
        for (l = 0; l < lev; l++) {
            for (i = LK[l]; i < IFS_N; i++) {
                if (i != LG[l]) { lb = min(lb, LC[l*IFS_N + i]); }
            }
        }
        lb = max(lb, max(0.25*FLAME_LEAF, 1.0e-4*IFS_R*IFS_S0));
        if (lb < best) { best = lb; }
    }
    return vec2(best, bc);
}

// the flame's colour rule: the walk's index through the final xform's c_a*c + c_b,
// read in the flame's palette -- all 256 entries, baked (no texture)
vec3 flame_palette(float ci) {
    float t = clamp(1.0*ci + 0.0, 0.0, 1.0)*255.0;
    int i = int(min(t, 254.0));
    return mix(FLAME_PAL[i], FLAME_PAL[i + 1], t - float(i));
}

void fragment() {
    mat4 inv_model = inverse(MODEL_MATRIX);
    vec3 ro = (inv_model * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
    vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
    vec3 sp = (inv_model * vec4(wp, 1.0)).xyz;
    vec3 rd = normalize(sp - ro);
    vec3 p = sp;      // start on the bound mesh's surface
    float t = length(sp - ro);
    float d = 1.0e20; float ci = 0.0; bool hit = false;
    vec2 w2;
    for (int k = 0; k < steps; k++) {
        w2 = flame_walk(p);
        d = w2.x - FLAME_THICK;
        if (d < epsilon) { hit = true; ci = w2.y; break; }
        t += d; p = ro + rd*t;
        if (t > FLAME_FAR) { break; }
    }
    if (!hit) { discard; }
    float e = max(epsilon, 1.0e-5);
    vec3 nrm = normalize(vec3(
        flame_walk(p + vec3(e, 0.0, 0.0)).x - flame_walk(p - vec3(e, 0.0, 0.0)).x,
        flame_walk(p + vec3(0.0, e, 0.0)).x - flame_walk(p - vec3(0.0, e, 0.0)).x,
        flame_walk(p + vec3(0.0, 0.0, e)).x - flame_walk(p - vec3(0.0, 0.0, e)).x));
    ALBEDO = flame_palette(ci)*(0.35 + 0.65*max(0.0, dot(nrm, -rd)));
}
