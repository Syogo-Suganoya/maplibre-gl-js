#ifdef GL_ES
precision highp float;
#endif

uniform sampler2D u_image;
uniform bool u_nearest;
uniform vec4 u_unpack;
uniform sampler2D u_elevation_stops;
uniform sampler2D u_color_stops;
uniform int u_color_ramp_size;
uniform float u_opacity;

in vec2 v_pos;

float getTexelElevation(ivec2 texel) {
    // Convert encoded elevation value to meters
    vec4 data = texelFetch(u_image, clamp(texel, ivec2(0), textureSize(u_image, 0) - 1), 0) * 255.0;
    data.a = -1.0;
    return dot(data, u_unpack);
}

// Interpolates decoded elevations: the filtering precision of some GPUs is too low for the encoded ones
float getElevation(vec2 coord) {
    vec2 pos = coord * vec2(textureSize(u_image, 0));
    if (u_nearest) {
        return getTexelElevation(ivec2(floor(pos)));
    }
    pos -= 0.5;
    vec2 f = fract(pos);
    ivec2 c = ivec2(floor(pos));
    float tl = getTexelElevation(c);
    float tr = getTexelElevation(c + ivec2(1, 0));
    float bl = getTexelElevation(c + ivec2(0, 1));
    float br = getTexelElevation(c + ivec2(1, 1));
    return mix(mix(tl, tr, f.x), mix(bl, br, f.x), f.y);
}

float getElevationStop(int stop) {
    // Convert encoded elevation value to meters
    vec4 data = texelFetch(u_elevation_stops, ivec2(stop, 0), 0) * 255.0;
    data.a = -1.0;
    return dot(data, u_unpack);
}

void main() {
    float el = getElevation(v_pos);

    // Binary search
    int r = (u_color_ramp_size - 1);
    int l = 0;
    float el_l = getElevationStop(l);
    float el_r = getElevationStop(r);
    while(r - l > 1)
    {
        int m = (r + l) / 2;
        float el_m = getElevationStop(m);
        if(el < el_m)
        {
            r = m;
            el_r = el_m;
        }
        else
        {
            l = m;
            el_l = el_m;
        }
    }

    float x = (float(l) + (el - el_l) / (el_r - el_l) + 0.5)/float(u_color_ramp_size);
    fragColor = u_opacity*texture(u_color_stops, vec2(x, 0));

#ifdef OVERDRAW_INSPECTOR
    fragColor = vec4(1.0);
#endif
}
