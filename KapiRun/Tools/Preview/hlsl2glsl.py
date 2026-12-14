"""Translate the fragment half of an Ituri CGPROGRAM shader into GLSL ES 3.0 for the preview.

Only the subset used by the Ituri shaders is supported. The first CGPROGRAM block (the
forward pass) is used. Shared .cginc files in Assets/Resources are inlined. The vertex
function is dropped: the preview supplies its own vertex stage with the same v2f fields.
"""
import re, sys, json
from pathlib import Path

PRELUDE = r"""
#define float2 vec2
#define float3 vec3
#define float4 vec4
#define half float
#define half2 vec2
#define half3 vec3
#define half4 vec4
#define fixed float
#define fixed3 vec3
#define fixed4 vec4
#define float3x3 mat3
#define lerp mix
#define frac fract
#define tex2D texture
#define tex2Dlod(s,c) textureLod(s,(c).xy,(c).w)
#define ddx dFdx
#define ddy dFdy
#define rsqrt inversesqrt
#define atan2(y,x) atan(y,x)
#define fmod mod
#define static
float saturate(float x){return clamp(x,0.,1.);}
vec2 saturate(vec2 x){return clamp(x,0.,1.);}
vec3 saturate(vec3 x){return clamp(x,0.,1.);}
vec4 saturate(vec4 x){return clamp(x,0.,1.);}
#define clip(x) if((x)<0.)discard
#define UNITY_PI 3.14159265
"""

def strip_comments(s):
    s = re.sub(r'/\*.*?\*/', '', s, flags=re.S)
    return re.sub(r'//[^\n]*', '', s)

def floatify(line):
    # GLSL ES has no implicit int->float. Promote bare integer literals except loop/array/int contexts.
    if re.search(r'\bint\b|\[|#', line):
        return line
    return re.sub(r'(?<![\w.])(\d+)(?![\w.])', r'\1.', line)

def remove_function(src, name):
    m = re.search(r'\b\w+\s+' + name + r'\s*\(', src)
    if not m: return src
    i = src.index('{', m.end()); depth = 0
    for j in range(i, len(src)):
        if src[j] == '{': depth += 1
        elif src[j] == '}':
            depth -= 1
            if depth == 0: return src[:m.start()] + src[j+1:]
    raise ValueError(name)

def translate(path, pass_index=0):
    path = Path(path)
    text = path.read_text()
    blocks = re.findall(r'CGPROGRAM(.*?)ENDCG', text, flags=re.S)
    body = blocks[pass_index]
    def inline(m):
        inc = m.group(1)
        f = path.parent / inc
        return strip_comments(f.read_text()) if f.exists() else ''
    body = re.sub(r'#include\s+"([^"]+)"', inline, body)
    body = strip_comments(body)
    body = '\n'.join(l for l in body.split('\n') if not l.strip().startswith('#pragma'))
    # Unity macros used inside the v2f struct.
    body = re.sub(r'\bSHADOW_COORDS\(\d+\)\s*;?', '', body)
    body = re.sub(r'\bUNITY_FOG_COORDS\(\d+\)\s*;?', '', body)
    body = re.sub(r'\bUNITY_VERTEX_INPUT_INSTANCE_ID\b;?', '', body)
    body = re.sub(r'\bUNITY_VERTEX_OUTPUT_STEREO\b;?', '', body)
    # Drop the vertex program and semantics.
    vert = re.search(r'#pragma vertex (\w+)', blocks[pass_index]).group(1)
    frag = re.search(r'#pragma fragment (\w+)', blocks[pass_index]).group(1)
    body = remove_function(body, vert)
    body = re.sub(r"\)\s*:\s*SV_\w+", ")", body)
    body = re.sub(r'(\w)\s*:\s*(SV_\w+|TEXCOORD\d+|COLOR\d*|NORMAL|POSITION|TANGENT|VFACE)\b', r'\1', body)
    body = re.sub(r'\bsampler2D\s+([\w\s,]+);', lambda m: '\n'.join(f'uniform sampler2D {n.strip()};' for n in m.group(1).split(',')), body)
    # Uniform declarations at file scope: "float _X; float4 _Y,_Z;" lines that are not inside functions.
    out, depth = [], 0
    for line in body.split('\n'):
        st = line.strip()
        if depth == 0 and re.match(r'^(float|half|fixed|float4|half4|float3|half3|float2|float4x4)\s+_\w', st) and '(' not in st:
            line = 'uniform ' + line.replace('float4x4', 'mat4')
            # split "uniform float4 _A,_B;" is legal GLSL as is
        depth += line.count('{') - line.count('}')
        out.append(line)
    body = '\n'.join(out)
    body = body.replace('appdata_full', 'appdata_unused')
    body = re.sub(r'\bstruct\s+appdata\w*\s*\{[^}]*\};', '', body)
    body = '\n'.join(floatify(l) for l in body.split('\n'))
    # half4 frag(v2f i) -> vec4 frag(v2f i)   (VFACE argument support)
    body = re.sub(r'(half4|float4|fixed4)\s+' + frag + r'\s*\(', 'vec4 ' + frag + '(', body)
    body = body.replace('UNITY_SAMPLE_SHADOW', 'shadowSample')
    for w in ['cast','input','output','sample','filter','active','common','partition','smooth','flat','buffer','shared','packed','union','fixed_','sizeof']:
        body=re.sub(r'\b'+w+r'\b', w+'_', body)
    return PRELUDE + body, frag

if __name__ == '__main__':
    src, frag = translate(sys.argv[1])
    print(src)
