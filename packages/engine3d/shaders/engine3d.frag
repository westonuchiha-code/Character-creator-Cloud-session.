// Fragment shader of engine3d's GPU renderer.

uniform FragInfo {
  // rgb: the fog's colour.
  vec4 fog_color;
  // x: 1 with a texture; y: 0 solid, 1 clear filter, 2 clear cover,
  // 3 clear glint, 4 clear filter over a see-through background.
  vec4 mode;
  // The see-through surface: tint, cover, edge, shine (see Clear).
  vec4 clear;
}
frag_info;

uniform sampler2D tex;

in vec4 v_color;
in vec3 v_uvw;
in float v_fog;
in vec3 v_base;
in float v_edge;
in float v_glint;

out vec4 frag_color;

void main() {
  float mode = frag_info.mode.y;
  float keep = 1.0 - v_fog;
  // (One way out of main(): some Windows drivers refuse a shader that
  // samples a texture and returns early.)
  vec4 t = vec4(1.0);
  if (frag_info.mode.x > 0.5) {
    // (Its full size only, as the Classic renderer: no smaller copies.)
    t = textureLod(tex, v_uvw.xy / v_uvw.z, 0.0);
    if (mode < 0.5 && t.a < 0.5) {
      discard;
    }
  }
  if (mode > 2.5 && mode < 3.5) {
    // Clear glint: white added where the sun reflects, and along the rims.
    float g = clamp(frag_info.clear.w * (v_glint + v_edge * 0.2) * keep, 0.0,
                    1.0);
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
    vec3 c = v_color.rgb * t.rgb;
    c += (vec3(1.0) - c) * (v_edge * 0.5);
    float a = clamp((frag_info.clear.y + frag_info.clear.z * v_edge) * keep,
                    0.0, 1.0) *
              t.a;
    frag_color = vec4(clamp(c, 0.0, 1.0) * a, a);
  } else if (mode > 0.5) {
    // Clear filter: multiplies what shows through by its colour (and its
    // texture's; the texture's see-through texels leave it out).
    float a = clamp(frag_info.clear.x * keep, 0.0, 1.0) * t.a;
    frag_color = vec4(mix(vec3(1.0), v_base * t.rgb, a), 1.0);
  } else {
    vec3 c = v_color.rgb * t.rgb;
    frag_color = vec4(mix(c, frag_info.fog_color.rgb, v_fog), 1.0);
  }
}
