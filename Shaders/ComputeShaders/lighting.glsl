
uniform samplerCube skybox1;

vec3 calcNormal(vec3 p)
{
    vec2 e = vec2(epsilon, 0.0);
    float vp = map(p).x;
    vec3 n = vec3(vp - map(p - e.xyy).x,
                        vp - map(p - e.yxy).x,
                        vp - map(p - e.yyx).x);
    return normalize(n);
}

float calcShadow(vec3 ro, vec3 rd, float k)
{
    float d0 = 0.0;
    float result = 1.0;
    for (int i = 0; i < MAX_ITR; i++)
    {
        float d = map(ro + rd*d0).x;
        d0 += d;
        if (d < epsilon) {return 0.0;}
        if (d0 > MAX_DST) {break;}
        result = min(result, k*d/d0);
    }
    return result;
}

float getAmbOcc (vec3 p, vec3 normal)
{
    float occ = 0.0;
    float weight = 0.0;
    for (int i = 0; i < 8; i++)
    {
        float len = 0.01 + 0.02 * float(i * i);
        float dst = map(p + normal * len).x;
        occ += (len - dst) * weight;
        weight *= 0.85;
    }
    return 1.0 - clamp(0.6 * occ, 0.0, 1.0);
}

vec3 calcLight(vec3 p, vec3 rd, vec3 mat, vec3 sunPos, vec3 normal, bool spec)
{
    // Lighting temrs
    float occ = getAmbOcc(p, normal);
    vec3 sunDir = normalize(sunPos - p);
    float shadow = calcShadow(p + normal*0.02, sunDir, 16.0);
    float sun = clamp(dot(normal, sunDir), 0.0, 1.0);
    float sky = clamp(0.5 + 0.5*normal.y, 0.0, 1.0);
    float indirect = clamp(dot(normal, normalize(sunDir*vec3(-1.0,0.0,-1.0))), 0.0, 1.0);

    //Specular
    float specular = spec? 1.3*pow(clamp(dot(reflect(-sunDir, normal), -rd), 0.0, 1.0), 10.0): 0.0;

    //Compute lighting
    vec3 lighting  = sun*vec3(1.64,1.27,0.99)*pow(vec3(shadow), vec3(1.0, 1.2, 1.5));
        lighting += sky*vec3(0.16,0.20,0.28)*occ;
        lighting += indirect*vec3(0.40,0.28,0.20)*occ;
        lighting += specular*1.5;

    //Gamma
    return lighting * mat;
}

vec3 calcSky(vec3 p, vec3 rd, vec3 sunPos)
{
    //float sun = 0.01 / (1.0 - dot(rd, normalize(sunPos)));
    //return mix(BackgroundColor, vec3(1.5), sun * 0.1);

    vec3 absRd = abs(normalize(rd));
    //int maxComponentIndex = int(step(absRd.yzx, absRd.xyz)) * 2 + int(step(absRd.zxy, absRd.xyz));
    vec3 sampleCoord = normalize(rd) / max(absRd.x, max(absRd.y, absRd.z));
    ivec2 texture_size = textureSize(skybox1, 0);
    //sampleCoord = (sampleCoord + 1.0)*float(texture_size.x) / 2.0;
    sampleCoord = -sampleCoord;
    return 1.5*texture(skybox1, sampleCoord).xyz;
}