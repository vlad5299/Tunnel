shader_type spatial;
render_mode vertex_lighting, diffuse_lambert, specular_disabled, cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_nearest;
uniform float jitter_strength : hint_range(0.0, 1.0) = 0.55;
uniform vec2 snap_resolution = vec2(180.0, 320.0);

void vertex() {
	vec4 clip_pos = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 snapped = clip_pos;
	snapped.xyz = clip_pos.xyz / clip_pos.w;
	snapped.x = floor(snap_resolution.x * snapped.x) / snap_resolution.x;
	snapped.y = floor(snap_resolution.y * snapped.y) / snap_resolution.y;
	snapped.xyz *= clip_pos.w;
	POSITION = mix(clip_pos, snapped, jitter_strength);
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	vec3 col = tex.rgb * COLOR.rgb;
	col = floor(col * 31.0 + 0.5) / 31.0;
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
