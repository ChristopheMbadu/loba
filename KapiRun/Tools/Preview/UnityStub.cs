// Minimal functional stand-ins for the UnityEngine API used by the Ituri runtime.
// They exist only so the real game code can build its scene outside Unity for previews.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;

namespace UnityEngine
{
    public static class Mathf
    {
        public const float PI = (float)Math.PI, Deg2Rad = PI / 180f, Rad2Deg = 180f / PI, Infinity = float.PositiveInfinity, Epsilon = 1.401298E-45f;
        public static float Sin(float a) => (float)Math.Sin(a);
        public static float Cos(float a) => (float)Math.Cos(a);
        public static float Tan(float a) => (float)Math.Tan(a);
        public static float Asin(float a) => (float)Math.Asin(a);
        public static float Acos(float a) => (float)Math.Acos(a);
        public static float Atan(float a) => (float)Math.Atan(a);
        public static float Atan2(float y, float x) => (float)Math.Atan2(y, x);
        public static float Sqrt(float a) => (float)Math.Sqrt(a);
        public static float Abs(float a) => Math.Abs(a);
        public static int Abs(int a) => Math.Abs(a);
        public static float Pow(float a, float b) => (float)Math.Pow(a, b);
        public static float Exp(float a) => (float)Math.Exp(a);
        public static float Log(float a) => (float)Math.Log(a);
        public static float Floor(float a) => (float)Math.Floor(a);
        public static int FloorToInt(float a) => (int)Math.Floor(a);
        public static int RoundToInt(float a) => (int)Math.Round(a);
        public static float Round(float a) => (float)Math.Round(a);
        public static float Sign(float a) => a >= 0 ? 1 : -1;
        public static float Max(float a, float b) => Math.Max(a, b);
        public static float Min(float a, float b) => Math.Min(a, b);
        public static int Max(int a, int b) => Math.Max(a, b);
        public static int Min(int a, int b) => Math.Min(a, b);
        public static float Max(params float[] a) => a.Max();
        public static float Min(params float[] a) => a.Min();
        public static float Clamp(float v, float a, float b) => v < a ? a : v > b ? b : v;
        public static int Clamp(int v, int a, int b) => v < a ? a : v > b ? b : v;
        public static float Clamp01(float v) => Clamp(v, 0, 1);
        public static float Lerp(float a, float b, float t) => a + (b - a) * Clamp01(t);
        public static float LerpUnclamped(float a, float b, float t) => a + (b - a) * t;
        public static float InverseLerp(float a, float b, float v) => a != b ? Clamp01((v - a) / (b - a)) : 0;
        public static float SmoothStep(float from, float to, float t) { t = Clamp01(t); t = -2f * t * t * t + 3f * t * t; return to * t + from * (1f - t); }
        public static float Repeat(float t, float l) => Clamp(t - Floor(t / l) * l, 0, l);
        public static float PingPong(float t, float l) { t = Repeat(t, l * 2); return l - Abs(t - l); }
        public static float DeltaAngle(float c, float t) { float d = Repeat(t - c, 360); if (d > 180) d -= 360; return d; }
        public static float LerpAngle(float a, float b, float t) { float d = Repeat(b - a, 360); if (d > 180) d -= 360; return a + d * Clamp01(t); }
        public static float MoveTowards(float c, float t, float m) => Abs(t - c) <= m ? t : c + Sign(t - c) * m;
    }

    public struct Vector2
    {
        public float x, y;
        public Vector2(float x, float y) { this.x = x; this.y = y; }
        public float magnitude => Mathf.Sqrt(x * x + y * y);
        public static Vector2 operator -(Vector2 a, Vector2 b) => new Vector2(a.x - b.x, a.y - b.y);
        public static Vector2 operator +(Vector2 a, Vector2 b) => new Vector2(a.x + b.x, a.y + b.y);
        public static Vector2 operator *(Vector2 a, float b) => new Vector2(a.x * b, a.y * b);
        public static implicit operator Vector2(Vector3 v) => new Vector2(v.x, v.y);
        public static implicit operator Vector3(Vector2 v) => new Vector3(v.x, v.y, 0);
    }

    public struct Vector3
    {
        public float x, y, z;
        public Vector3(float x, float y, float z) { this.x = x; this.y = y; this.z = z; }
        public Vector3(float x, float y) { this.x = x; this.y = y; z = 0; }
        public static Vector3 zero => new Vector3(0, 0, 0);
        public static Vector3 one => new Vector3(1, 1, 1);
        public static Vector3 up => new Vector3(0, 1, 0);
        public static Vector3 down => new Vector3(0, -1, 0);
        public static Vector3 right => new Vector3(1, 0, 0);
        public static Vector3 left => new Vector3(-1, 0, 0);
        public static Vector3 forward => new Vector3(0, 0, 1);
        public static Vector3 back => new Vector3(0, 0, -1);
        public float this[int i] { get => i == 0 ? x : i == 1 ? y : z; set { if (i == 0) x = value; else if (i == 1) y = value; else z = value; } }
        public float sqrMagnitude => x * x + y * y + z * z;
        public float magnitude => Mathf.Sqrt(sqrMagnitude);
        public Vector3 normalized { get { float m = magnitude; return m > 1e-5f ? this / m : zero; } }
        public void Normalize() { this = normalized; }
        public static Vector3 operator +(Vector3 a, Vector3 b) => new Vector3(a.x + b.x, a.y + b.y, a.z + b.z);
        public static Vector3 operator -(Vector3 a, Vector3 b) => new Vector3(a.x - b.x, a.y - b.y, a.z - b.z);
        public static Vector3 operator -(Vector3 a) => new Vector3(-a.x, -a.y, -a.z);
        public static Vector3 operator *(Vector3 a, float d) => new Vector3(a.x * d, a.y * d, a.z * d);
        public static Vector3 operator *(float d, Vector3 a) => a * d;
        public static Vector3 operator /(Vector3 a, float d) => new Vector3(a.x / d, a.y / d, a.z / d);
        public static bool operator ==(Vector3 a, Vector3 b) => (a - b).sqrMagnitude < 1e-10f;
        public static bool operator !=(Vector3 a, Vector3 b) => !(a == b);
        public override bool Equals(object o) => o is Vector3 v && v == this;
        public override int GetHashCode() => x.GetHashCode() ^ y.GetHashCode() << 2 ^ z.GetHashCode() >> 2;
        public static float Dot(Vector3 a, Vector3 b) => a.x * b.x + a.y * b.y + a.z * b.z;
        public static Vector3 Cross(Vector3 a, Vector3 b) => new Vector3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x);
        public static Vector3 Scale(Vector3 a, Vector3 b) => new Vector3(a.x * b.x, a.y * b.y, a.z * b.z);
        public static Vector3 Lerp(Vector3 a, Vector3 b, float t) { t = Mathf.Clamp01(t); return a + (b - a) * t; }
        public static Vector3 LerpUnclamped(Vector3 a, Vector3 b, float t) => a + (b - a) * t;
        public static Vector3 Normalize(Vector3 v) => v.normalized;
        public static float Distance(Vector3 a, Vector3 b) => (a - b).magnitude;
        public static Vector3 Min(Vector3 a, Vector3 b) => new Vector3(Math.Min(a.x, b.x), Math.Min(a.y, b.y), Math.Min(a.z, b.z));
        public static Vector3 Max(Vector3 a, Vector3 b) => new Vector3(Math.Max(a.x, b.x), Math.Max(a.y, b.y), Math.Max(a.z, b.z));
        public static Vector3 ProjectOnPlane(Vector3 v, Vector3 n) => v - n * (Dot(v, n) / Dot(n, n));
        public override string ToString() => $"({x:F3}, {y:F3}, {z:F3})";
    }

    public struct Vector4
    {
        public float x, y, z, w;
        public Vector4(float x, float y, float z, float w) { this.x = x; this.y = y; this.z = z; this.w = w; }
    }

    public struct Color
    {
        public float r, g, b, a;
        public Color(float r, float g, float b, float a = 1) { this.r = r; this.g = g; this.b = b; this.a = a; }
        public static implicit operator Color(Color32 c) => new Color(c.r / 255f, c.g / 255f, c.b / 255f, c.a / 255f);
        public static Color white => new Color(1, 1, 1);
        public static Color black => new Color(0, 0, 0);
        public static Color Lerp(Color a, Color b, float t) { t = Mathf.Clamp01(t); return new Color(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t); }
        public static explicit operator Vector4(Color c) => new Vector4(c.r, c.g, c.b, c.a);
        public static Color operator *(Color a, float b) => new Color(a.r * b, a.g * b, a.b * b, a.a * b);
    }

    public struct Color32
    {
        public byte r, g, b, a;
        public Color32(byte r, byte g, byte b, byte a) { this.r = r; this.g = g; this.b = b; this.a = a; }
        public static implicit operator Color32(Color c) => new Color32((byte)Mathf.Clamp(Mathf.Round(c.r * 255), 0, 255), (byte)Mathf.Clamp(Mathf.Round(c.g * 255), 0, 255), (byte)Mathf.Clamp(Mathf.Round(c.b * 255), 0, 255), (byte)Mathf.Clamp(Mathf.Round(c.a * 255), 0, 255));
        public static Color32 Lerp(Color32 a, Color32 b, float t) => Color.Lerp(a, b, t);
    }

    public struct Quaternion
    {
        public float x, y, z, w;
        public Quaternion(float x, float y, float z, float w) { this.x = x; this.y = y; this.z = z; this.w = w; }
        public static Quaternion identity => new Quaternion(0, 0, 0, 1);
        public static Quaternion AngleAxis(float deg, Vector3 axis)
        {
            axis = axis.normalized; float h = deg * Mathf.Deg2Rad * .5f, s = Mathf.Sin(h);
            return new Quaternion(axis.x * s, axis.y * s, axis.z * s, Mathf.Cos(h));
        }
        // Unity applies Z, then X, then Y.
        public static Quaternion Euler(float x, float y, float z) => AngleAxis(y, Vector3.up) * AngleAxis(x, Vector3.right) * AngleAxis(z, Vector3.forward);
        public static Quaternion Euler(Vector3 e) => Euler(e.x, e.y, e.z);
        public static Quaternion operator *(Quaternion a, Quaternion b) => new Quaternion(
            a.w * b.x + a.x * b.w + a.y * b.z - a.z * b.y,
            a.w * b.y + a.y * b.w + a.z * b.x - a.x * b.z,
            a.w * b.z + a.z * b.w + a.x * b.y - a.y * b.x,
            a.w * b.w - a.x * b.x - a.y * b.y - a.z * b.z);
        public static Vector3 operator *(Quaternion q, Vector3 v)
        {
            var u = new Vector3(q.x, q.y, q.z);
            var t = 2 * Vector3.Cross(u, v);
            return v + q.w * t + Vector3.Cross(u, t);
        }
        public static Quaternion Inverse(Quaternion q) => new Quaternion(-q.x, -q.y, -q.z, q.w);
        public static Quaternion LookRotation(Vector3 f, Vector3 up)
        {
            f = f.normalized; var r = Vector3.Cross(up, f).normalized; var u = Vector3.Cross(f, r);
            float m00 = r.x, m01 = u.x, m02 = f.x, m10 = r.y, m11 = u.y, m12 = f.y, m20 = r.z, m21 = u.z, m22 = f.z;
            float tr = m00 + m11 + m22; Quaternion q;
            if (tr > 0) { float s = Mathf.Sqrt(tr + 1) * 2; q = new Quaternion((m21 - m12) / s, (m02 - m20) / s, (m10 - m01) / s, .25f * s); }
            else if (m00 > m11 && m00 > m22) { float s = Mathf.Sqrt(1 + m00 - m11 - m22) * 2; q = new Quaternion(.25f * s, (m01 + m10) / s, (m02 + m20) / s, (m21 - m12) / s); }
            else if (m11 > m22) { float s = Mathf.Sqrt(1 + m11 - m00 - m22) * 2; q = new Quaternion((m01 + m10) / s, .25f * s, (m12 + m21) / s, (m02 - m20) / s); }
            else { float s = Mathf.Sqrt(1 + m22 - m00 - m11) * 2; q = new Quaternion((m02 + m20) / s, (m12 + m21) / s, .25f * s, (m10 - m01) / s); }
            return q;
        }
        public static Quaternion LookRotation(Vector3 f) => LookRotation(f, Vector3.up);
        public static Quaternion Slerp(Quaternion a, Quaternion b, float t)
        {
            t = Mathf.Clamp01(t);
            float d = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w;
            if (d < 0) { b = new Quaternion(-b.x, -b.y, -b.z, -b.w); d = -d; }
            var q = new Quaternion(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, a.z + (b.z - a.z) * t, a.w + (b.w - a.w) * t);
            float m = Mathf.Sqrt(q.x * q.x + q.y * q.y + q.z * q.z + q.w * q.w);
            return new Quaternion(q.x / m, q.y / m, q.z / m, q.w / m);
        }
    }

    public struct Matrix4x4
    {
        public float[] m; // column-major: m[col*4+row]
        public float this[int row, int col] { get => m[col * 4 + row]; set => m[col * 4 + row] = value; }
        public static Matrix4x4 identity { get { var r = new Matrix4x4 { m = new float[16] }; r[0, 0] = r[1, 1] = r[2, 2] = r[3, 3] = 1; return r; } }
        public static Matrix4x4 TRS(Vector3 p, Quaternion q, Vector3 s)
        {
            var r = identity;
            var c0 = q * new Vector3(s.x, 0, 0); var c1 = q * new Vector3(0, s.y, 0); var c2 = q * new Vector3(0, 0, s.z);
            r[0, 0] = c0.x; r[1, 0] = c0.y; r[2, 0] = c0.z;
            r[0, 1] = c1.x; r[1, 1] = c1.y; r[2, 1] = c1.z;
            r[0, 2] = c2.x; r[1, 2] = c2.y; r[2, 2] = c2.z;
            r[0, 3] = p.x; r[1, 3] = p.y; r[2, 3] = p.z;
            return r;
        }
        public static Matrix4x4 operator *(Matrix4x4 a, Matrix4x4 b)
        {
            var r = new Matrix4x4 { m = new float[16] };
            for (int i = 0; i < 4; i++) for (int j = 0; j < 4; j++) { float s = 0; for (int k = 0; k < 4; k++) s += a[i, k] * b[k, j]; r[i, j] = s; }
            return r;
        }
        public Vector3 MultiplyPoint3x4(Vector3 v) => new Vector3(this[0, 0] * v.x + this[0, 1] * v.y + this[0, 2] * v.z + this[0, 3], this[1, 0] * v.x + this[1, 1] * v.y + this[1, 2] * v.z + this[1, 3], this[2, 0] * v.x + this[2, 1] * v.y + this[2, 2] * v.z + this[2, 3]);
        public Vector3 MultiplyPoint(Vector3 v) => MultiplyPoint3x4(v);
        public Vector3 MultiplyVector(Vector3 v) => new Vector3(this[0, 0] * v.x + this[0, 1] * v.y + this[0, 2] * v.z, this[1, 0] * v.x + this[1, 1] * v.y + this[1, 2] * v.z, this[2, 0] * v.x + this[2, 1] * v.y + this[2, 2] * v.z);
        public Matrix4x4 inverse
        {
            get
            {
                var a = new double[4, 8];
                for (int i = 0; i < 4; i++) { for (int j = 0; j < 4; j++) a[i, j] = this[i, j]; a[i, i + 4] = 1; }
                for (int c = 0; c < 4; c++)
                {
                    int p = c; for (int i = c + 1; i < 4; i++) if (Math.Abs(a[i, c]) > Math.Abs(a[p, c])) p = i;
                    for (int j = 0; j < 8; j++) { var t = a[c, j]; a[c, j] = a[p, j]; a[p, j] = t; }
                    double d = a[c, c]; for (int j = 0; j < 8; j++) a[c, j] /= d;
                    for (int i = 0; i < 4; i++) if (i != c) { double f = a[i, c]; for (int j = 0; j < 8; j++) a[i, j] -= f * a[c, j]; }
                }
                var r = new Matrix4x4 { m = new float[16] };
                for (int i = 0; i < 4; i++) for (int j = 0; j < 4; j++) r[i, j] = (float)a[i, j + 4];
                return r;
            }
        }
    }

    public struct Bounds { public Vector3 center, size; public Bounds(Vector3 c, Vector3 s) { center = c; size = s; } }
    public struct Rect { public float x, y, width, height; public Rect(float x, float y, float w, float h) { this.x = x; this.y = y; width = w; height = h; } public float yMax => y + height; }
    public struct BoneWeight { public int boneIndex0, boneIndex1, boneIndex2, boneIndex3; public float weight0, weight1, weight2, weight3; }
    public enum HideFlags { None, HideAndDontSave = 61 }
    public enum TextureFormat { RGBA32 = 4, RGB24 = 3, R8 = 63, RGBAHalf = 17, Alpha8 = 1 }
    public enum TextureWrapMode { Repeat, Clamp }
    public enum FilterMode { Point, Bilinear, Trilinear }
    public enum SkinQuality { Auto, Bone1, Bone2, Bone4 }
    public enum CameraClearFlags { Skybox = 1, SolidColor = 2, Depth = 3, Nothing = 4 }
    public enum LightType { Spot, Directional, Point }
    public enum LightShadows { None, Hard, Soft }
    public enum DepthTextureMode { None = 0, Depth = 1 }
    public enum FogMode { Linear = 1, Exponential, ExponentialSquared }
    public enum ShadowQuality { Disable, HardOnly, All }
    public enum ShadowResolution { Low, Medium, High, VeryHigh }
    public enum ShadowProjection { CloseFit, StableFit }
    namespace Rendering
    {
        public enum IndexFormat { UInt16, UInt32 }
        public enum ShadowCastingMode { Off, On, TwoSided, ShadowsOnly }
        public enum AmbientMode { Skybox, Trilight, Flat = 3 }
        public enum LightShadowResolution { FromQualitySettings = -1, Low, Medium, High, VeryHigh }
    }

    public class Object
    {
        public string name;
        public HideFlags hideFlags;
        public static T Instantiate<T>(T original, Transform parent) where T : Object
        {
            if (original is Transform t) { var c = t.CloneInto(parent); return c as T; }
            throw new NotSupportedException();
        }
        public static void DestroyImmediate(Object o) { if (o is GameObject g) g.Detach(); }
        public static void Destroy(Object o) => DestroyImmediate(o);
        public static implicit operator bool(Object o) => o != null;
    }

    public class Component : Object
    {
        public GameObject gameObject;
        public Transform transform => gameObject.transform;
        public T GetComponent<T>() where T : Component => gameObject.GetComponent<T>();
        public T GetComponentInChildren<T>() where T : Component => gameObject.GetComponentInChildren<T>();
        public virtual Component CloneFor(GameObject g) => null;
    }
    public class Behaviour : Component { public bool enabled = true; }
    public class MonoBehaviour : Behaviour { }

    public class GameObject : Object
    {
        public readonly Transform transform;
        public readonly List<Component> components = new List<Component>();
        public bool activeSelf = true;
        public GameObject(string name) { this.name = name; transform = new Transform { gameObject = this }; components.Add(transform); All.Add(this); }
        public static readonly List<GameObject> All = new List<GameObject>();
        public T AddComponent<T>() where T : Component, new() { var c = new T { gameObject = this }; components.Add(c); return c; }
        public T GetComponent<T>() where T : Component => components.OfType<T>().FirstOrDefault();
        public T GetComponentInChildren<T>() where T : Component
        {
            var c = GetComponent<T>(); if (c != null) return c;
            foreach (var ch in transform.children) { c = ch.gameObject.GetComponentInChildren<T>(); if (c != null) return c; }
            return null;
        }
        public void SetActive(bool a) { activeSelf = a; }
        public bool activeInHierarchy => activeSelf && (transform.parent == null || transform.parent.gameObject.activeInHierarchy);
        internal void Detach() { transform.SetParent(null, false); foreach (var c in transform.children.ToList()) c.gameObject.Detach(); All.Remove(this); }
    }

    public class Transform : Component, System.Collections.IEnumerable
    {
        internal readonly List<Transform> children = new List<Transform>();
        public Transform parent { get; private set; }
        public Vector3 localPosition = Vector3.zero;
        public Quaternion localRotation = Quaternion.identity;
        public Vector3 localScale = Vector3.one;
        Vector3 euler;
        public Vector3 localEulerAngles { get => euler; set { euler = value; localRotation = Quaternion.Euler(value); } }
        public int childCount => children.Count;
        public Transform GetChild(int i) => children[i];
        public System.Collections.IEnumerator GetEnumerator() => children.GetEnumerator();
        public void SetParent(Transform p, bool worldStays = true)
        {
            parent?.children.Remove(this); parent = p; p?.children.Add(this);
        }
        public Matrix4x4 localToWorldMatrix => (parent == null ? Matrix4x4.identity : parent.localToWorldMatrix) * Matrix4x4.TRS(localPosition, localRotation, localScale);
        public Matrix4x4 worldToLocalMatrix => localToWorldMatrix.inverse;
        public Quaternion rotation
        {
            get => parent == null ? localRotation : parent.rotation * localRotation;
            set { localRotation = parent == null ? value : Quaternion.Inverse(parent.rotation) * value; }
        }
        public Vector3 position
        {
            get => parent == null ? localPosition : parent.localToWorldMatrix.MultiplyPoint3x4(localPosition);
            set { localPosition = parent == null ? value : parent.worldToLocalMatrix.MultiplyPoint3x4(value); }
        }
        public Vector3 forward => rotation * Vector3.forward;
        public Vector3 up => rotation * Vector3.up;
        public Vector3 right => rotation * Vector3.right;
        public Vector3 TransformPoint(Vector3 p) => localToWorldMatrix.MultiplyPoint3x4(p);
        public Vector3 InverseTransformPoint(Vector3 p) => worldToLocalMatrix.MultiplyPoint3x4(p);
        public void LookAt(Vector3 target) { rotation = Quaternion.LookRotation(target - position, Vector3.up); }
        public void Rotate(float x, float y, float z) { localRotation = localRotation * Quaternion.Euler(x, y, z); }
        internal Transform CloneInto(Transform parent)
        {
            var g = new GameObject(gameObject.name);
            g.activeSelf = gameObject.activeSelf;
            var t = g.transform; t.localPosition = localPosition; t.localRotation = localRotation; t.localScale = localScale; t.euler = euler;
            foreach (var c in gameObject.components) { var cc = c.CloneFor(g); if (cc != null) g.components.Add(cc); }
            t.SetParent(parent, false);
            foreach (var ch in children) ch.CloneInto(t);
            return t;
        }
    }

    public class Mesh : Object
    {
        public Vector3[] vertices = Array.Empty<Vector3>();
        public Vector3[] normals = Array.Empty<Vector3>();
        public void SetTangents(List<Vector4> t) => tangents = t.ToArray();
        public Color32[] colors32 = Array.Empty<Color32>();
        public Vector3[] uv3 = Array.Empty<Vector3>();
        public Vector4[] tangents = Array.Empty<Vector4>();
        public List<Vector4> uv2 = new List<Vector4>();
        public int[] tri = Array.Empty<int>();
        public Rendering.IndexFormat indexFormat;
        public Matrix4x4[] bindposes = Array.Empty<Matrix4x4>();
        public BoneWeight[] boneWeights = Array.Empty<BoneWeight>();
        public Bounds bounds;
        public int[] triangles { get => tri; set => tri = value; }
        public int vertexCount => vertices.Length;
        public void SetVertices(List<Vector3> v) => vertices = v.ToArray();
        public void SetNormals(List<Vector3> n) => normals = n.ToArray();
        public void SetUVs(int ch, List<Vector3> uv) { if (ch == 0) uv3 = uv.ToArray(); }
        public void SetUVs(int ch, List<Vector4> uv) { if (ch == 1) uv2 = new List<Vector4>(uv); }
        public void SetUVs(int ch, Vector3[] uv) { if (ch == 0) uv3 = (Vector3[])uv.Clone(); }
        public void SetColors(List<Color32> c) => colors32 = c.ToArray();
        public Color32[] colors32Prop { get => colors32; set => colors32 = value; }
        public void SetTriangles(List<int> t, int sub) => tri = t.ToArray();
        public void SetTriangles(int[] t, int sub) => tri = (int[])t.Clone();
        public void SetIndices(int[] t, MeshTopology topo, int sub) => tri = (int[])t.Clone();
        public void RecalculateBounds() { }
        public void UploadMeshData(bool noLongerReadable) { }
        public void Optimize() { }
        public void RecalculateNormals()
        {
            var n = new Vector3[vertices.Length];
            for (int i = 0; i + 2 < tri.Length; i += 3)
            {
                var a = vertices[tri[i]]; var b = vertices[tri[i + 1]]; var c = vertices[tri[i + 2]];
                var f = Vector3.Cross(b - a, c - a).normalized;
                n[tri[i]] += f; n[tri[i + 1]] += f; n[tri[i + 2]] += f;
            }
            for (int i = 0; i < n.Length; i++) n[i] = n[i].normalized;
            normals = n;
        }
    }
    public enum MeshTopology { Triangles }

    public class Material : Object
    {
        public Shader shader; public int renderQueue;
        public bool enableInstancing;
        public Material(Shader s) { shader = s; }
        public void SetFloat(string n, float v) { }
        public void SetColor(string n, Color c) { }
        public void SetTexture(string n, Texture t) { }
        public void EnableKeyword(string k) { }
    }
    public class Shader : Object
    {
        public static readonly Dictionary<string, object> Globals = new Dictionary<string, object>();
        public static int PropertyToID(string n) { Ids[n.GetHashCode()] = n; return n.GetHashCode(); }
        static readonly Dictionary<int, string> Ids = new Dictionary<int, string>();
        public static void SetGlobalVector(int id, Vector4 v) => Globals[Ids[id]] = v;
        public static void SetGlobalVector(string n, Vector4 v) => Globals[n] = v;
        public static void SetGlobalFloat(string n, float v) => Globals[n] = v;
        public static void SetGlobalFloat(int id, float v) => Globals[Ids[id]] = v;
        public static void SetGlobalColor(string n, Color v) => Globals[n] = v;
        public static void SetGlobalTexture(string n, Texture t) => Globals[n] = t;
        public static void SetGlobalMatrix(string n, Matrix4x4 m) => Globals[n] = m;
        public static Shader Find(string n) => new Shader { name = n };
    }
    public class Texture : Object { public TextureWrapMode wrapMode; public FilterMode filterMode; public int anisoLevel; }
    public class Texture2D : Texture
    {
        public static Texture2D whiteTexture => new Texture2D(1, 1, TextureFormat.RGBA32, false);
        public Texture2D(int w, int h, TextureFormat f, bool mips, bool linear = false) { }
        public Texture2D(int w, int h, TextureFormat f, bool mips) { }
        public void SetPixelData(byte[] d, int mip) { }
        public void Apply(bool a = true, bool b = false) { }
    }
    public class TextAsset : Object
    {
        public byte[] bytes; public string text => System.Text.Encoding.UTF8.GetString(bytes);
    }
    public class Font : Object { }
    public class AudioClip : Object { }
    public static class Resources
    {
        public static string Root = "Assets/Resources";
        public static T Load<T>(string name) where T : Object
        {
            if (typeof(T) == typeof(TextAsset))
            {
                foreach (var ext in new[] { ".bytes", ".json", ".txt" })
                    if (File.Exists(Path.Combine(Root, name + ext))) return new TextAsset { name = name, bytes = File.ReadAllBytes(Path.Combine(Root, name + ext)) } as T;
                return null;
            }
            if (typeof(T) == typeof(Shader)) { if (!File.Exists(Path.Combine(Root, name + ".shader"))) throw new FileNotFoundException(name + ".shader"); return new Shader { name = name } as T; }
            return null;
        }
    }

    public class Renderer : Component
    {
        public Material sharedMaterial; public bool enabled = true;
        public Rendering.ShadowCastingMode shadowCastingMode = Rendering.ShadowCastingMode.On;
        public bool receiveShadows = true;
        public bool allowOcclusionWhenDynamic;
        public Material material { get => sharedMaterial; set => sharedMaterial = value; }
    }
    public class MeshFilter : Component
    {
        public Mesh sharedMesh; public Mesh mesh { get => sharedMesh; set => sharedMesh = value; }
        public override Component CloneFor(GameObject g) => new MeshFilter { gameObject = g, sharedMesh = sharedMesh };
    }
    public class MeshRenderer : Renderer
    {
        public override Component CloneFor(GameObject g) => new MeshRenderer { gameObject = g, sharedMaterial = sharedMaterial, shadowCastingMode = shadowCastingMode, receiveShadows = receiveShadows };
    }
    public class SkinnedMeshRenderer : Renderer
    {
        public Mesh sharedMesh; public Transform[] bones; public Transform rootBone; public Bounds localBounds; public SkinQuality quality; public bool updateWhenOffscreen;
        public void BakeMesh(Mesh m) { }
    }
    public class Light : Behaviour
    {
        public LightType type; public Color color; public float intensity, shadowStrength, shadowBias, shadowNormalBias, shadowNearPlane;
        public LightShadows shadows; public Rendering.LightShadowResolution shadowResolution; public int cullingMask;
    }
    public class Camera : Behaviour
    {
        public static Camera main;
        public CameraClearFlags clearFlags; public Color backgroundColor; public float nearClipPlane, farClipPlane, fieldOfView = 60;
        public float aspect = 9f / 19.5f; public RenderTexture targetTexture; public DepthTextureMode depthTextureMode;
        public bool allowHDR, allowMSAA; public float[] layerCullDistances; public bool layerCullSpherical;
        public void Render() { }
    }
    public class RenderTexture : Texture { }
    public class AudioListener : Behaviour { }
    public static class RenderSettings
    {
        public static bool fog; public static Color fogColor, ambientSkyColor, ambientEquatorColor, ambientGroundColor, ambientLight;
        public static float fogDensity, fogStartDistance, fogEndDistance, ambientIntensity;
        public static FogMode fogMode; public static Rendering.AmbientMode ambientMode; public static Light sun;
    }
    public static class QualitySettings
    {
        public static ShadowQuality shadows; public static float shadowDistance; public static int shadowCascades; public static ShadowResolution shadowResolution;
        public static ShadowProjection shadowProjection; public static int antiAliasing; public static int pixelLightCount; public static float lodBias;
        public static int GetQualityLevel() => 0; public static int vSyncCount;
    }
    public static class Application
    {
        public static bool isMobilePlatform; public static bool isPlaying = true; public static int targetFrameRate;
        public static RuntimePlatform platform => RuntimePlatform.WebGLPlayer;
    }
    public enum RuntimePlatform { WebGLPlayer = 17 }
    public static class SystemInfo { public static int systemMemorySize = 4096; public static int graphicsMemorySize = 1024; public static bool supportsShadows = true; }
    public static class Screen { public static int width = 390, height = 844; public static float dpi = 460; }
    public static class JsonUtility
    {
        static readonly System.Text.Json.JsonSerializerOptions o = new System.Text.Json.JsonSerializerOptions { IncludeFields = true };
        public static T FromJson<T>(string s) => System.Text.Json.JsonSerializer.Deserialize<T>(s, o);
        public static string ToJson(object x) => System.Text.Json.JsonSerializer.Serialize(x, x.GetType(), o);
    }
    public static class Debug { public static void Log(object o) => Console.WriteLine(o); public static void LogWarning(object o) => Console.WriteLine(o); }
}
