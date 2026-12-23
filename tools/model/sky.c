// Затенение вершин: какую долю неба видит вершина. Зовёт model.py, руками запускать не надо.
// Вход (stdin): int32 вершин, граней; float32 x y z на вершину; на грань int32 n и n номеров. Выход: float32 на вершину.
// Второй аргумент: докуда смотреть (в единицах модели).
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef struct { float x, y, z; } V;
static V sub(V a, V b) { return (V){a.x - b.x, a.y - b.y, a.z - b.z}; }
static V add(V a, V b, float k) { return (V){a.x + b.x * k, a.y + b.y * k, a.z + b.z * k}; }
static float dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static V cross(V a, V b) { return (V){a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
static V unit(V a) { float l = sqrtf(dot(a, a)); return l > 0 ? (V){a.x / l, a.y / l, a.z / l} : a; }
typedef struct { V a, b, c, mid; } Tri;
typedef struct { float lo[3], hi[3]; int left, right, from, count; } Box;
static Tri *T; static Box *B; static int nb = 0;
static int axis;
static float at(V v, int k) { return k == 0 ? v.x : k == 1 ? v.y : v.z; }
static int cmp(const void *p, const void *q) { float d = at(((Tri *)p)->mid, axis) - at(((Tri *)q)->mid, axis); return (d > 0) - (d < 0); }
static int build(int from, int count) {
	int me = nb++;
	Box *b = &B[me];
	for (int k = 0; k < 3; k++) {
		b->lo[k] = 1e9; b->hi[k] = -1e9;
		for (int i = from; i < from + count; i++) {
			float p[3] = {at(T[i].a, k), at(T[i].b, k), at(T[i].c, k)};
			for (int j = 0; j < 3; j++) { b->lo[k] = fminf(b->lo[k], p[j]); b->hi[k] = fmaxf(b->hi[k], p[j]); }
		}
	}
	b->from = from; b->count = count; b->left = b->right = -1;
	if (count > 6) {
		axis = 0;
		for (int k = 1; k < 3; k++) if (b->hi[k] - b->lo[k] > b->hi[axis] - b->lo[axis]) axis = k;
		qsort(T + from, count, sizeof(Tri), cmp);
		int l = build(from, count / 2), r = build(from + count / 2, count - count / 2);
		B[me].left = l; B[me].right = r;
	}
	return me;
}
static float ray(V o, V d, float far) {
	int stack[64], n = 0;
	stack[n++] = 0;
	float O[3] = {o.x, o.y, o.z}, D[3] = {d.x, d.y, d.z};
	while (n) {
		Box *b = &B[stack[--n]];
		float t0 = 0, t1 = far;
		for (int k = 0; k < 3; k++) {
			float inv = 1 / (fabsf(D[k]) < 1e-9f ? 1e-9f : D[k]);
			float p = (b->lo[k] - O[k]) * inv, q = (b->hi[k] - O[k]) * inv;
			t0 = fmaxf(t0, fminf(p, q)); t1 = fminf(t1, fmaxf(p, q));
		}
		if (t0 > t1 + 1e-5f) continue;
		if (b->left >= 0) { stack[n++] = b->left; stack[n++] = b->right; continue; }
		for (int i = b->from; i < b->from + b->count; i++) {
			V e1 = sub(T[i].b, T[i].a), e2 = sub(T[i].c, T[i].a), p = cross(d, e2);
			float det = dot(e1, p);
			if (fabsf(det) < 1e-12f) continue;
			V s = sub(o, T[i].a), q = cross(s, e1);
			float u = dot(s, p) / det, v = dot(d, q) / det, t = dot(e2, q) / det;
			if (u >= 0 && v >= 0 && u + v <= 1 && t > 0 && t < far) far = t;
		}
	}
	return far;
}
#define RAYS 48
int main(int argc, char **argv) {
	float reach = argc > 1 ? atof(argv[1]) : 1.4f;
	int nv, nf;
	if (fread(&nv, 4, 1, stdin) != 1 || fread(&nf, 4, 1, stdin) != 1) return 1;
	V *v = malloc(nv * sizeof(V));
	if (fread(v, sizeof(V), nv, stdin) != (size_t)nv) return 1;
	int **f = malloc(nf * sizeof(int *)), *len = malloc(nf * 4), nt = 0;
	for (int i = 0; i < nf; i++) {
		if (fread(&len[i], 4, 1, stdin) != 1) return 1;
		f[i] = malloc(len[i] * 4);
		if (fread(f[i], 4, len[i], stdin) != (size_t)len[i]) return 1;
		nt += len[i] - 2;
	}
	T = malloc(nt * sizeof(Tri)); B = malloc((2 * nt + 2) * sizeof(Box));
	int k = 0;
	for (int i = 0; i < nf; i++) for (int j = 1; j < len[i] - 1; j++) {
		Tri t = {v[f[i][0]], v[f[i][j]], v[f[i][j + 1]]};
		t.mid = add(add(t.a, t.b, 1), t.c, 1);
		T[k++] = t;
	}
	build(0, nt);
	float *sum = calloc(nv, 4), *cnt = calloc(nv, 4);
	// меряем чуть внутри каждой грани: сама вершина часто спрятана под соседней деталью
#pragma omp parallel for schedule(dynamic, 32)
	for (int i = 0; i < nf; i++) {
		V n = {0, 0, 0}, mid = {0, 0, 0};
		for (int j = 0; j < len[i]; j++) { n = add(n, cross(v[f[i][j]], v[f[i][(j + 1) % len[i]]]), 1); mid = add(mid, v[f[i][j]], 1.0f / len[i]); }
		if (dot(n, n) < 1e-18f) continue;
		n = unit(n);
		V t = unit(cross(n, fabsf(n.z) < 0.9f ? (V){0, 0, 1} : (V){1, 0, 0})), b = cross(n, t);
		for (int j = 0; j < len[i]; j++) {
			V o = add(add(v[f[i][j]], sub(mid, v[f[i][j]]), 0.3f), n, reach / 160);
			float lit = 0;
			for (int r = 0; r < RAYS; r++) {
				float q = sqrtf((r + 0.5f) / RAYS), a = r * 2.39996323f;
				V d = add(add((V){n.x * sqrtf(1 - q * q), n.y * sqrtf(1 - q * q), n.z * sqrtf(1 - q * q)}, t, q * cosf(a)), b, q * sinf(a));
				lit += powf(ray(o, d, reach) / reach, 0.7f) * (0.75f + 0.25f * d.z);
			}
			lit = fminf(1, lit / RAYS / 0.95f);
			if (lit > 0.06f) { // грань утоплена целиком: не считаем
#pragma omp atomic
				sum[f[i][j]] += lit;
#pragma omp atomic
				cnt[f[i][j]] += 1;
			}
		}
	}
	for (int i = 0; i < nv; i++) sum[i] = cnt[i] ? fmaxf(0.12f, sum[i] / cnt[i]) : 0.3f;
	fwrite(sum, 4, nv, stdout);
	return 0;
}
