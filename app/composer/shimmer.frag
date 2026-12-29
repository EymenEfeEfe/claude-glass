#version 440
// Light that flows around a rounded rectangle, like Siri on the Mac.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 frag;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float amount;   // 0..1
    float warm;     // 1: steady orange, something waits for the user
    float time;
    float radius;
    float margin;   // room around the shape
    vec2 size;
};
// Blue, violet, pink, orange, cyan and back. No arrays: old GLSL has none that are constant.
vec3 wheel(float t) {
    t = fract(t) * 5.0;
    vec3 blue = vec3(0.04, 0.52, 1.0), violet = vec3(0.55, 0.36, 1.0), pink = vec3(1.0, 0.25, 0.62);
    vec3 orange = vec3(1.0, 0.58, 0.18), cyan = vec3(0.20, 0.80, 0.95);
    vec3 c = mix(blue, violet, smoothstep(0.0, 1.0, t));
    c = mix(c, pink, smoothstep(1.0, 2.0, t));
    c = mix(c, orange, smoothstep(2.0, 3.0, t));
    c = mix(c, cyan, smoothstep(3.0, 4.0, t));
    return mix(c, blue, smoothstep(4.0, 5.0, t));
}
void main() {
    vec2 p = qt_TexCoord0 * size - size * 0.5;
    vec2 h = size * 0.5 - margin;
    vec2 q = abs(p) - h + radius;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
    float a = atan(p.y / h.y, p.x / h.x) / 6.2831853;
    vec3 c = mix(wheel(a + time * 0.11), vec3(1.0, 0.62, 0.10), warm);
    // Two slow waves make the band swell in some places and thin out in others.
    float swell = 0.62 + 0.38 * sin(6.2831853 * (a * 2.0 - time * 0.23)) * sin(6.2831853 * (a + time * 0.17) + 1.3);
    swell = mix(swell, 0.8, warm);
    float outer = d > 0.0 ? exp(-d / (4.0 + 11.0 * swell)) * 0.85 : exp(d / 7.0) * 0.55;
    float core = smoothstep(2.4, 0.0, abs(d + 0.6));
    float edge = smoothstep(0.0, 10.0, margin - d);
    float s = clamp(outer * (0.45 + 0.55 * swell) + core * 0.75, 0.0, 1.0) * edge * amount * qt_Opacity;
    frag = vec4(mix(c, vec3(1.0), core * 0.35) * s, s * 0.85);
}
