// Gentle wind in the understory. Only leaves, fronds and ground cover move; trunks, the
// trail, obstacles and the gate stay still so lanes and hit boxes always read the same.
// Vertex alpha scales the motion (0 = rooted, 1 = free tip).
#ifndef ITURI_SWAY
#define ITURI_SWAY
float _RiverTime, _WindDistance, _RunnerX;
float3 Sway(float3 w, float code, float freedom)
{
    float leafy = (code > 1.5 && code < 3.5) || (code > 7.5 && code < 8.5) || code > 12.5 ? 1 : 0;
    if (abs(w.x) < 3.3) leafy = 0;
    float t = _RiverTime;
    float phase = w.x * .37 + (w.z+_WindDistance) * .23;
    float gust = sin(t * .7 + phase * .3) * .5 + .5;
    float3 d = float3(sin(t * 1.9 + phase), sin(t * 2.7 + phase * 1.7) * .35, cos(t * 1.6 + phase * .8));
    float wake=saturate(1.-abs(w.z+1.)*.43)*saturate(1.-abs(w.x-_RunnerX)*.21);
    d.x+=sign(w.x)*wake*3.4;
    return d * leafy * freedom * (.037 + .065 * gust);
}
#endif
