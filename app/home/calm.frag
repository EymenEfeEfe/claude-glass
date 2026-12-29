#version 440
// The blurred painting, darkened, fading out softly on all sides.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 frag;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 origin;
    vec2 extent;
    vec2 frame;
};
layout(binding = 1) uniform sampler2D soft;
void main() {
    vec2 p = abs(qt_TexCoord0 * 2.0 - 1.0);
    float a = (1.0 - smoothstep(0.35, 1.0, p.x)) * (1.0 - smoothstep(0.15, 1.0, p.y));
    vec3 c = texture(soft, (origin + qt_TexCoord0 * extent) / frame).rgb * 0.34;
    a *= 0.9 * qt_Opacity;
    frag = vec4(c * a, a);
}
