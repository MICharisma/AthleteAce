const HEADER = `#version 300 es
precision highp float;
precision highp int;
uniform mat4 u_matrix;
uniform vec3 u_eye;
uniform vec3 u_night;
uniform vec3 u_accent;
uniform vec4 u_wave; // centre and radius of the reveal
uniform float u_zones[32];
uniform highp sampler2D u_looks;
vec4 look(uint material, int column) { return texelFetch(u_looks, ivec2(column, int(material)), 0); }
`

export const HULL = {
  attributes: ["a_at", "a_look"],
  vertex: HEADER + `
in vec3 a_at;
in uvec4 a_look; // material, light, zone
out vec3 v_colour;
void main() {
  gl_Position = u_matrix * vec4(a_at, 1.0);
  vec4 hull = look(a_look.x, 3);
  float light = float(a_look.y) / 255.0;
  float shown = step(distance(a_at, u_wave.xyz), u_wave.w);
  vec3 colour = hull.rgb * (0.35 + 1.15 * light + hull.a) + u_accent * 0.16 * u_zones[a_look.z];
  v_colour = mix(u_night, colour, shown * exp(-distance(a_at, u_eye) / 260.0));
}`,
  fragment: `#version 300 es
precision highp float;
in vec3 v_colour;
out vec4 colour;
void main() { colour = vec4(v_colour, 1.0); }`
}

export const NODES = {
  attributes: ["a_at", "a_across", "a_up", "a_look", "a_kind"],
  vertex: HEADER + `
in vec4 a_at; // point, size
in vec3 a_across;
in vec3 a_up;
in uvec4 a_look; // material, light, seed, character
in uvec2 a_kind; // how it faces and which sizes it stands for, zone
uniform vec3 u_right;
uniform vec3 u_top;
uniform float u_focal;
uniform float u_reach;
uniform float u_aspect;
uniform float u_time;
out vec2 v_place;
out vec4 v_colour; // rgb, how much of it replaces the mark's own colour
flat out float v_layer;

float hash(float a, float b) { return fract(sin(a * 127.1 + b * 311.7) * 43758.5453); }

void main() {
  gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
  vec3 toEye = u_eye - a_at.xyz;
  float far = length(toEye);
  vec3 view = toEye / far;
  float size = a_at.w;

  float wave = u_wave.w - distance(a_at.xyz, u_wave.xyz);
  if (wave < 0.0) return;

  // Each size of node owns one band of distances. Neighbouring bands overlap a
  // little so that marks grow and shrink instead of popping.
  float reach = u_reach * size / far;
  float shown = 1.0;
  if ((a_kind.x & 8u) == 0u) shown *= smoothstep(0.85, 1.1, reach);
  if ((a_kind.x & 4u) == 0u) shown *= 1.0 - smoothstep(1.7, 2.2, reach);
  if (shown < 0.02 || size * u_focal / far < 1.2) return;

  vec4 first = look(a_look.x, 0), second = look(a_look.x, 1), third = look(a_look.x, 2);
  vec4 hull = look(a_look.x, 3), habits = look(a_look.x, 4);
  float lean = second.a;
  uint mode = a_kind.x & 3u;
  float seed = float(a_look.z) / 255.0;

  vec3 right = a_across, up = a_up;
  int stroke = -1;
  if (mode == 0u) {
    float facing = dot(cross(a_across, a_up), view);
    if ((a_kind.x & 16u) != 0u) facing = abs(facing);
    if (facing < 0.0) return;
    bool written = a_look.w > 0u;
    if (written) lean = 0.0;
    // Marks that stand up from a surface seen edge-on would pile up, so thin them.
    shown *= mix(1.0, smoothstep(0.0, 0.12, facing * 1.7 + 0.06 - hash(seed, 3.0)), lean);
    right = normalize(mix(a_across, u_right, lean));
    up = normalize(mix(a_up, u_top, lean));
  } else if (mode == 1u) {
    right = u_right;
    up = u_top;
  } else {
    // Pick the stroke nearest the line's slant on screen, then turn it the rest
    // of the way so neighbouring strokes join up.
    vec3 ahead = cross(u_top, u_right), end = a_across * size * 0.5 - toEye;
    vec2 slant = vec2(dot(end, u_right), dot(end, u_top)) / max(dot(end, ahead), 0.05)
      + vec2(dot(toEye, u_right), dot(toEye, u_top)) / max(-dot(toEye, ahead), 0.05);
    float quarter = atan(slant.y, slant.x) / 0.785398;
    stroke = int(floor(quarter + 0.5) + 8.0) % 4;
    float rest = (quarter - floor(quarter + 0.5)) * 0.785398;
    right = u_right * cos(rest) + u_top * sin(rest);
    up = u_top * cos(rest) - u_right * sin(rest);
  }

  float roll = seed;
  if (habits.x > 0.0) roll = hash(seed, floor(u_time * habits.x + seed * 61.0));
  float light = float(a_look.y) / 255.0;
  float glow = max(hull.a, u_zones[a_kind.y]);
  float level = clamp(light + glow * 0.5 + (roll - 0.5) * habits.z, 0.0, 0.999);
  int step = int(level * first.a);
  v_layer = a_look.w > 0u ? float(a_look.w) - 32.0 :
    stroke >= 0 ? look(a_look.x, 5)[stroke] :
    mode == 1u && habits.w >= 0.0 ? habits.w : look(a_look.x, 6 + step / 4)[step % 4];

  float edge = 1.0 - smoothstep(0.0, 9.0, wave);
  if (edge > 0.05) { // flicker through marks borrowed from any material
    float beat = floor(u_time * 14.0);
    uint other = uint(hash(seed, beat) * float(textureSize(u_looks, 0).y));
    int pick = int(hash(seed, beat + 0.5) * look(other, 0).a);
    v_layer = look(other, 6 + pick / 4)[pick % 4];
  }

  float tone = hash(seed, 7.0);
  vec3 colour = tone < 0.34 ? first.rgb : tone < 0.67 ? second.rgb : third.rgb;
  colour *= mix(0.32 + 0.72 * clamp(light + (roll - 0.5) * habits.z * 0.6, 0.0, 1.0), 1.25, hull.a);
  colour = mix(colour, u_accent * (0.7 + 0.6 * u_zones[a_kind.y]), smoothstep(0.0, 0.7, u_zones[a_kind.y]) * 0.92);
  colour = mix(colour, u_accent * 1.3, edge);
  colour = mix(u_night, colour, exp(-far / 260.0));
  v_colour = vec4(colour, max(third.a, max(edge, u_zones[a_kind.y] * 0.6)));

  vec2 corner = vec2(gl_VertexID & 1, gl_VertexID >> 1);
  v_place = vec2(corner.x, 1.0 - corner.y);
  vec2 reachOut = (corner - 0.5) * size * habits.y * mix(0.55, 1.0, shown);
  v_colour *= vec4(vec3(mix(0.4, 1.0, shown)), 1.0);
  vec3 at = a_at.xyz + right * reachOut.x * u_aspect + up * reachOut.y;
  gl_Position = u_matrix * vec4(at, 1.0);

  // Test depth a little nearer the eye, so marks sit on their own hull.
  float lift = min(size * mix(0.35, 1.3, mode == 0u ? lean : 1.0) + 0.01, far * 0.4);
  vec4 lifted = u_matrix * vec4(a_at.xyz + view * lift, 1.0);
  vec4 flatly = u_matrix * vec4(at + view * lift, 1.0);
  vec4 depth = mode == 0u && lean < 0.5 ? flatly : lifted;
  gl_Position.z = depth.z / depth.w * gl_Position.w;
}`,
  fragment: `#version 300 es
precision highp float;
precision highp sampler2DArray;
uniform sampler2DArray u_tiles;
in vec2 v_place;
in vec4 v_colour;
flat in float v_layer;
out vec4 colour;
void main() {
  vec4 mark = texture(u_tiles, vec3(v_place, v_layer));
  if (mark.a < 0.09) discard;
  float light = max(v_colour.r, max(v_colour.g, v_colour.b));
  vec3 own = mark.rgb / mark.a * (0.25 + 0.85 * light);
  colour = vec4(mix(own, v_colour.rgb, v_colour.a), 1.0) * mark.a;
}`
}

const SCREEN = `#version 300 es
out vec2 v_place;
void main() {
  vec2 corner = vec2(gl_VertexID & 1, gl_VertexID >> 1);
  v_place = corner;
  gl_Position = vec4(corner * 2.0 - 1.0, 0.0, 1.0);
}`

// Keep the brightest marks, blur them, and add them back as a glow.
export const BLOOM = {
  attributes: [],
  vertex: SCREEN,
  fragment: `#version 300 es
precision highp float;
uniform sampler2D u_image;
uniform vec2 u_blur;
uniform float u_floor;
uniform float u_gain;
in vec2 v_place;
out vec4 colour;
void main() {
  if (u_blur == vec2(0.0)) {
    vec3 bright = texture(u_image, v_place).rgb;
    float peak = max(bright.r, max(bright.g, bright.b));
    colour = vec4(bright * smoothstep(u_floor, u_floor + 0.25, peak) * u_gain, 1.0);
    return;
  }
  vec3 sum = texture(u_image, v_place).rgb * 0.227;
  float weights[4] = float[](0.194, 0.121, 0.054, 0.016);
  for (int i = 0; i < 4; i++) {
    vec2 away = u_blur * (float(i) + 1.0);
    sum += (texture(u_image, v_place + away).rgb + texture(u_image, v_place - away).rgb) * weights[i];
  }
  colour = vec4(sum, 1.0);
}`
}
