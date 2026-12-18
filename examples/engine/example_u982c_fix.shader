// 4kfract fragdialect u982c: the flame u982c_fix as a distance field -- a Unity URP unlit raymarch pass (ShaderLab + HLSL)
// GENERATED from the flame's affine IFS (flame2frag.lua model) -- do not hand-edit the numbers.
//   2 map(s), 0 element(s); bounding ball c = 0.0766395747, 0.0075611842, 0.246550966  R = 0.923397825 (frag space)
//   defaults baked below: steps = 300 (o.steps), epsilon = 0.001 (o.epsilon, frag units),
//   depth = 12, leaf = 0.003, nodes = 400, lod = 0.3 (o.depth / o.leaf / o.nodes / o.lod)
//   flame camera (frag space): eye 0.0, 0.0, 10.0  target 0.0, 0.0, 0.0  up 0, 1, 0
// SETUP: put this .shader on a material, the material on a mesh that CONTAINS the flame's
// bounding ball (a default sphere scaled to ~2.5 x IFS_R around IFS_C works); the march runs
// in the mesh's OBJECT SPACE = frag space.  Self-contained: no includes, no textures; the
// built-in matrices are declared by name (the SRP batcher is not catered for).
Shader "4kfract/FlameIFS_u982c_fix"
{
    Properties
    {
        _Steps ("March steps", Float) = 300
        _Epsilon ("Hit epsilon (frag units)", Float) = 0.001
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" "RenderPipeline"="UniversalPipeline" "Queue"="Geometry" }
        Pass
        {
            Name "FlameRaymarch"
            Cull Back
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag

            // Unity's per-draw constants, declared by name (no include)
            float4x4 unity_ObjectToWorld;
            float4x4 unity_WorldToObject;
            float4x4 unity_MatrixVP;
            float3 _WorldSpaceCameraPos;
            float _Steps;
            float _Epsilon;

            // GLSL compatibility: GLSL mod() floors (sign of y), HLSL fmod() truncates (sign of x)
            float glsl_mod(float x, float y) { return x - y*floor(x/y); }

            static const float FLAME_FAR = 53.7949756;
            static const float FLAME_THICK = 0.0;
            static const float3 FLAME_PAL[256] = {
                float3(0.0000, 0.0000, 1.0000), float3(0.0039, 0.0118, 0.9961), float3(0.0078, 0.0235, 0.9922), float3(0.0118, 0.0353, 0.9882),
                float3(0.0157, 0.0471, 0.9843), float3(0.0196, 0.0588, 0.9804), float3(0.0235, 0.0706, 0.9765), float3(0.0275, 0.0824, 0.9725),
                float3(0.0314, 0.0941, 0.9686), float3(0.0353, 0.1059, 0.9647), float3(0.0392, 0.1176, 0.9608), float3(0.0431, 0.1294, 0.9569),
                float3(0.0471, 0.1412, 0.9529), float3(0.0510, 0.1529, 0.9490), float3(0.0549, 0.1647, 0.9451), float3(0.0588, 0.1765, 0.9412),
                float3(0.0627, 0.1882, 0.9373), float3(0.0667, 0.2000, 0.9333), float3(0.0706, 0.2118, 0.9294), float3(0.0745, 0.2235, 0.9255),
                float3(0.0784, 0.2353, 0.9216), float3(0.0824, 0.2471, 0.9176), float3(0.0863, 0.2588, 0.9137), float3(0.0902, 0.2706, 0.9098),
                float3(0.0941, 0.2824, 0.9059), float3(0.0980, 0.2941, 0.9020), float3(0.1020, 0.3059, 0.8980), float3(0.1059, 0.3176, 0.8941),
                float3(0.1098, 0.3294, 0.8902), float3(0.1137, 0.3412, 0.8863), float3(0.1176, 0.3529, 0.8824), float3(0.1216, 0.3647, 0.8784),
                float3(0.1255, 0.3765, 0.8745), float3(0.1294, 0.3882, 0.8706), float3(0.1333, 0.4000, 0.8667), float3(0.1373, 0.4118, 0.8627),
                float3(0.1412, 0.4235, 0.8588), float3(0.1451, 0.4353, 0.8549), float3(0.1490, 0.4471, 0.8510), float3(0.1529, 0.4588, 0.8471),
                float3(0.1569, 0.4706, 0.8431), float3(0.1608, 0.4824, 0.8392), float3(0.1647, 0.4941, 0.8353), float3(0.1686, 0.5059, 0.8314),
                float3(0.1725, 0.5176, 0.8275), float3(0.1765, 0.5294, 0.8235), float3(0.1804, 0.5412, 0.8196), float3(0.1843, 0.5529, 0.8157),
                float3(0.1882, 0.5647, 0.8118), float3(0.1922, 0.5765, 0.8078), float3(0.1961, 0.5882, 0.8039), float3(0.2000, 0.6000, 0.8000),
                float3(0.2039, 0.6118, 0.7961), float3(0.2078, 0.6235, 0.7922), float3(0.2118, 0.6353, 0.7882), float3(0.2157, 0.6471, 0.7843),
                float3(0.2196, 0.6588, 0.7804), float3(0.2235, 0.6706, 0.7765), float3(0.2275, 0.6824, 0.7725), float3(0.2314, 0.6941, 0.7686),
                float3(0.2353, 0.7059, 0.7647), float3(0.2392, 0.7176, 0.7608), float3(0.2431, 0.7294, 0.7569), float3(0.2471, 0.7412, 0.7529),
                float3(0.2510, 0.7529, 0.7490), float3(0.2549, 0.7647, 0.7451), float3(0.2588, 0.7765, 0.7412), float3(0.2627, 0.7882, 0.7373),
                float3(0.2667, 0.8000, 0.7333), float3(0.2706, 0.8118, 0.7294), float3(0.2745, 0.8235, 0.7255), float3(0.2784, 0.8353, 0.7216),
                float3(0.2824, 0.8471, 0.7176), float3(0.2863, 0.8588, 0.7137), float3(0.2902, 0.8706, 0.7098), float3(0.2941, 0.8824, 0.7059),
                float3(0.2980, 0.8941, 0.7020), float3(0.3020, 0.9059, 0.6980), float3(0.3059, 0.9176, 0.6941), float3(0.3098, 0.9294, 0.6902),
                float3(0.3137, 0.9412, 0.6863), float3(0.3176, 0.9529, 0.6824), float3(0.3216, 0.9647, 0.6784), float3(0.3255, 0.9765, 0.6745),
                float3(0.3294, 0.9882, 0.6706), float3(0.3333, 1.0000, 0.6667), float3(0.3373, 0.0078, 0.6627), float3(0.3412, 0.0196, 0.6588),
                float3(0.3451, 0.0314, 0.6549), float3(0.3490, 0.0431, 0.6510), float3(0.3529, 0.0549, 0.6471), float3(0.3569, 0.0667, 0.6431),
                float3(0.3608, 0.0784, 0.6392), float3(0.3647, 0.0902, 0.6353), float3(0.3686, 0.1020, 0.6314), float3(0.3725, 0.1137, 0.6275),
                float3(0.3765, 0.1255, 0.6235), float3(0.3804, 0.1373, 0.6196), float3(0.3843, 0.1490, 0.6157), float3(0.3882, 0.1608, 0.6118),
                float3(0.3922, 0.1725, 0.6078), float3(0.3961, 0.1843, 0.6039), float3(0.4000, 0.1961, 0.6000), float3(0.4039, 0.2078, 0.5961),
                float3(0.4078, 0.2196, 0.5922), float3(0.4118, 0.2314, 0.5882), float3(0.4157, 0.2431, 0.5843), float3(0.4196, 0.2549, 0.5804),
                float3(0.4235, 0.2667, 0.5765), float3(0.4275, 0.2784, 0.5725), float3(0.4314, 0.2902, 0.5686), float3(0.4353, 0.3020, 0.5647),
                float3(0.4392, 0.3137, 0.5608), float3(0.4431, 0.3255, 0.5569), float3(0.4471, 0.3373, 0.5529), float3(0.4510, 0.3490, 0.5490),
                float3(0.4549, 0.3608, 0.5451), float3(0.4588, 0.3725, 0.5412), float3(0.4627, 0.3843, 0.5373), float3(0.4667, 0.3961, 0.5333),
                float3(0.4706, 0.4078, 0.5294), float3(0.4745, 0.4196, 0.5255), float3(0.4784, 0.4314, 0.5216), float3(0.4824, 0.4431, 0.5176),
                float3(0.4863, 0.4549, 0.5137), float3(0.4902, 0.4667, 0.5098), float3(0.4941, 0.4784, 0.5059), float3(0.4980, 0.4902, 0.5020),
                float3(0.5020, 0.5020, 0.4980), float3(0.5059, 0.5137, 0.4941), float3(0.5098, 0.5255, 0.4902), float3(0.5137, 0.5373, 0.4863),
                float3(0.5176, 0.5490, 0.4824), float3(0.5216, 0.5608, 0.4784), float3(0.5255, 0.5725, 0.4745), float3(0.5294, 0.5843, 0.4706),
                float3(0.5333, 0.5961, 0.4667), float3(0.5373, 0.6078, 0.4627), float3(0.5412, 0.6196, 0.4588), float3(0.5451, 0.6314, 0.4549),
                float3(0.5490, 0.6431, 0.4510), float3(0.5529, 0.6549, 0.4471), float3(0.5569, 0.6667, 0.4431), float3(0.5608, 0.6784, 0.4392),
                float3(0.5647, 0.6902, 0.4353), float3(0.5686, 0.7020, 0.4314), float3(0.5725, 0.7137, 0.4275), float3(0.5765, 0.7255, 0.4235),
                float3(0.5804, 0.7373, 0.4196), float3(0.5843, 0.7490, 0.4157), float3(0.5882, 0.7608, 0.4118), float3(0.5922, 0.7725, 0.4078),
                float3(0.5961, 0.7843, 0.4039), float3(0.6000, 0.7961, 0.4000), float3(0.6039, 0.8078, 0.3961), float3(0.6078, 0.8196, 0.3922),
                float3(0.6118, 0.8314, 0.3882), float3(0.6157, 0.8431, 0.3843), float3(0.6196, 0.8549, 0.3804), float3(0.6235, 0.8667, 0.3765),
                float3(0.6275, 0.8784, 0.3725), float3(0.6314, 0.8902, 0.3686), float3(0.6353, 0.9020, 0.3647), float3(0.6392, 0.9137, 0.3608),
                float3(0.6431, 0.9255, 0.3569), float3(0.6471, 0.9373, 0.3529), float3(0.6510, 0.9490, 0.3490), float3(0.6549, 0.9608, 0.3451),
                float3(0.6588, 0.9725, 0.3412), float3(0.6627, 0.9843, 0.3373), float3(0.6667, 0.9961, 0.3333), float3(0.6706, 0.0039, 0.3294),
                float3(0.6745, 0.0157, 0.3255), float3(0.6784, 0.0275, 0.3216), float3(0.6824, 0.0392, 0.3176), float3(0.6863, 0.0510, 0.3137),
                float3(0.6902, 0.0627, 0.3098), float3(0.6941, 0.0745, 0.3059), float3(0.6980, 0.0863, 0.3020), float3(0.7020, 0.0980, 0.2980),
                float3(0.7059, 0.1098, 0.2941), float3(0.7098, 0.1216, 0.2902), float3(0.7137, 0.1333, 0.2863), float3(0.7176, 0.1451, 0.2824),
                float3(0.7216, 0.1569, 0.2784), float3(0.7255, 0.1686, 0.2745), float3(0.7294, 0.1804, 0.2706), float3(0.7333, 0.1922, 0.2667),
                float3(0.7373, 0.2039, 0.2627), float3(0.7412, 0.2157, 0.2588), float3(0.7451, 0.2275, 0.2549), float3(0.7490, 0.2392, 0.2510),
                float3(0.7529, 0.2510, 0.2471), float3(0.7569, 0.2627, 0.2431), float3(0.7608, 0.2745, 0.2392), float3(0.7647, 0.2863, 0.2353),
                float3(0.7686, 0.2980, 0.2314), float3(0.7725, 0.3098, 0.2275), float3(0.7765, 0.3216, 0.2235), float3(0.7804, 0.3333, 0.2196),
                float3(0.7843, 0.3451, 0.2157), float3(0.7882, 0.3569, 0.2118), float3(0.7922, 0.3686, 0.2078), float3(0.7961, 0.3804, 0.2039),
                float3(0.8000, 0.3922, 0.2000), float3(0.8039, 0.4039, 0.1961), float3(0.8078, 0.4157, 0.1922), float3(0.8118, 0.4275, 0.1882),
                float3(0.8157, 0.4392, 0.1843), float3(0.8196, 0.4510, 0.1804), float3(0.8235, 0.4627, 0.1765), float3(0.8275, 0.4745, 0.1725),
                float3(0.8314, 0.4863, 0.1686), float3(0.8353, 0.4980, 0.1647), float3(0.8392, 0.5098, 0.1608), float3(0.8431, 0.5216, 0.1569),
                float3(0.8471, 0.5333, 0.1529), float3(0.8510, 0.5451, 0.1490), float3(0.8549, 0.5569, 0.1451), float3(0.8588, 0.5686, 0.1412),
                float3(0.8627, 0.5804, 0.1373), float3(0.8667, 0.5922, 0.1333), float3(0.8706, 0.6039, 0.1294), float3(0.8745, 0.6157, 0.1255),
                float3(0.8784, 0.6275, 0.1216), float3(0.8824, 0.6392, 0.1176), float3(0.8863, 0.6510, 0.1137), float3(0.8902, 0.6627, 0.1098),
                float3(0.8941, 0.6745, 0.1059), float3(0.8980, 0.6863, 0.1020), float3(0.9020, 0.6980, 0.0980), float3(0.9059, 0.7098, 0.0941),
                float3(0.9098, 0.7216, 0.0902), float3(0.9137, 0.7333, 0.0863), float3(0.9176, 0.7451, 0.0824), float3(0.9216, 0.7569, 0.0784),
                float3(0.9255, 0.7686, 0.0745), float3(0.9294, 0.7804, 0.0706), float3(0.9333, 0.7922, 0.0667), float3(0.9373, 0.8039, 0.0627),
                float3(0.9412, 0.8157, 0.0588), float3(0.9451, 0.8275, 0.0549), float3(0.9490, 0.8392, 0.0510), float3(0.9529, 0.8510, 0.0471),
                float3(0.9569, 0.8627, 0.0431), float3(0.9608, 0.8745, 0.0392), float3(0.9647, 0.8863, 0.0353), float3(0.9686, 0.8980, 0.0314),
                float3(0.9725, 0.9098, 0.0275), float3(0.9765, 0.9216, 0.0235), float3(0.9804, 0.9333, 0.0196), float3(0.9843, 0.9451, 0.0157),
                float3(0.9882, 0.9569, 0.0118), float3(0.9922, 0.9686, 0.0078), float3(0.9961, 0.9804, 0.0039), float3(1.0000, 0.9922, 0.0000)
            };
            static const int IFS_N = 2;
            static const int IFS_MAXD = 14;
            static const float3 IFS_C = float3(0.0766395747, 0.0075611842, 0.246550966);
            static const float IFS_R = 0.923397825;
            static const float IFS_S0 = 1.0;
            static const float IFS_CMEAN = 0.5;
            static const int FLAME_DEPTH = 12;
            static const float FLAME_LEAF = 0.003;
            static const int FLAME_NODES = 400;
            static const float FLAME_LOD = 0.3;

            // q -> the point in child i's frame: the INVERSE of map i
            float3 flame_inv(int i, float3 q) {
                if (i == 0) return float3(1.66666667*q.x - 0.666666667, 1.66666667*q.y, 1.66666667*q.z - 0.166666667);
                return float3(2.0*q.y - 0.4, -2.0*q.x - 0.6, 2.0*q.z);
            }
            // x = map i's ratio (its smallest stretch), y = speed x colour, z = 1 - speed
            float3 flame_map(int i) {
                if (i == 0) return float3(0.6, 0.0, 0.7);
                return float3(0.5, 0.3, 0.7);
            }
            // x = the distance (a lower bound, never over the true one), y = the colour index source
            float2 flame_walk(float3 g) {
                float3 q = float3(g.x, -g.y, g.z);
                float s = IFS_S0;
                float best = 1.0e20;
                float bc = IFS_CMEAN;
                float3 LQ[15];      // per level: the point in the node's frame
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
                float3 c; float3 nq; float3 mp; float b; float nb; int nx; int i; int o;
                [loop] while (lev >= 0) {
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
                        c = float3(1.66666667*q.x - 0.666666667, 1.66666667*q.y, 1.66666667*q.z - 0.166666667);
                        b = 0.6*s*(length(c - IFS_C) - IFS_R); LC[o + 0] = b;
                        if (b < nb) { nb = b; nx = 0; nq = c; }
                        c = float3(2.0*q.y - 0.4, -2.0*q.x - 0.6, 2.0*q.z);
                        b = 0.5*s*(length(c - IFS_C) - IFS_R); LC[o + 1] = b;
                        if (b < nb) { nb = b; nx = 1; nq = c; }
                        LK[lev] = 0; LG[lev] = nx;
                        if (nb >= best) { lev--; continue; }
                    } else {
                        // back at an opened node: its next child that can still be nearer
                        o = lev*IFS_N;
                        [loop] while (LK[lev] < IFS_N) {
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
                    [loop] for (l = 0; l < lev; l++) {
                        [loop] for (i = LK[l]; i < IFS_N; i++) {
                            if (i != LG[l]) { lb = min(lb, LC[l*IFS_N + i]); }
                        }
                    }
                    lb = max(lb, max(0.25*FLAME_LEAF, 1.0e-4*IFS_R*IFS_S0));
                    if (lb < best) { best = lb; }
                }
                return float2(best, bc);
            }

            // the flame's colour rule: the walk's index through the final xform's c_a*c + c_b,
            // read in the flame's palette -- all 256 entries, baked (no texture)
            float3 flame_palette(float ci) {
                float t = clamp(1.0*ci + 0.0, 0.0, 1.0)*255.0;
                int i = int(min(t, 254.0));
                return lerp(FLAME_PAL[i], FLAME_PAL[i + 1], t - float(i));
            }

            struct appdata { float4 vertex : POSITION; };
            struct v2f { float4 pos : SV_POSITION; float3 opos : TEXCOORD0; };

            v2f vert(appdata v)
            {
                v2f o2;
                float4 w = mul(unity_ObjectToWorld, v.vertex);
                o2.pos = mul(unity_MatrixVP, w);
                o2.opos = v.vertex.xyz;
                return o2;
            }

            float4 frag(v2f IN) : SV_Target
            {
                float3 ro = mul(unity_WorldToObject, float4(_WorldSpaceCameraPos, 1.0)).xyz;
                float3 rd = normalize(IN.opos - ro);
                float3 p = IN.opos;      // start on the bound mesh's surface
                float t = length(IN.opos - ro);
                float d = 1.0e20; float ci = 0.0; bool hit = false;
                int steps = (int)_Steps;
                float2 w2;
                [loop] for (int k = 0; k < steps; k++) {
                    w2 = flame_walk(p);
                    d = w2.x - FLAME_THICK;
                    if (d < _Epsilon) { hit = true; ci = w2.y; break; }
                    t += d; p = ro + rd*t;
                    if (t > FLAME_FAR) break;
                }
                if (!hit) discard;
                // the flame's colour, lit by a headlight lambert from the field's gradient
                float e = max(_Epsilon, 1.0e-5);
                float3 nrm = normalize(float3(
                    flame_walk(p + float3(e, 0, 0)).x - flame_walk(p - float3(e, 0, 0)).x,
                    flame_walk(p + float3(0, e, 0)).x - flame_walk(p - float3(0, e, 0)).x,
                    flame_walk(p + float3(0, 0, e)).x - flame_walk(p - float3(0, 0, e)).x));
                float3 col = flame_palette(ci)*(0.35 + 0.65*max(0.0, dot(nrm, -rd)));
                return float4(col, 1.0);
            }
            ENDHLSL
        }
    }
}
