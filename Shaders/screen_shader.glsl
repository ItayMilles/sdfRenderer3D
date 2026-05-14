#version 430 core
out vec4 FragColor;
	
uniform sampler2DArray upsampledTexture;
uniform sampler2D imageTexture;
uniform vec2 _resolution;

void main()
{
	vec2 uv = gl_FragCoord.xy / _resolution;
    vec3 image_pixel = texture(imageTexture, uv).rgb;

    FragColor = vec4(image_pixel, 1.0);
}