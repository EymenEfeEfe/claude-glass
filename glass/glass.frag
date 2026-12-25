#version 440
// Liquid Glass: up to six rounded shapes fused by a smooth union, refracting a screen snapshot.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float lens;        // 0 = not there, 1 = fully formed
    float frost;       // 0 = clear, 1 = fully blurred centre
    float dim;         // darkening for legibility
    float bend;        // refraction strength in px
    float bevel;       // width of the curved edge in px
    float fuse;        // smooth union radius in px
    float glow;        // 0..1 press glow at the pointer
    float ready;       // 1 when the snapshot exists
    vec2 size;         // item size
    vec2 origin;       // item position in the snapshot
    vec2 screen;       // snapshot size
    vec2 pointer;      // pointer position in the item, negative when absent
    vec4 tint;         // rgb + strength
    vec4 r0; vec4 r1; vec4 r2; vec4 r3; vec4 r4; vec4 r5;  // x, y, w, h
    vec4 radA;         // radii 0-3
    vec4 radB;         // radii 4-5
    float veil;        // even darkening on top of dim, for bright pictures
};
layout(binding = 1) uniform sampler2D sharp;
layout(binding = 2) uniform sampler2D soft;

float shape(vec2 p, vec4 r, float rad) {
    if (r.z < 1.0 || r.w < 1.0) return 1e4;
    vec2 h = r.zw * 0.5;
    rad = min(rad, min(h.x, h.y));
    vec2 q = abs(p - r.xy - h) - h + rad;
    vec2 m = max(q, 0.0);
    // Exponent above 2 gives Apple-like continuous corners; true circles stay circular.
    float n = mix(2.5, 2.0, smoothstep(0.75, 1.0, rad / min(h.x, h.y)));
    float corner = pow(pow(m.x, n) + pow(m.y, n) + 1e-6, 1.0 / n);
    return corner + min(max(q.x, q.y), 0.0) - rad;
}
float join(float a, float b) {
    float k = max(fuse, 0.001);
    float h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}
float field(vec2 p) {
    float d = shape(p, r0, radA.x);
    d = join(d, shape(p, r1, radA.y));
    d = join(d, shape(p, r2, radA.z));
    d = join(d, shape(p, r3, radA.w));
    d = join(d, shape(p, r4, radB.x));
    return join(d, shape(p, r5, radB.y));
}
vec3 backdrop(vec2 p, float f) {
    vec2 uv = clamp((p + origin) / screen, vec2(0.0005), vec2(0.9995));
    return mix(texture(sharp, uv).rgb, texture(soft, uv).rgb, f);
}
void main() {
    vec2 p = qt_TexCoord0 * size;
    float d = field(p);
    float cover = smoothstep(0.75, -0.75, d);

    // Soft contact shadow plus a wide ambient one, only outside the glass.
    float s1 = exp(-max(field(p - vec2(0.0, 2.0)), 0.0) * 0.22) * 0.16;
    float s2 = exp(-max(field(p - vec2(0.0, 10.0)), 0.0) * 0.055) * 0.20;
    float shadow = (s1 + s2) * lens;

    if (cover <= 0.0) {
        fragColor = vec4(0.0, 0.0, 0.0, shadow) * qt_Opacity;
        return;
    }
    vec2 e = vec2(1.0, 0.0);
    vec2 g = vec2(field(p + e.xy) - field(p - e.xy), field(p + e.yx) - field(p - e.yx));
    vec2 n = g / max(length(g), 1e-4);

    // Convex edge: slope is steepest at the rim and flat past the bevel.
    float t = clamp(-d / bevel, 0.0, 1.0);
    float u = 1.0 - t;
    float curve = 1.0 - sqrt(max(1.0 - u * u, 0.0));
    float push = curve * bend * lens;

    float f = frost * lens * mix(0.10, 1.0, smoothstep(0.15, 1.0, t));
    vec3 c;
    c.r = backdrop(p - n * push * 0.92, f).r;
    c.g = backdrop(p - n * push, f).g;
    c.b = backdrop(p - n * push * 1.08, f).b;

    float l = dot(c, vec3(0.213, 0.715, 0.072));
    c = mix(vec3(l), c, 1.0 + 0.35 * lens);
    // Brighter backdrops are held down more, so white text stays readable anywhere.
    float bright = dot(backdrop(p, 1.0), vec3(0.213, 0.715, 0.072));
    c = mix(c, vec3(0.06, 0.065, 0.08), lens * min(dim * mix(0.45, 1.35, bright), 0.86));
    c = mix(c, vec3(0.05, 0.05, 0.06), lens * veil);
    c = mix(c, tint.rgb * (0.75 + 0.35 * l), tint.a * lens);
    c += lens * 0.035;
    c = mix(vec3(0.16, 0.17, 0.20), c, ready);

    // Light from the upper left catches the rim there and, weaker, on the far side.
    vec2 L = normalize(vec2(-0.55, -0.83));
    float a = dot(n, L);
    float facing = 0.16 + 0.84 * pow(max(a, 0.0), 1.6) + 0.55 * pow(max(-a, 0.0), 2.2);
    // Where two shapes merge the field has no clear direction; keep that neck from flaring.
    float firm = smoothstep(0.9, 1.9, length(g));
    float rim = smoothstep(-1.8, -0.7, d) * facing * firm;
    float sheen = pow(u, 3.0) * facing * firm * 0.18;
    float near = 0.0;
    if (pointer.x > -500.0) near = exp(-length(p - pointer) / 90.0);
    rim += smoothstep(-2.2, -0.7, d) * near * 0.7;
    c += (rim * 0.62 + sheen) * lens;
    c += glow * exp(-length(p - pointer) / 110.0) * 0.30 * lens;

    float alpha = cover * mix(lens * 0.8, 1.0, ready);
    vec4 o = vec4(clamp(c, 0.0, 1.0) * alpha, alpha);
    o.a += shadow * (1.0 - cover);
    fragColor = o * qt_Opacity;
}
