// Fragment shader of engine3d's GPU renderer.

uniform FragInfo {
  // rgb: the fog's colour.
  vec4 fog_color;
  // x: 1 with a texture; y: 0 solid, 1 clear filter, 2 clear cover;
  // z: the clear surface's tint or cover amount.
  vec4 mode;
}
frag_info;

uniform sampler2D tex;

in vec4 v_color;
in vec3 v_uvw;
in float v_fog;

out vec4 frag_color;

void main() {
  vec4 c = v_color;
  if (frag_info.mode.x > 0.5) {
    vec4 t = texture(tex, v_uvw.xy / v_uvw.z);
    if (frag_info.mode.y < 0.5 && t.a < 0.5) {
      discard;
    }
    c.rgb *= t.rgb;
  }
  float keep = 1.0 - v_fog;
  if (frag_info.mode.y > 1.5) {
    // Clear cover: its own lit colour over what shows through.
    float a = frag_info.mode.z * keep;
    frag_color = vec4(c.rgb * a, a);
  } else if (frag_info.mode.y > 0.5) {
    // Clear filter: multiplies what shows through by its colour.
    frag_color = vec4(mix(vec3(1.0), c.rgb, frag_info.mode.z * keep), 1.0);
  } else {
    frag_color = vec4(mix(c.rgb, frag_info.fog_color.rgb, v_fog), 1.0);
  }
}
