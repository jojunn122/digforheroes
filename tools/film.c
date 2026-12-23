// Рисует кадры, которые записал tests/film.luau. Без Studio: детали, частицы, ленты, свет, свечение и интерфейс.
// Сборка: gcc -O3 -march=native -fopenmp -o film tools/film.c -lm
// Запуск: film кадры.bin ширина высота > кадры.rgb (сырые RGB, дальше ffmpeg или Pillow)
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <stdint.h>
typedef struct { float x, y, z; } V;
static inline V v3(float x, float y, float z) { V a = { x, y, z }; return a; }
static inline V add(V a, V b) { return v3(a.x + b.x, a.y + b.y, a.z + b.z); }
static inline V sub(V a, V b) { return v3(a.x - b.x, a.y - b.y, a.z - b.z); }
static inline V mul(V a, float k) { return v3(a.x * k, a.y * k, a.z * k); }
static inline float dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static inline float len(V a) { return sqrtf(dot(a, a)); }
typedef struct { float kind, mat, px, py, pz, r[9], sx, sy, sz, cr, cg, cb, alpha; } Part; // 21
typedef struct { float px, py, pz, size, cr, cg, cb, alpha, emit, soft; } Sprite; // 10
typedef struct { float p[12], cr, cg, cb, a0, a1; } Quad; // 17
typedef struct { float px, py, pz, cr, cg, cb, range, power; } Lamp; // 8
typedef struct { float p[8], cr, cg, cb, a0, a1, axis; } Gui; // 14
typedef struct { float t, r, g, b, a, e; } Frag;
typedef struct { Frag *f; int n, cap; } Cell;
static void put(Cell *c, float t, float r, float g, float b, float a, float e) {
	if (a <= 0.004f) return;
	if (c->n == c->cap) { c->cap = c->cap ? c->cap * 2 : 8; c->f = realloc(c->f, c->cap * sizeof(Frag)); }
	Frag q = { t, r, g, b, a > 1 ? 1 : a, e }; c->f[c->n++] = q;
}
static int cmp(const void *a, const void *b) { float x = ((Frag *)a)->t, y = ((Frag *)b)->t; return x < y ? -1 : x > y; }
static void blur(float *img, int w, int h, int r) {
	// три прохода среднего: почти гаусс
	float *tmp = malloc(sizeof(float) * (w > h ? w : h) * 3);
	for (int pass = 0; pass < 3; pass++) {
		for (int y = 0; y < h; y++) {
			float s[3] = { 0, 0, 0 }; float *row = img + y * w * 3;
			for (int i = -r; i <= r; i++) { int x = i < 0 ? 0 : i >= w ? w - 1 : i; for (int c = 0; c < 3; c++) s[c] += row[x * 3 + c]; }
			for (int x = 0; x < w; x++) {
				for (int c = 0; c < 3; c++) tmp[x * 3 + c] = s[c] / (2 * r + 1);
				int a = x - r < 0 ? 0 : x - r, b = x + r + 1 >= w ? w - 1 : x + r + 1;
				for (int c = 0; c < 3; c++) s[c] += row[b * 3 + c] - row[a * 3 + c];
			}
			memcpy(row, tmp, sizeof(float) * w * 3);
		}
		for (int x = 0; x < w; x++) {
			float s[3] = { 0, 0, 0 };
			for (int i = -r; i <= r; i++) { int y = i < 0 ? 0 : i >= h ? h - 1 : i; for (int c = 0; c < 3; c++) s[c] += img[(y * w + x) * 3 + c]; }
			for (int y = 0; y < h; y++) {
				for (int c = 0; c < 3; c++) tmp[y * 3 + c] = s[c] / (2 * r + 1);
				int a = y - r < 0 ? 0 : y - r, b = y + r + 1 >= h ? h - 1 : y + r + 1;
				for (int c = 0; c < 3; c++) s[c] += img[(b * w + x) * 3 + c] - img[(a * w + x) * 3 + c];
			}
			for (int y = 0; y < h; y++) for (int c = 0; c < 3; c++) img[(y * w + x) * 3 + c] = tmp[y * 3 + c];
		}
	}
	free(tmp);
}
// сетки MeshPart: треугольники от -1 до 1 в осях детали, 27 чисел на каждый
static float **MESH; static int *MTRI, MESHES;
static void loadMeshes(const char *path) {
	FILE *f = fopen(path, "rb"); float n; if (!f || fread(&n, 4, 1, f) != 1) return;
	MESH = malloc(sizeof(float *) * (n + 1)); MTRI = malloc(sizeof(int) * (n + 1));
	for (int i = 0; i < n; i++) { float t; if (fread(&t, 4, 1, f) != 1) break; MTRI[i] = t; MESH[i] = malloc(27 * 4 * (size_t)t); if (fread(MESH[i], 27 * 4, t, f) != t) break; MESHES++; }
	fclose(f);
}
// цвет точки: n и dd в осях детали, wp в мире
static void shade(Part *p, V n, V dd, V ls, V wp, Lamp *A, int nl, float *pr, float *pg, float *pb, float *pa, float *pe) {
	int mat = p->mat; float r = *pr, g = *pg, b = *pb, a = *pa, e = *pe;
	float face = fabsf(dot(n, dd)) / len(dd);
	if (mat == 1) { e = 1; }
	else if (mat == 2) { a *= powf(1 - fminf(1, face), 2.2f) * 1.1f; e = 0.8f; }
	else {
		float nl0 = dot(n, ls), dif = 0.5f + 0.62f * fmaxf(0, nl0) + 0.06f * n.y * 0;
		float up = p->r[3] * n.x + p->r[4] * n.y + p->r[5] * n.z; dif += 0.08f * up;
		float lr = dif, lg = dif, lb = dif;
		V wn = v3(p->r[0] * n.x + p->r[1] * n.y + p->r[2] * n.z, up, p->r[6] * n.x + p->r[7] * n.y + p->r[8] * n.z);
		for (int k = 0; k < nl; k++) {
			V to = sub(v3(A[k].px, A[k].py, A[k].pz), wp); float ds = len(to); if (ds >= A[k].range) continue;
			float q = 1 - ds / A[k].range, m = q * q * A[k].power * 0.35f * (0.25f + 0.75f * fmaxf(0, dot(to, wn) / (ds + 0.01f)));
			lr += m * A[k].cr; lg += m * A[k].cg; lb += m * A[k].cb;
		}
		r *= lr; g *= lg; b *= lb;
		if (mat == 4 || mat == 5) { // металл и гладкое: блик
			V hv = sub(ls, mul(dd, 1 / len(dd))); float sp = fmaxf(0, dot(n, hv) / len(hv)); sp = powf(sp, mat == 4 ? 26 : 40) * (mat == 4 ? 0.55f : 0.16f);
			float rim = powf(1 - face, 3) * (mat == 4 ? 0.3f : 0.06f); r += sp + rim; g += sp + rim; b += sp + rim;
		}
		if (mat == 3) { a = a * 0.8f + 0.35f * powf(1 - face, 2.5f); r += 0.12f; g += 0.12f; b += 0.12f; }
	}
	*pr = r; *pg = g; *pb = b; *pa = a; *pe = e;
}
static void draw(float *head, float *d, int W, int H, uint8_t *out) {
	int np = head[1], ns = head[2], nq = head[3], nl = head[4], ng = head[5];
	V eye = v3(head[6], head[7], head[8]), R = v3(head[9], head[10], head[11]), U = v3(head[12], head[13], head[14]), L = v3(head[15], head[16], head[17]);
	float f = H / 2.0f / tanf(head[18] * M_PI / 360), glow = head[19];
	float ccB = head[20], ccC = head[21], ccS = head[22]; float tint[3] = { head[23], head[24], head[25] };
	Part *P = (Part *)d; Sprite *S = (Sprite *)(P + np); Quad *Q = (Quad *)(S + ns); Lamp *A = (Lamp *)(Q + nq); Gui *G = (Gui *)(A + nl);
	Cell *cells = calloc(W * H, sizeof(Cell));
	V sun = mul(v3(0.4f, 0.8f, -0.5f), 1 / len(v3(0.4f, 0.8f, -0.5f)));
	for (int i = 0; i < np; i++) {
		Part *p = P + i; V c = v3(p->px, p->py, p->pz), rel = sub(c, eye);
		float hx = p->sx / 2, hy = p->sy / 2, hz = p->sz / 2, rad = sqrtf(hx * hx + hy * hy + hz * hz), z = dot(rel, L);
		if (z < -rad) continue;
		int x0 = 0, x1 = W - 1, y0 = 0, y1 = H - 1;
		if (z > rad + 0.3f) {
			// рамка по углам коробки
			float lx = 1e9, hx2 = -1e9, ly = 1e9, hy2 = -1e9; int ok = 1;
			for (int k = 0; k < 8; k++) {
				float a = k & 1 ? hx : -hx, b = k & 2 ? hy : -hy, e = k & 4 ? hz : -hz;
				V q = add(rel, v3(p->r[0] * a + p->r[1] * b + p->r[2] * e, p->r[3] * a + p->r[4] * b + p->r[5] * e, p->r[6] * a + p->r[7] * b + p->r[8] * e));
				float zz = dot(q, L); if (zz < 0.05f) { ok = 0; break; }
				float sx = W / 2.0f + dot(q, R) * f / zz, sy = H / 2.0f - dot(q, U) * f / zz;
				lx = fminf(lx, sx); hx2 = fmaxf(hx2, sx); ly = fminf(ly, sy); hy2 = fmaxf(hy2, sy);
			}
			if (ok) { x0 = fmaxf(0, floorf(lx)); x1 = fminf(W - 1, ceilf(hx2)); y0 = fmaxf(0, floorf(ly)); y1 = fminf(H - 1, ceilf(hy2)); }
		}
		#define LOC(v) v3(p->r[0] * (v).x + p->r[3] * (v).y + p->r[6] * (v).z, p->r[1] * (v).x + p->r[4] * (v).y + p->r[7] * (v).z, p->r[2] * (v).x + p->r[5] * (v).y + p->r[8] * (v).z)
		V o = mul(LOC(rel), -1), lR = LOC(R), lU = LOC(U), lL = LOC(L), ls = LOC(sun);
		int kind = p->kind;
		if (kind >= 10) {
			int id = kind - 10; if (id >= MESHES) continue;
			for (int t = 0; t < MTRI[id]; t++) {
				float *q = MESH[id] + t * 27; double sx[3], sy[3], sz[3]; /* float рябил на длинных треугольниках у камеры */ V nn[3], lp[3]; int ok = 1;
				for (int k = 0; k < 3; k++) {
					lp[k] = v3(q[k * 3] * hx, q[k * 3 + 1] * hy, q[k * 3 + 2] * hz); nn[k] = v3(q[9 + k * 3], q[10 + k * 3], q[11 + k * 3]);
					V w = add(rel, v3(p->r[0] * lp[k].x + p->r[1] * lp[k].y + p->r[2] * lp[k].z, p->r[3] * lp[k].x + p->r[4] * lp[k].y + p->r[5] * lp[k].z, p->r[6] * lp[k].x + p->r[7] * lp[k].y + p->r[8] * lp[k].z));
					sz[k] = dot(w, L); if (sz[k] < 0.05f) { ok = 0; break; }
					sx[k] = W / 2.0f + dot(w, R) * f / sz[k]; sy[k] = H / 2.0f - dot(w, U) * f / sz[k];
				}
				if (!ok) continue;
				// видна только лицевая сторона: вершины против часовой стрелки (на экране Y вниз)
				double ar = (sx[1] - sx[0]) * (sy[2] - sy[0]) - (sx[2] - sx[0]) * (sy[1] - sy[0]); if (ar >= -1e-4f) continue;
				int ax = fmaxf(0, fminf(sx[0], fminf(sx[1], sx[2]))), bx = fminf(W - 1, fmaxf(sx[0], fmaxf(sx[1], sx[2]))), ay = fmaxf(0, fminf(sy[0], fminf(sy[1], sy[2]))), by = fminf(H - 1, fmaxf(sy[0], fmaxf(sy[1], sy[2])));
				for (int y = ay; y <= by; y++) for (int x = ax; x <= bx; x++) {
					double X = x + 0.5, Y = y + 0.5, b = ((X - sx[0]) * (sy[2] - sy[0]) - (sx[2] - sx[0]) * (Y - sy[0])) / ar, c = ((sx[1] - sx[0]) * (Y - sy[0]) - (X - sx[0]) * (sy[1] - sy[0])) / ar, a = 1 - b - c;
					if (a < 0 || b < 0 || c < 0) continue;
					a /= sz[0]; b /= sz[1]; c /= sz[2]; double zz = 1 / (a + b + c); a *= zz; b *= zz; c *= zz;
					V n = add(mul(nn[0], a), add(mul(nn[1], b), mul(nn[2], c))); n = mul(n, 1 / (len(n) + 1e-6f));
					V loc = add(mul(lp[0], a), add(mul(lp[1], b), mul(lp[2], c)));
					float cr = p->cr * (a * q[18] + b * q[21] + c * q[24]), cg = p->cg * (a * q[19] + b * q[22] + c * q[25]), cb = p->cb * (a * q[20] + b * q[23] + c * q[26]), al = p->alpha, e = 0;
					V wp = add(eye, mul(add(L, add(mul(R, (X - W / 2.0f) / f), mul(U, (H / 2.0f - Y) / f))), zz));
					shade(p, n, sub(loc, o), ls, wp, A, nl, &cr, &cg, &cb, &al, &e);
					put(cells + y * W + x, zz, cr, cg, cb, al, e);
				}
			}
			continue;
		}
		// тонкие детали: не тоньше пикселя, но прозрачнее
		float thin = 1, px = fmaxf(z, 1) / f;
		float mn = kind == 1 ? fminf(hx, fminf(hy, hz)) : fminf(fmaxf(hx, hz), fminf(fmaxf(hx, hy), fmaxf(hy, hz)));
		if (mn * 2 < px) { float k = px / (mn * 2 + 1e-5f); if (k > 12) k = 12; thin = 1 / k; if (hx < px / 2) hx = fminf(px / 2, hx * k); if (hy < px / 2) hy = fminf(px / 2, hy * k); if (hz < px / 2) hz = fminf(px / 2, hz * k); }
		for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) {
			float u = (x + 0.5f - W / 2.0f) / f, v = (H / 2.0f - y - 0.5f) / f;
			V dd = add(lL, add(mul(lR, u), mul(lU, v)));
			float t0 = 0.05f, t1 = 1e9; V n = v3(0, 0, 0);
			#define CUT(ax, ay, az, h) { float den = dd.x * (ax) + dd.y * (ay) + dd.z * (az), num = (h) - (o.x * (ax) + o.y * (ay) + o.z * (az)); if (fabsf(den) < 1e-9f) { if (num < 0) t1 = -1; } else if (den < 0) { float t = num / den; if (t > t0) { t0 = t; n = v3(ax, ay, az); } } else t1 = fminf(t1, num / den); }
			if (kind == 1) {
				float ax = dd.x / hx, ay = dd.y / hy, az = dd.z / hz, bx = o.x / hx, by = o.y / hy, bz = o.z / hz;
				float a = ax * ax + ay * ay + az * az, b = bx * ax + by * ay + bz * az, q = bx * bx + by * by + bz * bz - 1, D = b * b - a * q;
				if (D < 0) continue;
				t0 = (-b - sqrtf(D)) / a;
				n = v3((o.x + dd.x * t0) / (hx * hx), (o.y + dd.y * t0) / (hy * hy), (o.z + dd.z * t0) / (hz * hz)); n = mul(n, 1 / len(n));
			} else {
				CUT(1, 0, 0, hx) CUT(-1, 0, 0, hx)
				if (kind == 2) {
					float a = dd.y * dd.y + dd.z * dd.z, b = o.y * dd.y + o.z * dd.z, q = o.y * o.y + o.z * o.z - hy * hy, D = b * b - a * q;
					if (D < 0 || a < 1e-9f) continue;
					float t = (-b - sqrtf(D)) / a; t1 = fminf(t1, (-b + sqrtf(D)) / a);
					if (t > t0) { t0 = t; n = v3(0, (o.y + dd.y * t) / hy, (o.z + dd.z * t) / hy); }
				} else {
					CUT(0, 1, 0, hy) CUT(0, -1, 0, hy) CUT(0, 0, 1, hz) CUT(0, 0, -1, hz)
					if (kind == 3) { float l = sqrtf(hy * hy + hz * hz); CUT(0, hz / l, -hy / l, 0) }
					if (kind == 4) { float l = sqrtf(hy * hy + hx * hx), q = sqrtf(hy * hy + hz * hz); CUT(-hy / l, hx / l, 0, 0) CUT(0, hz / q, hy / q, 0) }
				}
			}
			if (t1 <= t0 || t0 <= 0.05f) continue;
			float a = p->alpha * thin, r = p->cr, g = p->cg, b = p->cb, e = 0;
			shade(p, n, dd, ls, add(eye, mul(add(L, add(mul(R, u), mul(U, v))), t0)), A, nl, &r, &g, &b, &a, &e);
			put(cells + y * W + x, t0, r, g, b, a, e);
		}
	}
	for (int i = 0; i < ns; i++) {
		Sprite *s = S + i; V rel = sub(v3(s->px, s->py, s->pz), eye); float z = dot(rel, L); if (z < 0.6f) continue;
		float r = s->size / 2 * f / z, cx = W / 2.0f + dot(rel, R) * f / z, cy = H / 2.0f - dot(rel, U) * f / z, k = 1; if (r < 0.7f) { k = r * r / 0.49f; r = 0.7f; }
		if (cx + r < 0 || cy + r < 0 || cx - r > W || cy - r > H) continue;
		for (int y = fmaxf(0, cy - r); y <= fminf(H - 1, cy + r); y++) for (int x = fmaxf(0, cx - r); x <= fminf(W - 1, cx + r); x++) {
			float dx = (x + 0.5f - cx) / r, dy = (y + 0.5f - cy) / r, q = dx * dx + dy * dy; if (q > 1) continue;
			float m;
			if (s->soft > 0) { float w = sinf(dx * 5 + i) * cosf(dy * 6 + i * 2) * 0.25f; m = powf(1 - q, 1.5f) * (0.75f + w) * 0.5f; }
			else { float st = fmaxf(0, 1 - fabsf(dx) * 7) * (1 - fabsf(dy)) + fmaxf(0, 1 - fabsf(dy) * 7) * (1 - fabsf(dx)); m = fminf(1, powf(1 - q, 4) + st * 0.9f); }
			put(cells + y * W + x, z, s->cr, s->cg, s->cb, s->alpha * m * k, s->emit);
		}
	}
	for (int i = 0; i < nq; i++) {
		Quad *q = Q + i; float sx[4], sy[4], sz[4]; int ok = 1;
		for (int k = 0; k < 4; k++) { V rel = sub(v3(q->p[k * 3], q->p[k * 3 + 1], q->p[k * 3 + 2]), eye); sz[k] = dot(rel, L); if (sz[k] < 0.2f) ok = 0; sx[k] = W / 2.0f + dot(rel, R) * f / sz[k]; sy[k] = H / 2.0f - dot(rel, U) * f / sz[k]; }
		if (!ok) continue;
		int tri[2][3] = { { 0, 1, 2 }, { 0, 2, 3 } }; float al[4] = { q->a0, q->a0, q->a1, q->a1 };
		for (int k = 0; k < 2; k++) {
			int a = tri[k][0], b = tri[k][1], c = tri[k][2]; float ar = (sx[b] - sx[a]) * (sy[c] - sy[a]) - (sx[c] - sx[a]) * (sy[b] - sy[a]); if (fabsf(ar) < 0.01f) continue;
			int x0 = fmaxf(0, fminf(sx[a], fminf(sx[b], sx[c]))), x1 = fminf(W - 1, fmaxf(sx[a], fmaxf(sx[b], sx[c]))), y0 = fmaxf(0, fminf(sy[a], fminf(sy[b], sy[c]))), y1 = fminf(H - 1, fmaxf(sy[a], fmaxf(sy[b], sy[c])));
			for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) {
				float X = x + 0.5f, Y = y + 0.5f, wb = ((X - sx[a]) * (sy[c] - sy[a]) - (sx[c] - sx[a]) * (Y - sy[a])) / ar, wc = ((sx[b] - sx[a]) * (Y - sy[a]) - (X - sx[a]) * (sy[b] - sy[a])) / ar, wa = 1 - wb - wc;
				if (wa < 0 || wb < 0 || wc < 0) continue;
				put(cells + y * W + x, wa * sz[a] + wb * sz[b] + wc * sz[c], q->cr, q->cg, q->cb, wa * al[a] + wb * al[b] + wc * al[c], 1);
			}
		}
	}
	float *img = malloc(sizeof(float) * W * H * 3), *em = calloc(W * H * 3, sizeof(float));
	for (int i = 0; i < W * H; i++) {
		Cell *c = cells + i; float r = 0, g = 0, b = 0, left = 1; qsort(c->f, c->n, sizeof(Frag), cmp);
		for (int k = 0; k < c->n && left > 0.01f; k++) {
			Frag *q = c->f + k; float a = q->a * left; r += q->r * a; g += q->g * a; b += q->b * a;
			if (q->e > 0) { float l = fmaxf(q->r, fmaxf(q->g, q->b)), m = a * q->e * fmaxf(0, l - 0.35f) / 0.65f; em[i * 3] += q->r * m; em[i * 3 + 1] += q->g * m; em[i * 3 + 2] += q->b * m; }
			left -= a;
		}
		float y = (float)(i / W) / H; r += (0.42f + 0.2f * y) * left; g += (0.62f + 0.18f * y) * left; b += (0.86f + 0.06f * y) * left;
		img[i * 3] = r; img[i * 3 + 1] = g; img[i * 3 + 2] = b; free(c->f);
	}
	free(cells);
	float *e2 = malloc(sizeof(float) * W * H * 3); memcpy(e2, em, sizeof(float) * W * H * 3);
	blur(em, W, H, H / 110 + 1); blur(e2, W, H, H / 26);
	float k1 = 0.3f + 0.25f * glow, k2 = 0.3f + 0.45f * glow;
	for (int i = 0; i < W * H; i++) {
		float c[3]; for (int k = 0; k < 3; k++) c[k] = img[i * 3 + k] + em[i * 3 + k] * k1 + e2[i * 3 + k] * k2;
		float l = 0.3f * c[0] + 0.59f * c[1] + 0.11f * c[2];
		for (int k = 0; k < 3; k++) { float q = l + (c[k] - l) * (1 + ccS); q = (q - 0.5f) * (1 + ccC) + 0.5f + ccB; img[i * 3 + k] = q * tint[k]; }
	}
	for (int i = 0; i < ng; i++) {
		Gui *g = G + i; float lx = 1e9, hx = -1e9, ly = 1e9, hy = -1e9;
		for (int k = 0; k < 4; k++) { lx = fminf(lx, g->p[k * 2]); hx = fmaxf(hx, g->p[k * 2]); ly = fminf(ly, g->p[k * 2 + 1]); hy = fmaxf(hy, g->p[k * 2 + 1]); }
		float ux = g->p[2] - g->p[0], uy = g->p[3] - g->p[1], vx = g->p[6] - g->p[0], vy = g->p[7] - g->p[1], uu = ux * ux + uy * uy, vv = vx * vx + vy * vy; if (uu < 0.01f || vv < 0.01f) continue;
		float lu = sqrtf(uu), lv = sqrtf(vv);
		for (int y = fmaxf(0, floorf(ly - 1)); y <= fminf(H - 1, hy + 1); y++) for (int x = fmaxf(0, floorf(lx - 1)); x <= fminf(W - 1, hx + 1); x++) {
			float X = x + 0.5f - g->p[0], Y = y + 0.5f - g->p[1], u = (X * ux + Y * uy) / uu, v = (X * vx + Y * vy) / vv;
			float cu = fminf(fminf(u, 1 - u) * lu + 0.5f, 1), cv = fminf(fminf(v, 1 - v) * lv + 0.5f, 1); if (cu <= 0 || cv <= 0) continue;
			int ax = g->axis; float w = ax == 0 ? 0 : ax == 1 ? u : ax == 2 ? v : ax == 3 ? 1 - u : 1 - v; if (w < 0) w = 0; if (w > 1) w = 1;
			float a = (g->a0 + (g->a1 - g->a0) * w) * cu * cv; float *q = img + (y * W + x) * 3;
			q[0] += (g->cr - q[0]) * a; q[1] += (g->cg - q[1]) * a; q[2] += (g->cb - q[2]) * a;
		}
	}
	for (int i = 0; i < W * H * 3; i++) { float q = img[i]; out[i] = q <= 0 ? 0 : q >= 1 ? 255 : (uint8_t)(q * 255 + 0.5f); }
	free(img); free(em); free(e2);
}
int main(int c, char **v) {
	if (c < 4) return 1;
	char side[4096]; snprintf(side, sizeof side, "%s.mesh", v[1]); loadMeshes(side);
	FILE *f = fopen(v[1], "rb"); int W = atoi(v[2]), H = atoi(v[3]);
	fseek(f, 0, SEEK_END); long n = ftell(f); rewind(f); float *buf = malloc(n); if (fread(buf, 1, n, f) != n) return 2; fclose(f);
	long total = n / 4, at = 0; int count = 0; long *pos = malloc(sizeof(long) * 100000);
	while (at < total) { pos[count++] = at; float *h = buf + at; at += 26 + (long)h[1] * 21 + (long)h[2] * 10 + (long)h[3] * 17 + (long)h[4] * 8 + (long)h[5] * 14; }
	// KEEP=3,17,40: рисовать только эти кадры, остальные чёрные (раскадровка без видео)
	char *keep = getenv("KEEP"); char *want = calloc(count + 1, 1);
	if (keep) for (char *q = keep; *q; ) { long k = strtol(q, &q, 10); if (k >= 0 && k < count) want[k] = 1; if (*q) q++; } else memset(want, 1, count);
	int B = 24; uint8_t *out = malloc((size_t)W * H * 3 * B);
	for (int i = 0; i < count; i += B) {
		int m = count - i < B ? count - i : B;
		#pragma omp parallel for schedule(dynamic)
		for (int k = 0; k < m; k++) if (want[i + k]) draw(buf + pos[i + k], buf + pos[i + k] + 26, W, H, out + (size_t)k * W * H * 3);
		fwrite(out, 1, (size_t)W * H * 3 * m, stdout);
	}
	return 0;
}
