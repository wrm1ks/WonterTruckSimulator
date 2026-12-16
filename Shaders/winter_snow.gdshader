shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 world_pos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
    float grain = noise(world_pos.xz * 1.8) * 0.035 + noise(world_pos.xz * 8.0) * 0.012;
    float wind = sin(world_pos.x * 0.12 + world_pos.z * 0.035) * 0.012;
    float shade = 0.94 + grain + wind;
    ALBEDO = vec3(0.79, 0.87, 0.94) * shade;
    ROUGHNESS = 0.96;
    METALLIC = 0.0;
}
