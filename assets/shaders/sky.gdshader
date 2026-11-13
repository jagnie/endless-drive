
shader_type canvas_item;

uniform float time_of_day : hint_range(0.0, 1.0) = 0.5;

uniform vec4 night_top : source_color = vec4(0.015, 0.025, 0.09, 1.0);
uniform vec4 night_horizon : source_color = vec4(0.12, 0.10, 0.24, 1.0);

uniform vec4 mid_top : source_color = vec4(0.35, 0.25, 0.48, 1.0);
uniform vec4 mid_horizon : source_color = vec4(0.95, 0.48, 0.30, 1.0);

uniform vec4 day_top : source_color = vec4(0.16, 0.48, 0.82, 1.0);
uniform vec4 day_horizon : source_color = vec4(0.55, 0.78, 0.95, 1.0);

float smooth_value(float t) {
    t = clamp(t, 0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
}

void fragment() {
    float time = time_of_day;

    vec4 top_color;
    vec4 horizon_color;

    if (time < 0.25) {
        if (time < 0.2083) {
            top_color = night_top;
            horizon_color = night_horizon;
        } else {
            float t = smooth_value((time - 0.2083) / (0.25 - 0.2083));
            top_color = mix(night_top, mid_top, t);
            horizon_color = mix(night_horizon, mid_horizon, t);
        }
    } else if (time < 0.2917) {
        float t = smooth_value((time - 0.25) / (0.2917 - 0.25));
        top_color = mix(mid_top, day_top, t);
        horizon_color = mix(mid_horizon, day_horizon, t);
    } else if (time < 0.7083) {
        top_color = day_top;
        horizon_color = day_horizon;
    } else if (time < 0.75) {
        float t = smooth_value((time - 0.7083) / (0.75 - 0.7083));
        top_color = mix(day_top, mid_top, t);
        horizon_color = mix(day_horizon, mid_horizon, t);
    } else if (time < 0.7917) {
        float t = smooth_value((time - 0.75) / (0.7917 - 0.75));
        top_color = mix(mid_top, night_top, t);
        horizon_color = mix(mid_horizon, night_horizon, t);
    } else {
        top_color = night_top;
        horizon_color = night_horizon;
    }

    float gradient = smoothstep(0.0, 1.0, UV.y);
    COLOR = mix(top_color, horizon_color, gradient);
}
