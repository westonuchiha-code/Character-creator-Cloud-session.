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
  // x: point lights in use (up to 32); y: 1 with lighting on, 2 with
  // bright light keeping its colour too (RenderOptions.keepHue);
  // w: lights from far away beside the sun in use (up to 4);
  // z: 1 with lighting and fog per pixel (the fragment shader's).
  vec4 lights;
  // xyz: position, w: range.
  vec4 light_pos[32];
  // rgb: colour times intensity; w: the cosine of a spotlight's whole
  // beam (its inner angle).
  vec4 light_color[32];
  // xyz: the way a spotlight's light travels; w: the cosine of its
  // beam's edge (its outer angle; -2: not a spotlight, light all round).
  vec4 light_dir[32];
  // Lights from far away beside the sun (lights.w of them, up to 4):
  // xyz: the way the light travels; rgb: colour times intensity.
  vec4 more_dir[4];
  vec4 more_color[4];
  // The rim along things' edges: rgb colour times intensity (0: none),
  // w: its power; xyz: the way its light travels, w: 1 with a direction.
  vec4 rim_color;
  vec4 rim_dir;
  // xyz: the camera's position; w: clip z at the camera itself (the
  // projection's own offset, below 0: what a depth nudge is made of).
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
      vec4 cone = frame_info.light_dir[i];
      float inner = frame_info.light_color[i].w;
      k *= clamp((dot(-to / dist, cone.xyz) - cone.w) /
                     max(1e-4, inner - cone.w),
                 0.0, 1.0);
      light += frame_info.light_color[i].rgb * k;
    }
    int more = int(frame_info.lights.w + 0.5);
    for (int i = 0; i < 4; i++) {
      if (i >= more) {
        break;
      }
      light += frame_info.more_color[i].rgb *
               max(0.0, -dot(n, frame_info.more_dir[i].xyz));
    }
    if (dot(frame_info.rim_color.rgb, vec3(1.0)) > 0.0) {
      vec3 e = normalize(frame_info.eye_pos.xyz - world.xyz + vec3(1e-9));
      float f = 1.0 - clamp(dot(n, e), 0.0, 1.0);
      float rk = pow(f, frame_info.rim_color.w);
      if (frame_info.rim_dir.w > 0.5) {
        rk *= clamp(-dot(n, frame_info.rim_dir.xyz) * 0.7 + 0.3, 0.0, 1.0);
      }
      light += frame_info.rim_color.rgb * rk;
    }
  }
  vec3 lit = object_info.color.rgb * light * color.rgb;
  if (frame_info.lights.y > 1.5) {
    // (Over-lit: all three brought down together, its colour kept.)
    lit /= max(1.0, max(lit.r, max(lit.g, lit.b)));
  }
  v_color = vec4(clamp(lit, 0.0, 1.0), 1.0);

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
  // Clip z is the eye's own (eye_pos.w: the same for every point) plus
  // a share of the depth, so nearer.z / k is clip.z plus that clip z of
  // the eye times (1 / k - 1): worked out so, exactly. (Never as the
  // difference of the two places' clip z: a hundred metres off that
  // difference is smaller than the numbers' own steps, and the nudge
  // became noise that speckled far ground layers through each other
  // and threw a far sky past the end of the view.)
  float bias = object_info.flags.z;
  float plain_z = clip.z;
  if (bias != 0.0) {
    float dist = length(frame_info.eye_pos.xyz - world.xyz);
    if (dist > 1e-6) {
      if (bias < 0.0) {
        // Ground layers (-1, -2: a bias below 0) go back in proportion
        // to their distance ([bias] metres a metre away): one step in
        // clip z for the whole node, which holds at every pixel of a
        // big triangle (a nudge worked out at the corners fades across
        // it and loses the layers' order by the camera).
        clip.z += frame_info.eye_pos.w * bias;
      } else {
        float k = max(1e-3, (dist - bias) / dist);
        clip.z += frame_info.eye_pos.w * (1.0 / k - 1.0);
      }
    }
  }

  // PS1 wobble: corners snapped to the low-resolution pixel grid.
  float step = frame_info.snap.z;
  if (step > 0.0 && clip.w > 0.0) {
    vec2 px = (clip.xy / clip.w * 0.5 + 0.5) * frame_info.snap.xy;
    px = floor(px / step + 0.5) * step;
    vec2 ndc = px / frame_info.snap.xy * 2.0 - 1.0;
    if (bias < 0.0) {
      // Ground layers: the corner's depth is its own plane's where it
      // was snapped to, not where it was. A plane's depth runs straight
      // across the screen, so every pixel of a snapped triangle then has
      // the depth of the ground it shows, and two layers in one plane,
      // cut differently (each snapping its own way), keep their order
      // far off by their nudge alone instead of speckling through.
      vec3 n = mat3(object_info.model) * normal;
      float nl = length(n);
      if (nl > 1e-9) {
        n /= nl;
        vec3 t1 = normalize(
            cross(n, abs(n.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
        vec3 t2 = cross(n, t1);
        vec4 a = frame_info.view_proj * vec4(t1, 0.0);
        vec4 b = frame_info.view_proj * vec4(t2, 0.0);
        vec4 c = frame_info.view_proj * world;
        // (the point of the plane, c + a u + b v, that lands on ndc)
        float a11 = a.x - ndc.x * a.w, a12 = b.x - ndc.x * b.w;
        float a21 = a.y - ndc.y * a.w, a22 = b.y - ndc.y * b.w;
        float r1 = ndc.x * c.w - c.x, r2 = ndc.y * c.w - c.y;
        float det = a11 * a22 - a12 * a21;
        float size = abs(a11 * a22) + abs(a12 * a21);
        if (abs(det) > 1e-4 * size && size > 1e-12) {
          float u = (r1 * a22 - a12 * r2) / det;
          float v = (a11 * r2 - r1 * a21) / det;
          vec4 q = c + a * u + b * v;
          // (edge on, the plane's point runs off: kept as it was)
          if (q.w > 1e-6 && u * u + v * v < c.w * c.w + 1.0) {
            clip.z = q.z / q.w * clip.w + (clip.z - plain_z);
          }
        }
      }
    }
    clip.xy = ndc * clip.w;
  }

  // Affine textures: interpolated straight across the screen.
  float w = frame_info.snap.w > 0.5 ? clip.w : 1.0;
  v_uvw = vec3(uv * w, w);
  gl_Position = clip;
}
