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
typedef struct { float p[12], uv[8], cr, cg, cb, a[4], tex, le, bright, zoff; } Quad; // 31: частица, луч или лента с картинкой. le: 1 свет складывается, 0 обычная краска
typedef struct { float px, py, pz, cr, cg, cb, range, power; } Lamp; // 8
typedef struct { float p[8], cr, cg, cb, a0, a1, axis; } Gui; // 14
typedef struct { float t, r, g, b, a, e, le; } Frag;
typedef struct { Frag *f; int n, cap; float wall; } Cell; // wall: где ближайшее непрозрачное, дальше него ничего не видно и считать не надо
#define HID(c, d) ((c)->wall > 0 && (d) > (c)->wall)
static void lay(Cell *c, float t, float r, float g, float b, float a, float e, float le) { if (!(a >= 0.004f) || HID(c, t)) return; // пустые места картинки не храним: их больше всего
	if (a <= 0.004f) return;
	if (c->n == c->cap) { c->cap = c->cap ? c->cap * 2 : 8; c->f = realloc(c->f, c->cap * sizeof(Frag)); }
	if (a >= 0.999f && le == 0 && t > 0) c->wall = t;
	Frag q = { t, r, g, b, a > 1 ? 1 : a, e, le }; c->f[c->n++] = q;
}
static void put(Cell *c, float t, float r, float g, float b, float a, float e) { lay(c, t, r, g, b, a, e, 0); }
// ОБВОДКА Highlight (mat 8): деталь не рисуется, а отмечает свои точки. Потом вокруг отмеченного ложится линия толщиной в две точки
typedef struct { float t, r, g, b, a; } Mark;
static void mark(Mark **m, int n, int i, float t, Part *p) { if (!*m) *m = calloc(n, sizeof(Mark)); Mark *q = *m + i; if (!q->t || t < q->t) *q = (Mark){ t, p->cr, p->cg, p->cb, p->alpha }; }
// картинки из assets/fx: их распаковал film.py. У каждой уменьшенные копии, чтобы не рябило вдали
typedef struct { int w, h, n; uint8_t *lv[12]; } Tex;
static Tex *TEX; static int TEXES;
static void loadTex(const char *path) {
	FILE *f = fopen(path, "rb"); int n; if (!f || fread(&n, 4, 1, f) != 1) return;
	TEX = calloc(n, sizeof(Tex));
	for (int i = 0; i < n; i++) {
		int d[2]; if (fread(d, 4, 2, f) != 2) break; Tex *t = TEX + i; t->w = d[0]; t->h = d[1]; t->lv[0] = malloc((size_t)d[0] * d[1] * 4);
		if (fread(t->lv[0], 4, (size_t)d[0] * d[1], f) != (size_t)d[0] * d[1]) break;
		int w = d[0], h = d[1]; t->n = 1;
		while (w > 4 && h > 4 && t->n < 12) {
			int a = w / 2, b = h / 2; uint8_t *q = malloc((size_t)a * b * 4), *p = t->lv[t->n - 1];
			for (int y = 0; y < b; y++) for (int x = 0; x < a; x++) {
				int s[4] = { 0, 0, 0, 0 };
				for (int k = 0; k < 4; k++) { uint8_t *o = p + ((y * 2 + (k >> 1)) * w + x * 2 + (k & 1)) * 4; for (int c = 0; c < 3; c++) s[c] += o[c] * (o[3] + 1); s[3] += o[3]; }
				for (int c = 0; c < 3; c++) q[(y * a + x) * 4 + c] = s[c] / (s[3] + 4); q[(y * a + x) * 4 + 3] = s[3] / 4;
			}
			t->lv[t->n++] = q; w = a; h = b;
		}
		TEXES++;
	}
	fclose(f);
}
static void sample(Tex *t, int l, float u, float v, float *o) {
	if (l >= t->n) l = t->n - 1; if (l < 0) l = 0;
	int w = t->w >> l, h = t->h >> l; float x = u * w - 0.5f, y = v * h - 0.5f, fx = floorf(x), fy = floorf(y), ax = x - fx, ay = y - fy; o[0] = o[1] = o[2] = o[3] = 0;
	for (int k = 0; k < 4; k++) { int X = (int)fx + (k & 1), Y = (int)fy + (k >> 1); X = ((X % w) + w) % w; Y = Y < 0 ? 0 : Y >= h ? h - 1 : Y; float m = (k & 1 ? ax : 1 - ax) * (k >> 1 ? ay : 1 - ay); uint8_t *q = t->lv[l] + (Y * w + X) * 4; for (int c = 0; c < 4; c++) o[c] += q[c] * m / 255; }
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
// MFIX: сетку согнули на ходу. Тогда в MESH только сдвинутые треугольники: номер и 9 чисел на каждый, остальное берём у сетки MFIX - 1
// MLIVE: живая вода. Двигаются все точки: место и нормаль каждой вершины, номера вершин лежат у сетки MFIX - 1 в MIDX
static float **MESH, **MIDX; static int *MTRI, *MFIX, *MLIVE, MESHES;
static void loadMeshes(const char *path) {
	FILE *f = fopen(path, "rb"); float n; if (!f || fread(&n, 4, 1, f) != 1) return;
	MESH = malloc(sizeof(float *) * (n + 1)); MTRI = malloc(sizeof(int) * (n + 1)); MFIX = calloc(n + 1, sizeof(int)); MLIVE = calloc(n + 1, sizeof(int)); MIDX = calloc(n + 1, sizeof(float *));
	for (int i = 0; i < n; i++) { float t; if (fread(&t, 4, 1, f) != 1) break; int w = 27;
		if (t <= -1e6f) {
			float g[2]; if (fread(g, 4, 2, f) != 2) break; int b = -t - 1e6f; MFIX[i] = b; MLIVE[i] = g[0];
			if (g[1] > 0) { MIDX[b - 1] = malloc(12 * (size_t)g[1]); if (fread(MIDX[b - 1], 12, (size_t)g[1], f) != (size_t)g[1]) break; }
			MESH[i] = malloc(24 * (size_t)g[0]); if (fread(MESH[i], 24, (size_t)g[0], f) != (size_t)g[0]) break;
			MESHES++; continue;
		}
		if (t < 0) { MFIX[i] = -t; w = 10; if (fread(&t, 4, 1, f) != 1) break; } MTRI[i] = t; MESH[i] = malloc(w * 4 * (size_t)t + 4); if (fread(MESH[i], w * 4, t, f) != t) break; MESHES++; }
	fclose(f);
}
// ТЕНИ ОТ СОЛНЦА (SUN=1, для снимков карты): две карты глубины, ближняя у камеры и дальняя на всю карту.
// Покрытие детали + 10: она тень не бросает, как CastShadow = false. HAZE: дымка вдали, доля на 1 стад
#define SM 2048
typedef struct { float *z[2]; V c[2], r, u, d; float half[2]; } Shadow;
static __thread Shadow *SHM; static float HAZE = 0;
static void sray(Shadow *m, int g, V *w) { // треугольник в карту глубины
	float x[3], y[3], z[3], k = SM / (2 * m->half[g]);
	for (int i = 0; i < 3; i++) { V q = sub(w[i], m->c[g]); x[i] = dot(q, m->r) * k + SM / 2; y[i] = dot(q, m->u) * k + SM / 2; z[i] = dot(q, m->d); }
	float ar = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0]); if (fabsf(ar) < 1e-6f) return;
	int x0 = fmaxf(0, floorf(fminf(x[0], fminf(x[1], x[2])))), x1 = fminf(SM - 1, fmaxf(x[0], fmaxf(x[1], x[2]))), y0 = fmaxf(0, floorf(fminf(y[0], fminf(y[1], y[2])))), y1 = fminf(SM - 1, fmaxf(y[0], fmaxf(y[1], y[2])));
	for (int Y = y0; Y <= y1; Y++) for (int X = x0; X <= x1; X++) {
		float b = ((X + 0.5f - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (Y + 0.5f - y[0])) / ar, c = ((x[1] - x[0]) * (Y + 0.5f - y[0]) - (X + 0.5f - x[0]) * (y[1] - y[0])) / ar;
		if (b < 0 || c < 0 || b + c > 1) continue;
		float q = z[0] + (z[1] - z[0]) * b + (z[2] - z[0]) * c, *o = m->z[g] + Y * SM + X; if (q > *o) *o = q;
	}
}
static float lit(V w) { // какая доля солнца доходит до точки
	Shadow *m = SHM; if (!m) return 1;
	for (int g = 0; g < 2; g++) {
		V q = sub(w, m->c[g]); float k = SM / (2 * m->half[g]), x = dot(q, m->r) * k + SM / 2 - 0.5f, y = dot(q, m->u) * k + SM / 2 - 0.5f, z = dot(q, m->d) + (g ? 1.1f : 0.22f);
		if (x < 3 || y < 3 || x > SM - 4 || y > SM - 4) continue;
		float a = 0; int X = x, Y = y; float fx = x - X, fy = y - Y;
		for (int j = -1; j <= 2; j++) for (int i = -1; i <= 2; i++) { float wt = (i == -1 ? 1 - fx : i == 2 ? fx : 1) * (j == -1 ? 1 - fy : j == 2 ? fy : 1); if (m->z[g][(Y + j) * SM + X + i] <= z) a += wt; }
		return a / 9;
	}
	return 1;
}
// цвет точки: n и dd в осях детали, wp в мире
static void shade(Part *p, V n, V dd, V ls, V wp, float *day, Lamp *A, int nl, float *pr, float *pg, float *pb, float *pa, float *pe) {
	int mat = (int)p->mat % 10; float r = *pr, g = *pg, b = *pb, a = *pa, e = *pe;
	float face = fabsf(dot(n, dd)) / len(dd);
	static int flat = -1; if (flat < 0) flat = getenv("FLATNEON") != NULL; // FLATNEON=1: как если бы Roblox не показывал цвета вершин на Neon
	if (mat == 1) { e = 1; if (flat) { r = p->cr; g = p->cg; b = p->cb; } }
	else if (mat == 6) { r = p->cr; g = p->cg; b = p->cb; e = 0; } // подсветка Highlight: ровный цвет поверх рисунка сетки
	else if (mat == 2) { a *= powf(1 - fminf(1, face), 2.2f) * 1.1f; e = 0.8f; }
	else {
		float nl0 = dot(n, ls), see = SHM && nl0 > 0 && day[3] > 0 ? lit(wp) : 1, dif = 0.62f * fmaxf(0, nl0) * day[3] * see;
		float up = p->r[3] * n.x + p->r[4] * n.y + p->r[5] * n.z; dif += 0.08f * up * day[3];
		float lr = dif + 0.5f * day[0], lg = dif + 0.5f * day[1], lb = dif + 0.5f * day[2];
		V wn = v3(p->r[0] * n.x + p->r[1] * n.y + p->r[2] * n.z, up, p->r[6] * n.x + p->r[7] * n.y + p->r[8] * n.z);
		for (int k = 0; k < nl; k++) {
			V to = sub(v3(A[k].px, A[k].py, A[k].pz), wp); float ds = len(to); if (ds >= A[k].range) continue;
			float q = 1 - ds / A[k].range, m = q * q * A[k].power * 0.35f * (0.25f + 0.75f * fmaxf(0, dot(to, wn) / (ds + 0.01f)));
			lr += m * A[k].cr; lg += m * A[k].cg; lb += m * A[k].cb;
		}
		r *= lr; g *= lg; b *= lb;
		if (mat == 4 || mat == 5) { // металл и гладкое: блик
			V hv = sub(ls, mul(dd, 1 / len(dd))); float sp = fmaxf(0, dot(n, hv) / len(hv)); sp = powf(sp, mat == 4 ? 26 : 40) * (mat == 4 ? 0.55f : 0.16f);
			float rim = powf(1 - face, 3) * (mat == 4 ? 0.3f : 0.06f); sp *= day[3] * see; rim *= 0.3f + 0.7f * day[3]; r += sp + rim; g += sp + rim; b += sp + rim;
		}
		if (mat == 3) { a = a * 0.8f + 0.35f * powf(1 - face, 2.5f); r += 0.12f * day[3]; g += 0.12f * day[3]; b += 0.12f * day[3]; }
	}
	*pr = r; *pg = g; *pb = b; *pa = a; *pe = e;
}
static float SKY[3] = { -1, 0, 0 }; // SKY=0,0,0: ровный фон вместо неба (иконки)
static int SS = 1; // во сколько раз крупнее рисуем, потом усредняем: ровные края
typedef struct { float z; int i; } Near;
static int nearer(const void *a, const void *b) { const Near *x = a, *y = b; return x->z < y->z ? -1 : x->z > y->z ? 1 : x->i - y->i; }
static void draw(float *head, float *d, int W, int H, uint8_t *out) {
	int w0 = W, h0 = H; W *= SS; H *= SS;
	int np = head[1], ns = head[2], nq = head[3], nl = head[4], ng = head[5];
	V eye = v3(head[6], head[7], head[8]), R = v3(head[9], head[10], head[11]), U = v3(head[12], head[13], head[14]), L = v3(head[15], head[16], head[17]);
	float f = H / 2.0f / tanf(head[18] * M_PI / 360), glow = head[19];
	float ccB = head[20], ccC = head[21], ccS = head[22]; float tint[3] = { head[23], head[24], head[25] }, *day = head + 26; // day: свет в тени (3), солнце, цвет дымки (3), её сила
	Part *P = (Part *)d; Sprite *S = (Sprite *)(P + np); Quad *Q = (Quad *)(S + ns); Lamp *A = (Lamp *)(Q + nq); Gui *G = (Gui *)(A + nl);
	Cell *cells = calloc(W * H, sizeof(Cell)); Mark *marks = 0;
	V sun = mul(v3(0.4f, 0.8f, -0.5f), 1 / len(v3(0.4f, 0.8f, -0.5f)));
	SHM = 0;
	if (getenv("SUN") && day[3] > 0) {
		SHM = calloc(1, sizeof(Shadow)); SHM->d = sun; SHM->r = v3(sun.z, 0, -sun.x); SHM->r = mul(SHM->r, 1 / len(SHM->r)); V a = SHM->d, b = SHM->r; SHM->u = v3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x);
		SHM->half[0] = 75; SHM->half[1] = 330; V flat = v3(L.x, 0, L.z); float fl = len(flat); SHM->c[0] = add(eye, mul(flat, 62 / (fl + 1e-3f) * fminf(1, fl * 2))); SHM->c[1] = v3(0, eye.y > 900 ? 1000 : 0, 0);
		if (eye.y < 900) SHM->c[0] = v3(0, 0, 0);
		for (int g = 0; g < 2; g++) { SHM->z[g] = malloc(SM * SM * 4); for (int i = 0; i < SM * SM; i++) SHM->z[g][i] = -1e9; }
		for (int i = 0; i < np; i++) {
			Part *p = P + i; if (p->mat >= 10 || p->alpha < 0.6f || (int)p->mat == 1) continue;
			V c = v3(p->px, p->py, p->pz), h = v3(p->sx / 2, p->sy / 2, p->sz / 2); float rad = len(h); int kind = p->kind;
			for (int g = 0; g < 2; g++) {
				V q = sub(c, SHM->c[g]); if (fabsf(dot(q, SHM->r)) > SHM->half[g] + rad || fabsf(dot(q, SHM->u)) > SHM->half[g] + rad) continue;
				#define TOW(x_, y_, z_) add(c, v3(p->r[0] * (x_) + p->r[1] * (y_) + p->r[2] * (z_), p->r[3] * (x_) + p->r[4] * (y_) + p->r[5] * (z_), p->r[6] * (x_) + p->r[7] * (y_) + p->r[8] * (z_)))
				if (kind >= 10) { int id = kind - 10; if (id >= MESHES || MFIX[id]) continue; for (int t = 0; t < MTRI[id]; t++) { float *m = MESH[id] + t * 27; V w[3]; for (int k = 0; k < 3; k++) w[k] = TOW(m[k * 3] * h.x, m[k * 3 + 1] * h.y, m[k * 3 + 2] * h.z); sray(SHM, g, w); } }
				else if (kind == 1 || kind == 2) { // шар и цилиндр: многогранники
					int A = 14, N = kind == 1 ? 7 : 1;
					for (int j = 0; j < N; j++) for (int k = 0; k < A; k++) { V v[4]; for (int o = 0; o < 4; o++) { float t = (k + (o == 1 || o == 2)) * 2 * M_PI / A, y = j + (o > 1), l = kind == 1 ? cosf(y / N * M_PI) : y * 2 - 1, R2 = kind == 1 ? sinf(y / N * M_PI) : 1; v[o] = TOW(l * h.x, R2 * cosf(t) * h.y, R2 * sinf(t) * h.z); } V a1[3] = { v[0], v[1], v[2] }, b1[3] = { v[0], v[2], v[3] }; sray(SHM, g, a1); sray(SHM, g, b1);
						if (kind == 2) for (int e = 0; e < 2; e++) { V f1[3] = { e ? v[2] : v[0], e ? v[3] : v[1], TOW((e * 2 - 1) * h.x, 0, 0) }; sray(SHM, g, f1); } }
				} else {
					V v[8]; for (int k = 0; k < 8; k++) { float y = k & 2 ? h.y : -h.y; if (kind == 3 && !(k & 4)) y = -h.y; if (kind == 4 && ((k & 4) || !(k & 1))) y = -h.y; v[k] = TOW(k & 1 ? h.x : -h.x, y, k & 4 ? h.z : -h.z); }
					static const int F[6][4] = { { 0, 1, 3, 2 }, { 4, 5, 7, 6 }, { 0, 1, 5, 4 }, { 2, 3, 7, 6 }, { 0, 2, 6, 4 }, { 1, 3, 7, 5 } };
					for (int k = 0; k < 6; k++) { V a1[3] = { v[F[k][0]], v[F[k][1]], v[F[k][2]] }, b1[3] = { v[F[k][0]], v[F[k][2]], v[F[k][3]] }; sray(SHM, g, a1); sray(SHM, g, b1); }
				}
			}
		}
	}
	// сначала ближние детали: то, что за ними, отсеивается ещё до счёта
	Near *ord = malloc(sizeof(Near) * (np + 1));
	for (int i = 0; i < np; i++) { Part *p = P + i; ord[i].i = i; ord[i].z = dot(sub(v3(p->px, p->py, p->pz), eye), L) - 0.5f * sqrtf(p->sx * p->sx + p->sy * p->sy + p->sz * p->sz); }
	qsort(ord, np, sizeof(Near), nearer);
	for (int oi = 0; oi < np; oi++) {
		int i = ord[oi].i; float zn = ord[oi].z; // zn: ближе этого у детали ничего нет
		Part *p = P + i; V c = v3(p->px, p->py, p->pz), rel = sub(c, eye);
		float hx = p->sx / 2, hy = p->sy / 2, hz = p->sz / 2, rad = sqrtf(hx * hx + hy * hy + hz * hz), z = dot(rel, L);
		if (z < -rad) continue;
		int x0 = 0, x1 = W - 1, y0 = 0, y1 = H - 1;
		if (z > rad + 0.3f) {
			// рамка по углам коробки
			float lx = 1e9, hx2 = -1e9, ly = 1e9, hy2 = -1e9, zk = 1e9; int ok = 1;
			for (int k = 0; k < 8; k++) {
				float a = k & 1 ? hx : -hx, b = k & 2 ? hy : -hy, e = k & 4 ? hz : -hz;
				V q = add(rel, v3(p->r[0] * a + p->r[1] * b + p->r[2] * e, p->r[3] * a + p->r[4] * b + p->r[5] * e, p->r[6] * a + p->r[7] * b + p->r[8] * e));
				float zz = dot(q, L); if (zz < 0.05f) { ok = 0; break; } zk = fminf(zk, zz);
				float sx = W / 2.0f + dot(q, R) * f / zz, sy = H / 2.0f - dot(q, U) * f / zz;
				lx = fminf(lx, sx); hx2 = fmaxf(hx2, sx); ly = fminf(ly, sy); hy2 = fmaxf(hy2, sy);
			}
			if (ok) { zn = zk * 0.999f; x0 = fmaxf(0, floorf(lx)); x1 = fminf(W - 1, ceilf(hx2)); y0 = fmaxf(0, floorf(ly)); y1 = fminf(H - 1, ceilf(hy2)); }
		}
		#define LOC(v) v3(p->r[0] * (v).x + p->r[3] * (v).y + p->r[6] * (v).z, p->r[1] * (v).x + p->r[4] * (v).y + p->r[7] * (v).z, p->r[2] * (v).x + p->r[5] * (v).y + p->r[8] * (v).z)
		V o = mul(LOC(rel), -1), lR = LOC(R), lU = LOC(U), lL = LOC(L), ls = LOC(sun);
		int kind = p->kind;
		if (kind >= 10) {
			int id = kind - 10; if (id >= MESHES) continue;
			float *mesh = MESH[id], *bent = 0; int tris = MTRI[id];
			if (MFIX[id]) {
				int b = MFIX[id] - 1; bent = malloc(27 * 4 * (size_t)MTRI[b]); memcpy(bent, MESH[b], 27 * 4 * (size_t)MTRI[b]);
				if (MLIVE[id]) for (int t = 0; t < MTRI[b]; t++) for (int k = 0; k < 3; k++) { float *q = mesh + (int)MIDX[b][t * 3 + k] * 6; memcpy(bent + t * 27 + k * 3, q, 12); memcpy(bent + t * 27 + 9 + k * 3, q + 3, 12); }
				else for (int t = 0; t < tris; t++) memcpy(bent + (int)mesh[t * 10] * 27, mesh + t * 10 + 1, 36);
				mesh = bent; tris = MTRI[b];
			}
			for (int t = 0; t < tris; t++) {
				float *q = mesh + t * 27; V cw[4], cn[4], cl[4], cc[4], iw[3], in[3], il[3], ic[3]; int m = 0;
				for (int k = 0; k < 3; k++) {
					il[k] = v3(q[k * 3] * hx, q[k * 3 + 1] * hy, q[k * 3 + 2] * hz); in[k] = v3(q[9 + k * 3], q[10 + k * 3], q[11 + k * 3]); ic[k] = v3(q[18 + k * 3], q[19 + k * 3], q[20 + k * 3]);
					iw[k] = add(rel, v3(p->r[0] * il[k].x + p->r[1] * il[k].y + p->r[2] * il[k].z, p->r[3] * il[k].x + p->r[4] * il[k].y + p->r[5] * il[k].z, p->r[6] * il[k].x + p->r[7] * il[k].y + p->r[8] * il[k].z));
				}
				// треугольник, который уходит камере за спину, обрезаем, а не выбрасываем: иначе большие плиты под камерой пропадают
				for (int k = 0; k < 3; k++) {
					int g = (k + 1) % 3; float za = dot(iw[k], L) - 0.05f, zb = dot(iw[g], L) - 0.05f;
					if (za >= 0) { cw[m] = iw[k]; cn[m] = in[k]; cl[m] = il[k]; cc[m++] = ic[k]; }
					if ((za >= 0) != (zb >= 0)) { float u = za / (za - zb); cw[m] = add(iw[k], mul(sub(iw[g], iw[k]), u)); cn[m] = add(in[k], mul(sub(in[g], in[k]), u)); cl[m] = add(il[k], mul(sub(il[g], il[k]), u)); cc[m++] = add(ic[k], mul(sub(ic[g], ic[k]), u)); }
				}
				for (int h = 1; h + 1 < m; h++) {
				double sx[3], sy[3], sz[3]; /* float рябил на длинных треугольниках у камеры */ V nn[3], lp[3], co[3];
				for (int k = 0; k < 3; k++) {
					int g = k ? h + k - 1 : 0; V w = cw[g]; nn[k] = cn[g]; lp[k] = cl[g]; co[k] = cc[g];
					sz[k] = fmaxf(dot(w, L), 0.049f); sx[k] = W / 2.0f + dot(w, R) * f / sz[k]; sy[k] = H / 2.0f - dot(w, U) * f / sz[k];
				}
				// видна только лицевая сторона: вершины против часовой стрелки (на экране Y вниз)
				double ar = (sx[1] - sx[0]) * (sy[2] - sy[0]) - (sx[2] - sx[0]) * (sy[1] - sy[0]); if (!(ar < -1e-4f)) continue;
				int ax = fmaxf(0, fminf(sx[0], fminf(sx[1], sx[2]))), bx = fminf(W - 1, fmaxf(sx[0], fmaxf(sx[1], sx[2]))), ay = fmaxf(0, fminf(sy[0], fminf(sy[1], sy[2]))), by = fminf(H - 1, fmaxf(sy[0], fmaxf(sy[1], sy[2])));
				for (int y = ay; y <= by; y++) {
				// в строке берём только кусок внутри треугольника (с запасом в точку): у длинных и тонких рамка почти пустая
				double Yy = y + 0.5, lo = ax, hi = bx, kb = (sy[2] - sy[0]) / ar, kc = -(sy[1] - sy[0]) / ar, b0 = (-sx[0] * (sy[2] - sy[0]) - (sx[2] - sx[0]) * (Yy - sy[0])) / ar, c0 = ((sx[1] - sx[0]) * (Yy - sy[0]) + sx[0] * (sy[1] - sy[0])) / ar;
				double k3[3] = { kb, kc, -kb - kc }, q3[3] = { b0, c0, 1 - b0 - c0 };
				for (int k = 0; k < 3; k++) { if (k3[k] > 1e-12) lo = fmax(lo, -q3[k] / k3[k] - 1.5); else if (k3[k] < -1e-12) hi = fmin(hi, -q3[k] / k3[k] + 1.5); }
				for (int x = lo; x <= hi; x++) {
					double X = x + 0.5, Y = y + 0.5, b = ((X - sx[0]) * (sy[2] - sy[0]) - (sx[2] - sx[0]) * (Y - sy[0])) / ar, c = ((sx[1] - sx[0]) * (Y - sy[0]) - (X - sx[0]) * (sy[1] - sy[0])) / ar, a = 1 - b - c;
					if (a < 0 || b < 0 || c < 0) continue;
					a /= sz[0]; b /= sz[1]; c /= sz[2]; double zz = 1 / (a + b + c); a *= zz; b *= zz; c *= zz;
					V n = add(mul(nn[0], a), add(mul(nn[1], b), mul(nn[2], c))); n = mul(n, 1 / (len(n) + 1e-6f));
					V loc = add(mul(lp[0], a), add(mul(lp[1], b), mul(lp[2], c)));
					float cr = p->cr * (a * co[0].x + b * co[1].x + c * co[2].x), cg = p->cg * (a * co[0].y + b * co[1].y + c * co[2].y), cb = p->cb * (a * co[0].z + b * co[1].z + c * co[2].z), al = p->alpha, e = 0;
					if ((int)p->mat % 10 == 8) { mark(&marks, W * H, y * W + x, zz, p); continue; }
					if (HID(cells + y * W + x, zz)) continue;
					V wp = add(eye, mul(add(L, add(mul(R, (X - W / 2.0f) / f), mul(U, (H / 2.0f - Y) / f))), zz));
					shade(p, n, sub(loc, o), ls, wp, day, A, nl, &cr, &cg, &cb, &al, &e);
					put(cells + y * W + x, zz, cr, cg, cb, al, e);
				}
				}
				}
			}
			free(bent);
			continue;
		}
		// тонкие детали: не тоньше пикселя, но прозрачнее
		float thin = 1, px = fmaxf(z, 1) / f; int over = (int)p->mat % 10 == 8; // over: виден сквозь всё
		float mn = kind == 1 ? fminf(hx, fminf(hy, hz)) : fminf(fmaxf(hx, hz), fminf(fmaxf(hx, hy), fmaxf(hy, hz)));
		if (mn * 2 < px) { float k = px / (mn * 2 + 1e-5f); if (k > 12) k = 12; thin = 1 / k; if (hx < px / 2) hx = fminf(px / 2, hx * k); if (hy < px / 2) hy = fminf(px / 2, hy * k); if (hz < px / 2) hz = fminf(px / 2, hz * k); }
		for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) {
			if (!over && HID(cells + y * W + x, zn)) continue;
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
			if ((int)p->mat % 10 == 8) { mark(&marks, W * H, y * W + x, t0, p); continue; }
			if (HID(cells + y * W + x, t0)) continue;
			float a = p->alpha * thin, r = p->cr, g = p->cg, b = p->cb, e = 0;
			shade(p, n, dd, ls, add(eye, mul(add(L, add(mul(R, u), mul(U, v))), t0)), day, A, nl, &r, &g, &b, &a, &e);
			put(cells + y * W + x, t0, r, g, b, a, e);
		}
	}
	if (marks) {
		int q = 2 * SS;
		for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) if (!marks[y * W + x].t) {
			Mark *m = 0; for (int j = -q; j <= q; j++) for (int i = -q; i <= q; i++) if (i * i + j * j <= q * q && x + i >= 0 && x + i < W && y + j >= 0 && y + j < H) { Mark *k = marks + (y + j) * W + x + i; if (k->t && (!m || k->t < m->t)) m = k; }
			if (m) put(cells + y * W + x, m->t, m->r, m->g, m->b, m->a, 0);
		}
		free(marks);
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
		int tri[2][3] = { { 0, 1, 2 }, { 0, 2, 3 } }; Tex *tx = q->tex >= 0 && q->tex < TEXES ? TEX + (int)q->tex : 0;
		for (int k = 0; k < 2; k++) {
			int a = tri[k][0], b = tri[k][1], c = tri[k][2]; float ar = (sx[b] - sx[a]) * (sy[c] - sy[a]) - (sx[c] - sx[a]) * (sy[b] - sy[a]); if (fabsf(ar) < 0.01f) continue;
			int lod = 0;
			if (tx) { float ta = fabsf((q->uv[b * 2] - q->uv[a * 2]) * (q->uv[c * 2 + 1] - q->uv[a * 2 + 1]) - (q->uv[c * 2] - q->uv[a * 2]) * (q->uv[b * 2 + 1] - q->uv[a * 2 + 1])) * tx->w * tx->h; lod = ta > fabsf(ar) ? (int)(0.5f * log2f(ta / fabsf(ar)) + 0.3f) : 0; }
			int x0 = fmaxf(0, fminf(sx[a], fminf(sx[b], sx[c]))), x1 = fminf(W - 1, fmaxf(sx[a], fmaxf(sx[b], sx[c]))), y0 = fmaxf(0, fminf(sy[a], fminf(sy[b], sy[c]))), y1 = fminf(H - 1, fmaxf(sy[a], fmaxf(sy[b], sy[c])));
			for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) {
				float X = x + 0.5f, Y = y + 0.5f, wb = ((X - sx[a]) * (sy[c] - sy[a]) - (sx[c] - sx[a]) * (Y - sy[a])) / ar, wc = ((sx[b] - sx[a]) * (Y - sy[a]) - (X - sx[a]) * (sy[b] - sy[a])) / ar, wa = 1 - wb - wc;
				if (wa < 0 || wb < 0 || wc < 0) continue;
				wa /= sz[a]; wb /= sz[b]; wc /= sz[c]; float zz = 1 / (wa + wb + wc); wa *= zz; wb *= zz; wc *= zz;
				float o[4] = { 1, 1, 1, 1 }, al = wa * q->a[a] + wb * q->a[b] + wc * q->a[c];
				if (tx) sample(tx, lod, wa * q->uv[a * 2] + wb * q->uv[b * 2] + wc * q->uv[c * 2], wa * q->uv[a * 2 + 1] + wb * q->uv[b * 2 + 1] + wc * q->uv[c * 2 + 1], o);
				float m = q->bright; lay(cells + y * W + x, fmaxf(0.1f, zz - q->zoff), q->cr * o[0] * m, q->cg * o[1] * m, q->cb * o[2] * m, al * o[3], 0.15f + 0.3f * q->le, q->le);
			}
		}
	}
	float *img = malloc(sizeof(float) * W * H * 3), *em = calloc(W * H * 3, sizeof(float));
	for (int i = 0; i < W * H; i++) {
		Cell *c = cells + i; float r = 0, g = 0, b = 0, left = 1; qsort(c->f, c->n, sizeof(Frag), cmp);
		for (int k = 0; k < c->n && left > 0.01f; k++) {
			Frag *q = c->f + k; float a = q->a * left; if (HAZE > 0) { float w = (1 - expf(-fmaxf(0, q->t - 60) * HAZE)) * 0.92f; q->r += (day[4] - q->r) * w; q->g += (day[5] - q->g) * w; q->b += (day[6] - q->b) * w; q->e *= 1 - w; } r += q->r * a; g += q->g * a; b += q->b * a;
			if (q->e > 0) { float l = fmaxf(q->r, fmaxf(q->g, q->b)), m = a * q->e * fmaxf(0, l - 0.35f) / 0.65f; em[i * 3] += q->r * m; em[i * 3 + 1] += q->g * m; em[i * 3 + 2] += q->b * m; }
			left -= a * (1 - q->le);
		}
		float y = (float)(i / W) / H, hz = day[7]; r += ((0.42f + 0.2f * y) * (1 - hz) + day[4] * hz) * left; g += ((0.62f + 0.18f * y) * (1 - hz) + day[5] * hz) * left; b += ((0.86f + 0.06f * y) * (1 - hz) + day[6] * hz) * left;
		if (SKY[0] >= 0) { float w = left; float y2 = (float)(i / W) / H; r += (SKY[0] - ((0.42f + 0.2f * y2) * (1 - hz) + day[4] * hz)) * w; g += (SKY[1] - ((0.62f + 0.18f * y2) * (1 - hz) + day[5] * hz)) * w; b += (SKY[2] - ((0.86f + 0.06f * y2) * (1 - hz) + day[6] * hz)) * w; }
		img[i * 3] = r; img[i * 3 + 1] = g; img[i * 3 + 2] = b; free(c->f);
	}
	free(ord); free(cells); if (SHM) { free(SHM->z[0]); free(SHM->z[1]); free(SHM); SHM = 0; }
	if (SS > 1) {
		float *im2 = calloc((size_t)w0 * h0 * 3, sizeof(float)), *em2 = calloc((size_t)w0 * h0 * 3, sizeof(float)), m = 1.0f / (SS * SS);
		// каждую точку сначала ограничиваем, как экран: иначе тонкие яркие линии толстеют
		for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { int a = (y * W + x) * 3, b = (y / SS * w0 + x / SS) * 3; for (int c = 0; c < 3; c++) { im2[b + c] += fminf(1.6f, img[a + c]) * m; em2[b + c] += em[a + c] * m; } }
		free(img); free(em); img = im2; em = em2; W = w0; H = h0;
	}
	float *e2 = malloc(sizeof(float) * W * H * 3); memcpy(e2, em, sizeof(float) * W * H * 3);
	blur(em, W, H, H / 110 + 1); blur(e2, W, H, H / 26);
	float k1 = 0.3f + 0.25f * glow, k2 = 0.3f + 0.45f * glow, shut = 1;
	if (head[0] > 0 && head[0] < 60) { shut = head[0]; k1 = 0.2f + 0.05f * glow; k2 = 0.17f + 0.08f * glow; }
	for (int i = 0; i < W * H; i++) {
		float c[3]; for (int k = 0; k < 3; k++) c[k] = (img[i * 3 + k] + em[i * 3 + k] * k1 + e2[i * 3 + k] * k2) * shut;
		float l = 0.3f * c[0] + 0.59f * c[1] + 0.11f * c[2];
		for (int k = 0; k < 3; k++) { float q = l + (c[k] - l) * (1 + ccS); q = (q - 0.5f) * (1 + ccC) + 0.5f + ccB; img[i * 3 + k] = q * tint[k]; }
	}
	// HOT=1: какая доля экрана выгорела в белое (все три цвета у потолка), по кадрам
	if (getenv("HOT")) { int hot = 0; for (int i = 0; i < W * H; i++) hot += img[i * 3] > 0.93f && img[i * 3 + 1] > 0.93f && img[i * 3 + 2] > 0.93f; fprintf(stderr, "HOT %.4f\n", (double)hot / (W * H)); }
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
	if (c < 4) return 1; if (getenv("SS")) SS = atoi(getenv("SS")); if (getenv("SKY")) sscanf(getenv("SKY"), "%f,%f,%f", SKY, SKY + 1, SKY + 2); if (getenv("HAZE")) HAZE = atof(getenv("HAZE"));
	char side[4096]; snprintf(side, sizeof side, "%s.mesh", v[1]); loadMeshes(side); if (getenv("TEX")) loadTex(getenv("TEX"));
	FILE *f = fopen(v[1], "rb"); int W = atoi(v[2]), H = atoi(v[3]);
	fseek(f, 0, SEEK_END); long n = ftell(f); rewind(f); float *buf = malloc(n); if (fread(buf, 1, n, f) != n) return 2; fclose(f);
	long total = n / 4, at = 0; int count = 0; long *pos = malloc(sizeof(long) * 100000);
	while (at < total) { pos[count++] = at; float *h = buf + at; at += 34 + (long)h[1] * 21 + (long)h[2] * 10 + (long)h[3] * 31 + (long)h[4] * 8 + (long)h[5] * 14; }
	// KEEP=3,17,40: рисовать только эти кадры, остальные чёрные (раскадровка без видео)
	char *keep = getenv("KEEP"); char *want = calloc(count + 1, 1);
	if (keep) for (char *q = keep; *q; ) { long k = strtol(q, &q, 10); if (k >= 0 && k < count) want[k] = 1; if (*q) q++; } else memset(want, 1, count);
	int B = 24; uint8_t *out = malloc((size_t)W * H * 3 * B);
	for (int i = 0; i < count; i += B) {
		int m = count - i < B ? count - i : B;
		#pragma omp parallel for schedule(dynamic)
		for (int k = 0; k < m; k++) if (want[i + k]) draw(buf + pos[i + k], buf + pos[i + k] + 34, W, H, out + (size_t)k * W * H * 3);
		fwrite(out, 1, (size_t)W * H * 3 * m, stdout);
	}
	return 0;
}
