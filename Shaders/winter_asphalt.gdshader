shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 world_pos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.7, 289.3))) * 15731.743); }
float noise(vec2 p) {
    vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
    float grain = noise(world_pos.xz * 5.5) * 0.10 + noise(world_pos.xz * 19.0) * 0.035;
    float rut_a = exp(-pow((abs(world_pos.x) - 0.78) * 5.0, 2.0));
    float rut_b = exp(-pow((abs(world_pos.x) - 1.62) * 4.5, 2.0));
    float packed_snow = max(rut_a, rut_b) * 0.13;
    vec3 asphalt = vec3(0.105, 0.145, 0.19) * (0.78 + grain);
    ALBEDO = mix(asphalt, vec3(0.24, 0.29, 0.34), packed_snow);
    ROUGHNESS = 0.9;
    METALLIC = 0.02;
}
