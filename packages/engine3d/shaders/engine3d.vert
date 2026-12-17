// Vertex shader of engine3d's GPU renderer: per-vertex lighting and fog,
// like the Classic renderer, plus the PS1 look's snapped corners and
// affine textures. With lighting per pixel (the clean look) it hands the
// fragment shader the corner's world position, normal and depth instead.

uniform FrameInfo {
  // Camera projection times view.
  mat4 view_proj;
  mat4 view;
  // rgb ambient light.
  vec4 ambient;
  // xyz: the way sunlight travels (world space).
  vec4 sun_dir;
  vec4 sun_color;
  // x: fog start, y: fog end (view distance), z: 1 with fog on.
  vec4 fog;
  // x, y: target size in pixels; z: snap step in pixels (0: off);
  // w: 1 for affine (PS1) textures.
  vec4 snap;
  // x: point lights in use (up to 32); y: 1 with lighting on;
  // z: 1 with lighting and fog per pixel (the fragment shader's).
  vec4 lights;
  // xyz: position, w: range.
  vec4 light_pos[32];
  // rgb: colour times intensity.
  vec4 light_color[32];
  // xyz: the camera's position.
  vec4 eye_pos;
}
frame_info;

uniform ObjectInfo {
  mat4 model;
  // rgb: the surface's colour.
  vec4 color;
  // x: lit, y: fogged, z: metres nearer the camera in the depth test,
  // w: 1 for a see-through surface (its rims and glint are worked out).
  vec4 flags;
}
object_info;

in vec3 position;
in vec3 normal;
in vec2 uv;
in vec4 color;

out vec4 v_color;
out vec3 v_uvw;
out float v_fog;
// See-through surfaces: the surface's own colour (unlit), how much the
// corner turns away from the view (0 facing it, 1 edge on) and the sun's
// glint on it.
out vec3 v_base;
out float v_edge;
out float v_glint;
// Lighting per pixel: the corner in the world, its normal, its distance
// ahead of the camera, and x: lit, y: fogged.
out vec3 v_world;
out vec3 v_normal;
out float v_depth;
out vec2 v_flags;

void main() {
  vec4 world = object_info.model * vec4(position, 1.0);
  vec4 clip = frame_info.view_proj * world;
  vec4 eye = frame_info.view * world;

  bool per_pixel = frame_info.lights.z > 0.5;
  v_world = world.xyz;
  v_normal = mat3(object_info.model) * normal;
  v_depth = -eye.z;
  v_flags = vec2(object_info.flags.x > 0.5 && frame_info.lights.y > 0.5
                     ? 1.0
                     : 0.0,
                 object_info.flags.y > 0.5 && frame_info.fog.z > 0.5 ? 1.0
                                                                       : 0.0);

  // Lighting (world space; uniform scale assumed, as in the Classic one).
  vec3 light = vec3(1.0);
  if (!per_pixel && object_info.flags.x > 0.5 && frame_info.lights.y > 0.5) {
    vec3 n = normalize(mat3(object_info.model) * normal + vec3(1e-9));
    float d = max(0.0, -dot(n, frame_info.sun_dir.xyz));
    light = frame_info.ambient.rgb + frame_info.sun_color.rgb * d;
    int count = int(frame_info.lights.x + 0.5);
    for (int i = 0; i < 32; i++) {
      if (i >= count) {
        break;
      }
      vec3 to = frame_info.light_pos[i].xyz - world.xyz;
      float dist = length(to) + 1e-6;
      float r = dist / frame_info.light_pos[i].w;
      float k = max(0.0, dot(n, to) / dist) / (1.0 + r * r * 4.0);
      light += frame_info.light_color[i].rgb * k;
    }
  }
  v_color = vec4(clamp(object_info.color.rgb * light * color.rgb, 0.0, 1.0),
                 1.0);

  // See-through surfaces, as the Classic renderer works them out.
  v_base = object_info.color.rgb;
  v_edge = 0.0;
  v_glint = 0.0;
  if (!per_pixel && object_info.flags.w > 0.5) {
    vec3 n = mat3(object_info.model) * normal;
    float nl = length(n);
    vec3 to_eye = frame_info.eye_pos.xyz - world.xyz;
    float el = length(to_eye);
    if (nl > 1e-9 && el > 1e-9) {
      n /= nl;
      to_eye /= el;
      float c = dot(n, to_eye);
      if (c < 0.0) {
        // (Its back, seen through it or double-sided.)
        c = -c;
        n = -n;
      }
      float t = 1.0 - c;
      v_edge = t * t;
      vec3 h = normalize(to_eye - frame_info.sun_dir.xyz + vec3(1e-9));
      float k = max(0.0, dot(n, h));
      float k2 = k * k;
      float k4 = k2 * k2;
      v_glint = k4 * k4 * k4;
    }
  }

  v_fog = 0.0;
  if (frame_info.fog.z > 0.5 && object_info.flags.y > 0.5) {
    v_fog = clamp((-eye.z - frame_info.fog.x) /
                      max(0.001, frame_info.fog.y - frame_info.fog.x),
                  0.0, 1.0);
  }

  // Depth nudge: the depth this corner would have this much nearer.
  // Moving it [bias] towards the eye scales its place from the eye by
  // k, so its w becomes k * clip.w and its depth nearer.z / nearer.w;
  // with the corner's own w kept that is clip.z = nearer.z / k. (Never
  // divided by nearer.w: behind the camera it is negative, and a
  // triangle reaching there lost its clipped part near the camera.)
  float bias = object_info.flags.z;
  if (bias != 0.0) {
    vec3 to_eye = frame_info.eye_pos.xyz - world.xyz;
    float dist = length(to_eye);
    if (dist > 1e-6) {
      float k = max(1e-3, (dist - bias) / dist);
      vec4 nearer =
          frame_info.view_proj * vec4(world.xyz + to_eye / dist * bias, 1.0);
      float nudged = nearer.z / k;
      if (bias < 0.0) {
        // Ground layers (-1, -2: a bias below 0) go back in proportion
        // to their distance ([bias] metres a metre away): one step in
        // clip z for the whole node, which holds at every pixel of a
        // big triangle (a nudge worked out at the corners fades across
        // it and loses the layers' order by the camera).
        nudged = clip.z + (nudged - clip.z) * (dist - bias);
      }
      clip.z = nudged;
    }
  }

  // PS1 wobble: corners snapped to the low-resolution pixel grid.
  float step = frame_info.snap.z;
  if (step > 0.0 && clip.w > 0.0) {
    vec2 px = (clip.xy / clip.w * 0.5 + 0.5) * frame_info.snap.xy;
    px = floor(px / step + 0.5) * step;
    clip.xy = (px / frame_info.snap.xy * 2.0 - 1.0) * clip.w;
  }

  // Affine textures: interpolated straight across the screen.
  float w = frame_info.snap.w > 0.5 ? clip.w : 1.0;
  v_uvw = vec3(uv * w, w);
  gl_Position = clip;
}
