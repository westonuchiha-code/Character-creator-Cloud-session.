// Fragment shader of engine3d's GPU renderer. Lighting and fog come from
// the corners (the PS1 look), or are worked out here for each pixel (the
// clean "Dreamcast 2" look: LightInfo.lights.z = 1).

uniform FragInfo {
  // rgb: the fog's colour.
  vec4 fog_color;
  // x: 1 with a texture; y: 0 solid, 1 clear filter, 2 clear cover,
  // 3 clear glint, 4 clear filter over a see-through background;
  // z: 1 when the texture has smaller copies (mip levels) to use;
  // w: 1 for a glowing clear surface (Clear.glow).
  vec4 mode;
  // The see-through surface: tint, cover, edge, shine (see Clear).
  vec4 clear;
}
frag_info;

// The frame's lights, for lighting per pixel.
uniform LightInfo {
  // rgb ambient light.
  vec4 ambient;
  // xyz: the way sunlight travels (world space).
  vec4 sun_dir;
  vec4 sun_color;
  // x: fog start, y: fog end (distance ahead of the camera).
  vec4 fog;
  // x: point lights in use (up to 64); z: 1 with lighting per pixel;
  // y: 0 lighting off, 1 on, 2 on with bright light keeping its colour
  // (RenderOptions.keepHue); w: lights from far away beside the sun in
  // use (up to 4).
  vec4 lights;
  // xyz: position, w: range.
  vec4 light_pos[64];
  // rgb: colour times intensity; w: the cosine of a spotlight's whole
  // beam (its inner angle).
  vec4 light_color[64];
  // xyz: the way a spotlight's light travels; w: the cosine of its
  // beam's edge (its outer angle; -2: not a spotlight, light all round).
  vec4 light_dir[64];
  // Lights from far away beside the sun (lights.w of them, up to 4):
  // xyz: the way the light travels; rgb: colour times intensity.
  vec4 more_dir[4];
  vec4 more_color[4];
  // The rim along things' edges: rgb colour times intensity (0: none),
  // w: its power; xyz: the way its light travels, w: 1 with a direction.
  vec4 rim_color;
  vec4 rim_dir;
  // xyz: the camera's position.
  vec4 eye_pos;
}
light_info;

uniform sampler2D tex;

in vec4 v_color;
in vec3 v_uvw;
in float v_fog;
in vec3 v_base;
in float v_edge;
in float v_glint;
in vec3 v_world;
in vec3 v_normal;
in float v_depth;
in vec2 v_flags;

out vec4 frag_color;

void main() {
  float mode = frag_info.mode.y;
  vec3 shade = v_color.rgb;
  float fog = v_fog;
  float edge = v_edge;
  float glint = v_glint;
  if (light_info.lights.z > 0.5) {
    // Per pixel: the same sums as the corners' (and the Classic
    // renderer's), here, with a fog that eases in and out.
    fog = 0.0;
    if (v_flags.y > 0.5) {
      float f = clamp((v_depth - light_info.fog.x) /
                          max(0.001, light_info.fog.y - light_info.fog.x),
                      0.0, 1.0);
      fog = f * f * (3.0 - 2.0 * f);
    }
    float nl = length(v_normal);
    vec3 n = nl > 1e-9 ? v_normal / nl : vec3(0.0);
    if (v_flags.x > 0.5) {
      float d = max(0.0, -dot(n, light_info.sun_dir.xyz));
      vec3 light = light_info.ambient.rgb + light_info.sun_color.rgb * d;
      int count = int(light_info.lights.x + 0.5);
      for (int i = 0; i < 64; i++) {
        if (i >= count) {
          break;
        }
        vec3 to = light_info.light_pos[i].xyz - v_world;
        float dist = length(to) + 1e-6;
        float r = dist / light_info.light_pos[i].w;
        float k = max(0.0, dot(n, to) / dist) / (1.0 + r * r * 4.0);
        vec4 cone = light_info.light_dir[i];
        float inner = light_info.light_color[i].w;
        k *= clamp((dot(-to / dist, cone.xyz) - cone.w) /
                       max(1e-4, inner - cone.w),
                   0.0, 1.0);
        light += light_info.light_color[i].rgb * k;
      }
      int more = int(light_info.lights.w + 0.5);
      for (int i = 0; i < 4; i++) {
        if (i >= more) {
          break;
        }
        light += light_info.more_color[i].rgb *
                 max(0.0, -dot(n, light_info.more_dir[i].xyz));
      }
      if (dot(light_info.rim_color.rgb, vec3(1.0)) > 0.0) {
        vec3 e = normalize(light_info.eye_pos.xyz - v_world + vec3(1e-9));
        float f = 1.0 - clamp(dot(n, e), 0.0, 1.0);
        float rk = pow(f, light_info.rim_color.w);
        if (light_info.rim_dir.w > 0.5) {
          rk *= clamp(-dot(n, light_info.rim_dir.xyz) * 0.7 + 0.3, 0.0, 1.0);
        }
        light += light_info.rim_color.rgb * rk;
      }
      shade = v_color.rgb * light;
      if (light_info.lights.y > 1.5) {
        // (Over-lit: all three brought down together, its colour kept.)
        shade /= max(1.0, max(shade.r, max(shade.g, shade.b)));
      }
      shade = clamp(shade, 0.0, 1.0);
    }
    if (mode > 0.5) {
      // See-through surfaces' rims and glint, per pixel.
      vec3 to_eye = light_info.eye_pos.xyz - v_world;
      float el = length(to_eye);
      edge = 0.0;
      glint = 0.0;
      if (nl > 1e-9 && el > 1e-9) {
        to_eye /= el;
        float c = dot(n, to_eye);
        vec3 m = n;
        if (c < 0.0) {
          c = -c;
          m = -n;
        }
        float t = 1.0 - c;
        edge = t * t;
        vec3 h = normalize(to_eye - light_info.sun_dir.xyz + vec3(1e-9));
        float k = max(0.0, dot(m, h));
        float k2 = k * k;
        float k4 = k2 * k2;
        glint = k4 * k4 * k4;
      }
    }
  }
  float keep = 1.0 - fog;
  // (One way out of main(): some Windows drivers refuse a shader that
  // samples a texture and returns early.)
  vec4 t = vec4(1.0);
  if (frag_info.mode.x > 0.5) {
    if (frag_info.mode.z > 0.5) {
      // Its smaller copies far away, blended (the clean look).
      t = texture(tex, v_uvw.xy / v_uvw.z);
    } else {
      // (Its full size only, as the Classic renderer: no smaller copies.)
      t = textureLod(tex, v_uvw.xy / v_uvw.z, 0.0);
    }
    if (mode < 0.5 && t.a < 0.5) {
      discard;
    }
    if (t.a > 0.0) {
      // (A picture's part see-through texels have their colour stored
      // times that: given back whole here. A cut-out's edge would have a
      // dark line along it otherwise, and a see-through surface, which
      // takes its picture's alpha below, would take it twice: soft white
      // smoke drawn grey.)
      t.rgb /= t.a;
    }
  }
  if (mode > 2.5 && mode < 3.5) {
    // Clear glint: white added where the sun reflects, and along the rims.
    float g = clamp(frag_info.clear.w * (glint + edge * 0.2) * keep, 0.0, 1.0);
    frag_color = vec4(g, g, g, g);
  } else if (mode > 3.5) {
    // Clear filter where nothing is behind: its own colour, tint of the
    // way (premultiplied; blended under what is there).
    vec3 c = v_base * t.rgb;
    float a = clamp(frag_info.clear.x * keep, 0.0, 1.0) * t.a;
    frag_color = vec4(c * a, a);
  } else if (mode > 1.5) {
    // Clear cover: its own lit colour, lighter toward the rims, over what
    // shows through; more of it at glancing angles.
    vec3 c = shade * t.rgb;
    // (A glowing surface, mode.w = 1: its own colour only, added.)
    c += (vec3(1.0) - c) * (edge * 0.5) * (1.0 - frag_info.mode.w);
    float a =
        clamp((frag_info.clear.y + frag_info.clear.z * edge) * keep, 0.0, 1.0) *
        t.a;
    frag_color = vec4(clamp(c, 0.0, 1.0) * a, a);
  } else if (mode > 0.5) {
    // Clear filter: multiplies what shows through by its colour (and its
    // texture's; the texture's see-through texels leave it out).
    float a = clamp(frag_info.clear.x * keep, 0.0, 1.0) * t.a;
    frag_color = vec4(mix(vec3(1.0), v_base * t.rgb, a), 1.0);
  } else {
    vec3 c = shade * t.rgb;
    frag_color = vec4(mix(c, frag_info.fog_color.rgb, fog), 1.0);
  }
}
