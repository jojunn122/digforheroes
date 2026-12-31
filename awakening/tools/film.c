// Рисует кадры, записанные film.luau: примерный вид Roblox (свет, тени, неон, свечение). Это не Studio.
// gcc -O3 -march=native -fopenmp -o film film.c -lm ; film папка картинки ширина высота сглаживание > кадры.rgb
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <stdint.h>
#include <omp.h>
typedef struct { float x, y, z; } V;
static inline V v3(float x, float y, float z) { V a = { x, y, z }; return a; }
static inline V add(V a, V b) { return v3(a.x + b.x, a.y + b.y, a.z + b.z); }
static inline V sub(V a, V b) { return v3(a.x - b.x, a.y - b.y, a.z - b.z); }
static inline V mul(V a, float k) { return v3(a.x * k, a.y * k, a.z * k); }
static inline float dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static inline V cross(V a, V b) { return v3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x); }
static inline V norm(V a) { return mul(a, 1 / (sqrtf(dot(a, a)) + 1e-9f)); }
static inline float sat(float x) { return x < 0 ? 0 : x > 1 ? 1 : x; }
typedef struct { int nv, nf, nb; float size[3]; float *p, *n, *c, *f, *w, *b; } Mesh;
static Mesh *M; static int NM;
static float *rd(FILE *f, size_t n) { float *q = malloc(n * 4 + 4); if (fread(q, 4, n, f) != n) exit(3); return q; }
typedef struct { int w, h; uint8_t *d; } Tex; static Tex T[8]; static int NT;
typedef struct { int id, nv, hasn; float *p, *n; } Dyn;
typedef struct { float *a; Dyn *cur; } Frame; // cur: какая живая сетка сейчас у каждой детали
typedef struct { float t, r, g, b, a, add; } Frag;
typedef struct { Frag *f; int n, cap; } Cell;
typedef struct { float px, py, pz, cr, cg, cb, range, power, dx, dy, dz, cone, sh; } Lamp;
typedef struct { float *z; int S; V o, r, u, d; float half, f; } Shad; // f>0: конус
static float lin(float c) { return c <= .04045f ? c / 12.92f : powf((c + .055f) / 1.055f, 2.4f); }
static float srgb(float c) { c = sat(c); return c <= .0031308f ? c * 12.92f : 1.055f * powf(c, 1 / 2.4f) - .055f; }
static int cmp(const void *a, const void *b) { float x = ((Frag *)a)->t, y = ((Frag *)b)->t; return x < y ? -1 : x > y; }
static void lay(Cell *c, float t, float r, float g, float b, float a, float ad) { if (a < .003f) return; if (c->n == c->cap) { c->cap = c->cap ? c->cap * 2 : 6; c->f = realloc(c->f, c->cap * sizeof(Frag)); } c->f[c->n++] = (Frag){ t, r, g, b, a > 1 ? 1 : a, ad }; }
static void blur(float *img, int w, int h, int r) { if (r < 1) return; float *tmp = malloc(sizeof(float) * (w > h ? w : h) * 3); for (int ps = 0; ps < 3; ps++) for (int ax = 0; ax < 2; ax++) { int L = ax ? h : w, O = ax ? w : h, st = ax ? w * 3 : 3, os = ax ? 3 : w * 3; for (int o = 0; o < O; o++) { float *q = img + o * os, s[3] = { 0, 0, 0 }; for (int i = -r; i <= r; i++) { int x = i < 0 ? 0 : i >= L ? L - 1 : i; for (int c = 0; c < 3; c++) s[c] += q[x * st + c]; } for (int x = 0; x < L; x++) { for (int c = 0; c < 3; c++) tmp[x * 3 + c] = s[c] / (2 * r + 1); int a = x - r < 0 ? 0 : x - r, b = x + r + 1 >= L ? L - 1 : x + r + 1; for (int c = 0; c < 3; c++) s[c] += q[b * st + c] - q[a * st + c]; } for (int x = 0; x < L; x++) for (int c = 0; c < 3; c++) q[x * st + c] = tmp[x * 3 + c]; } } free(tmp); }
static float seen(Shad *s, V w, V n) {
	if (!s->z) return 1; V q = sub(add(w, mul(n, .05f)), s->o); float z = dot(q, s->d), x = dot(q, s->r), y = dot(q, s->u); if (s->f > 0) { if (z < .1f) return 1; x = x * s->f / z; y = y * s->f / z; } else { x /= s->half; y /= s->half; }
	x = (x * .5f + .5f) * s->S; y = (y * .5f + .5f) * s->S; if (x < 3 || y < 3 || x > s->S - 4 || y > s->S - 4) return 1; float a = 0; int X = x, Y = y; for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) a += s->z[(Y + j) * s->S + X + i] > z - .06f; return a / 25;
}
static void cast(Shad *s, V *w) { float x[3], y[3], z[3]; for (int i = 0; i < 3; i++) { V q = sub(w[i], s->o); z[i] = dot(q, s->d); x[i] = dot(q, s->r); y[i] = dot(q, s->u); if (s->f > 0) { if (z[i] < .2f) return; x[i] *= s->f / z[i]; y[i] *= s->f / z[i]; } else { x[i] /= s->half; y[i] /= s->half; } x[i] = (x[i] * .5f + .5f) * s->S; y[i] = (y[i] * .5f + .5f) * s->S; }
	float ar = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0]); if (fabsf(ar) < 1e-6f) return; int x0 = fmaxf(0, fminf(x[0], fminf(x[1], x[2]))), x1 = fminf(s->S - 1, fmaxf(x[0], fmaxf(x[1], x[2]))), y0 = fmaxf(0, fminf(y[0], fminf(y[1], y[2]))), y1 = fminf(s->S - 1, fmaxf(y[0], fmaxf(y[1], y[2])));
	for (int Y = y0; Y <= y1; Y++) for (int X = x0; X <= x1; X++) { float b = ((X + .5f - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (Y + .5f - y[0])) / ar, c = ((x[1] - x[0]) * (Y + .5f - y[0]) - (X + .5f - x[0]) * (y[1] - y[0])) / ar; if (b < 0 || c < 0 || b + c > 1) continue; float q = z[0] + (z[1] - z[0]) * b + (z[2] - z[0]) * c, *o = s->z + Y * s->S + X; if (q < *o) *o = q; } }
static void shot(Frame *fr, int W0, int H0, int SS, uint8_t *out) {
	float *h = fr->a; int W = W0 * SS, H = H0 * SS, N = W * H; V eye = v3(h[0], h[1], h[2]), R = v3(h[3], h[4], h[5]), U = v3(h[6], h[7], h[8]), L = v3(h[9], h[10], h[11]); float f = H / 2.f / tanf(h[12] * M_PI / 360);
	float sunB = h[13], hr = h[14]; float amb[3] = { h[15], h[16], h[17] }; int nd = h[27], np = h[28], nq = h[29], nl = h[30]; float *a = h + 31;
	for (int i = 0; i < nd; i++) { int nv = a[1], hn = a[2]; a += 3 + nv * 3 * (1 + hn); }
	float ang = (hr) / 24 * 2 * M_PI; V sun = norm(v3(sinf(ang), -cosf(ang), 0.001f));
	float *P = a, *q = a; for (int i = 0; i < np; i++) q += 23 + (int)q[22] * 12; float *Q = q; Lamp *A = (Lamp *)(Q + nq * 14);
	V **WP = calloc(np, sizeof(V *)), **WN = calloc(np, sizeof(V *)); float **PP = malloc(np * sizeof(float *)); q = P;
	for (int i = 0; i < np; i++) {
		PP[i] = q; int id = q[0]; Mesh *m = M + id; Dyn *d = fr->cur + id; int nb = q[22]; float *p = d->p ? d->p : m->p, *n = d->n ? d->n : m->n; V *w = WP[i] = malloc(m->nv * sizeof(V)), *wn = WN[i] = malloc(m->nv * sizeof(V)); float *c = q + 1, *r = q + 4, *B = q + 23;
		for (int k = 0; k < m->nv; k++) { V o = v3(p[k * 3], p[k * 3 + 1], p[k * 3 + 2]), on = v3(n[k * 3], n[k * 3 + 1], n[k * 3 + 2]);
			if (nb) { V s = { 0, 0, 0 }, sn = s; for (int j = 0; j < 4; j++) { float wt = m->w[k * 8 + j * 2 + 1]; if (wt <= 0) continue; int b = m->w[k * 8 + j * 2]; float *g = B + b * 12; V e = sub(o, v3(m->b[b * 3], m->b[b * 3 + 1], m->b[b * 3 + 2])); s = add(s, mul(v3(g[0] + g[3] * e.x + g[4] * e.y + g[5] * e.z, g[1] + g[6] * e.x + g[7] * e.y + g[8] * e.z, g[2] + g[9] * e.x + g[10] * e.y + g[11] * e.z), wt)); sn = add(sn, mul(v3(g[3] * on.x + g[4] * on.y + g[5] * on.z, g[6] * on.x + g[7] * on.y + g[8] * on.z, g[9] * on.x + g[10] * on.y + g[11] * on.z), wt)); } o = s; on = sn; }
			o = v3(o.x * q[13], o.y * q[14], o.z * q[15]); w[k] = v3(c[0] + r[0] * o.x + r[1] * o.y + r[2] * o.z, c[1] + r[3] * o.x + r[4] * o.y + r[5] * o.z, c[2] + r[6] * o.x + r[7] * o.y + r[8] * o.z); wn[k] = v3(r[0] * on.x + r[1] * on.y + r[2] * on.z, r[3] * on.x + r[4] * on.y + r[5] * on.z, r[6] * on.x + r[7] * on.y + r[8] * on.z); }
		q += 23 + nb * 12;
	}
	Shad sh[1 + 32]; memset(sh, 0, sizeof sh);
	#define SHAD(s, S_, o_, d_, half_, f_) { (s).S = S_; (s).z = malloc((S_) * (S_) * 4); for (int i = 0; i < (S_) * (S_); i++) (s).z[i] = 1e9; (s).o = o_; (s).d = norm(d_); (s).r = norm(cross((s).d, fabsf((s).d.y) > .95f ? v3(1, 0, 0) : v3(0, 1, 0))); (s).u = cross((s).r, (s).d); (s).half = half_; (s).f = f_; }
	SHAD(sh[0], 2048, add(v3(0, 2, 0), mul(sun, 80)), mul(sun, -1), 16, 0)
	for (int l = 0; l < nl && l < 32; l++) if (A[l].sh > 0 && A[l].cone > -1) SHAD(sh[l + 1], 1024, v3(A[l].px, A[l].py, A[l].pz), v3(A[l].dx, A[l].dy, A[l].dz), 1, 1 / tanf(acosf(A[l].cone)))
	for (int i = 0; i < np; i++) { q = PP[i]; Mesh *m = M + (int)q[0]; if (q[21] < .5f || q[19] < .5f) continue; for (int s = 0; s <= nl && s < 33; s++) if (sh[s].z) for (int t = 0; t < m->nf; t++) { V w[3]; for (int k = 0; k < 3; k++) w[k] = WP[i][(int)m->f[t * 3 + k]]; cast(sh + s, w); } }
	float *zb = malloc(N * 4); for (int i = 0; i < N; i++) zb[i] = 1e9; float *G = calloc(N, 7 * 4); Cell *cells = calloc(N, sizeof(Cell)); // G: цвет, нормаль, вид
	for (int pass = 0; pass < 2; pass++) for (int i = 0; i < np; i++) {
		q = PP[i]; Mesh *m = M + (int)q[0]; int clear = q[19] < .985f; if (clear != pass) continue; float *C = m->c; V col = v3(q[16], q[17], q[18]);
		for (int t = 0; t < m->nf; t++) {
			int id[3]; V rl[3]; float zz[3]; for (int k = 0; k < 3; k++) { id[k] = m->f[t * 3 + k]; rl[k] = sub(WP[i][id[k]], eye); zz[k] = dot(rl[k], L); }
			if (zz[0] < .05f && zz[1] < .05f && zz[2] < .05f) continue;
			V cp[4]; float bw[4][3]; int n = 0; for (int k = 0; k < 3; k++) { int g = (k + 1) % 3; float za = zz[k] - .05f, zc = zz[g] - .05f; if (za >= 0) { cp[n] = rl[k]; for (int j = 0; j < 3; j++) bw[n][j] = j == k; n++; } if ((za >= 0) != (zc >= 0)) { float u = za / (za - zc); cp[n] = add(rl[k], mul(sub(rl[g], rl[k]), u)); for (int j = 0; j < 3; j++) bw[n][j] = (j == k) * (1 - u) + (j == g) * u; n++; } }
			for (int e = 1; e + 1 < n; e++) { int ix[3] = { 0, e, e + 1 }; double sx[3], sy[3], sz[3]; for (int k = 0; k < 3; k++) { V w = cp[ix[k]]; sz[k] = fmaxf(dot(w, L), .049f); sx[k] = W / 2. + dot(w, R) * f / sz[k]; sy[k] = H / 2. - dot(w, U) * f / sz[k]; }
				double ar = (sx[1] - sx[0]) * (sy[2] - sy[0]) - (sx[2] - sx[0]) * (sy[1] - sy[0]); if (!(ar < -1e-5)) continue;
				int ax = fmax(0, fmin(sx[0], fmin(sx[1], sx[2]))), bx = fmin(W - 1, fmax(sx[0], fmax(sx[1], sx[2]))), ay = fmax(0, fmin(sy[0], fmin(sy[1], sy[2]))), by = fmin(H - 1, fmax(sy[0], fmax(sy[1], sy[2])));
				for (int y = ay; y <= by; y++) for (int x = ax; x <= bx; x++) { double X = x + .5, Y = y + .5, b = ((X - sx[0]) * (sy[2] - sy[0]) - (sx[2] - sx[0]) * (Y - sy[0])) / ar, c = ((sx[1] - sx[0]) * (Y - sy[0]) - (X - sx[0]) * (sy[1] - sy[0])) / ar, o = 1 - b - c; if (o < 0 || b < 0 || c < 0) continue; o /= sz[0]; b /= sz[1]; c /= sz[2]; double z = 1 / (o + b + c); int at = y * W + x; if (z >= zb[at]) continue; o *= z; b *= z; c *= z;
					float g[3]; for (int k = 0; k < 3; k++) g[k] = o * bw[ix[0]][k] + b * bw[ix[1]][k] + c * bw[ix[2]][k]; float cl[3], nn[3]; for (int k = 0; k < 3; k++) cl[k] = g[0] * C[id[0] * 3 + k] + g[1] * C[id[1] * 3 + k] + g[2] * C[id[2] * 3 + k];
					cl[0] *= col.x; cl[1] *= col.y; cl[2] *= col.z; int mat = q[20];
					if (clear) { float k = mat == 1 ? 1 : .22f; lay(cells + at, z, lin(cl[0]) * k, lin(cl[1]) * k, lin(cl[2]) * k, q[19], 0); continue; }
					V nv = add(mul(WN[i][id[0]], g[0]), add(mul(WN[i][id[1]], g[1]), mul(WN[i][id[2]], g[2]))); nv = norm(nv); zb[at] = z; float *o7 = G + (size_t)at * 7; o7[0] = lin(cl[0]); o7[1] = lin(cl[1]); o7[2] = lin(cl[2]); o7[3] = nv.x; o7[4] = nv.y; o7[5] = nv.z; o7[6] = mat; } } } }
	for (int i = 0; i < nq; i++) { float *e = Q + i * 14; V rel = sub(v3(e[0], e[1], e[2]), eye); float z = dot(rel, L); if (z < .5f) continue; float zs = z - e[13]; if (zs < .3f) zs = .3f; float r = e[3] * f / z, cx = W / 2.f + dot(rel, R) * f / z, cy = H / 2.f - dot(rel, U) * f / z; if (r < .5f || cx + r * 1.5f < 0 || cy + r * 1.5f < 0 || cx - r * 1.5f > W || cy - r * 1.5f > H) continue;
		float ca = cosf(e[4]), sa = sinf(e[4]), lt[3] = { amb[0] * .5f, amb[1] * .5f, amb[2] * .5f }; lt[0] += sunB * .16f; lt[1] += sunB * .16f; lt[2] += sunB * .16f; for (int l = 0; l < nl; l++) { V to = sub(v3(A[l].px, A[l].py, A[l].pz), v3(e[0], e[1], e[2])); float d = sqrtf(dot(to, to)); if (d >= A[l].range) continue; float k = 1 - d / A[l].range; if (A[l].cone > -1 && dot(mul(to, -1 / d), v3(A[l].dx, A[l].dy, A[l].dz)) < A[l].cone) k = 0; k = k * k * A[l].power * .28f; lt[0] += k * lin(A[l].cr); lt[1] += k * lin(A[l].cg); lt[2] += k * lin(A[l].cb); }
		float cr = lin(sat(e[5])) * (1 - e[12] + e[12] * lt[0]), cg = lin(sat(e[6])) * (1 - e[12] + e[12] * lt[1]), cb = lin(sat(e[7])) * (1 - e[12] + e[12] * lt[2]); float ex = fmaxf(1, fmaxf(e[5], fmaxf(e[6], e[7]))); cr *= ex; cg *= ex; cb *= ex; Tex *tx = T + (int)e[9]; int cell = e[10], gs = cell >= 0 ? tx->w / 4 : tx->w, ox = cell >= 0 ? cell % 4 * gs : 0, oy = cell >= 0 ? cell / 4 * gs : 0; float rr = r * 1.42f;
		for (int y = fmaxf(0, cy - rr); y <= fminf(H - 1, cy + rr); y++) for (int x = fmaxf(0, cx - rr); x <= fminf(W - 1, cx + rr); x++) { float X = (x + .5f - cx) / r, Y = (y + .5f - cy) / r, u = (X * ca + Y * sa) * .5f + .5f, v = (Y * ca - X * sa) * .5f + .5f; if (u < 0 || v < 0 || u >= 1 || v >= 1) continue; int at = y * W + x; float soft = sat((zb[at] - zs) / (e[3] * .35f + .02f)); if (soft <= 0) continue;
			float fx = u * (gs - 1), fy = v * (gs - 1); int ix = fx, iy = fy; fx -= ix; fy -= iy; float o[4] = { 0, 0, 0, 0 }; for (int k = 0; k < 4; k++) { uint8_t *d = tx->d + ((size_t)(oy + (iy + (k >> 1) < gs ? iy + (k >> 1) : iy)) * tx->w + ox + (ix + (k & 1) < gs ? ix + (k & 1) : ix)) * 4; float w = (k & 1 ? fx : 1 - fx) * (k >> 1 ? fy : 1 - fy); for (int c = 0; c < 4; c++) o[c] += w * d[c] / 255.f; }
			lay(cells + at, zs, cr * lin(o[0]), cg * lin(o[1]), cb * lin(o[2]), o[3] * e[8] * soft, e[11]); } }
	float *img = malloc((size_t)N * 12), *glow = malloc((size_t)N * 12);
	for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { int at = y * W + x; float *g = G + (size_t)at * 7, c[3] = { .01f, .012f, .014f }, gl[3] = { 0, 0, 0 }; if (zb[at] < 1e8) { int mat = g[6]; if (mat == 1) { for (int k = 0; k < 3; k++) { c[k] = g[k]; } float lm = fmaxf(c[0], fmaxf(c[1], c[2])); float hot = sat((lm - .35f) / .4f); for (int k = 0; k < 3; k++) gl[k] = c[k] * hot; }
			else { V wp = add(eye, mul(add(L, add(mul(R, (x + .5f - W / 2.f) / f), mul(U, (H / 2.f - y - .5f) / f))), zb[at])), n = v3(g[3], g[4], g[5]), vw = norm(sub(eye, wp)); float s = fmaxf(0, dot(n, sun)); if (s > 0) s *= seen(sh, wp, n); float up = .75f + .25f * n.y, lt[3], sp[3] = { 0, 0, 0 }; float gloss = mat == 2 ? 60 : mat == 3 ? 6 : 24, ks = mat == 2 ? .9f : mat == 3 ? .02f : .10f; for (int k = 0; k < 3; k++) lt[k] = amb[k] * .5f * up + s * sunB * .62f; { V hv = norm(add(vw, sun)); float q2 = powf(fmaxf(0, dot(n, hv)), gloss) * s * sunB * ks; for (int k = 0; k < 3; k++) sp[k] += q2; }
				for (int l = 0; l < nl; l++) { V to = sub(v3(A[l].px, A[l].py, A[l].pz), wp); float d = sqrtf(dot(to, to)); if (d >= A[l].range) continue; to = mul(to, 1 / (d + 1e-4f)); float nd2 = dot(n, to); if (nd2 <= 0) continue; float k = 1 - d / A[l].range; k = k * k * A[l].power * .62f; if (A[l].cone > -1) { float cs = -dot(to, v3(A[l].dx, A[l].dy, A[l].dz)); k *= sat((cs - A[l].cone) / (1 - A[l].cone) * 4); if (k > 0 && l < 32) k *= seen(sh + l + 1, wp, n); } if (k <= 0) continue; float lc[3] = { lin(A[l].cr), lin(A[l].cg), lin(A[l].cb) }; float q2 = powf(fmaxf(0, dot(n, norm(add(vw, to)))), gloss) * ks; for (int j = 0; j < 3; j++) { lt[j] += k * nd2 * lc[j]; sp[j] += k * q2 * lc[j]; } }
				float fr2 = powf(1 - fmaxf(0, dot(n, vw)), 4) * (mat == 2 ? .10f : .03f); for (int k = 0; k < 3; k++) c[k] = g[k] * lt[k] + sp[k] * (mat == 2 ? .5f : 1) + fr2 * amb[k]; } }
		Cell *cl = cells + at; if (cl->n) { qsort(cl->f, cl->n, sizeof(Frag), cmp); for (int i = cl->n - 1; i >= 0; i--) { Frag *e = cl->f + i; float kp = 1 - e->a * (1 - e->add), v[3] = { e->r, e->g, e->b }; for (int k = 0; k < 3; k++) { c[k] = c[k] * kp + v[k] * e->a; gl[k] *= kp; if (v[0] > .5f) gl[k] += v[k] * e->a * .8f; } } free(cl->f); }
		memcpy(img + (size_t)at * 3, c, 12); memcpy(glow + (size_t)at * 3, gl, 12); }
	// свечение: считаем вчетверо мельче
	int D = 2 * SS, w = W / D, hh = H / D; float *b1 = calloc((size_t)w * hh, 12), *b2; for (int y = 0; y < hh * D; y++) for (int x = 0; x < w * D; x++) for (int k = 0; k < 3; k++) { float c = img[((size_t)y * W + x) * 3 + k]; b1[((size_t)(y / D) * w + x / D) * 3 + k] += (glow[((size_t)y * W + x) * 3 + k] + fmaxf(0, fminf(c, 4) - 1.1f) * .5f) / (D * D); } b2 = malloc((size_t)w * hh * 12); memcpy(b2, b1, (size_t)w * hh * 12); blur(b1, w, hh, 3 * H0 / 720.f + .5f); blur(b2, w, hh, 13 * H0 / 720.f);
	float *fin = malloc((size_t)W0 * H0 * 12); float bi = h[24];
	for (int y = 0; y < H0; y++) for (int x = 0; x < W0; x++) for (int k = 0; k < 3; k++) { float s = 0; for (int j = 0; j < SS; j++) for (int i = 0; i < SS; i++) { float c = img[((size_t)(y * SS + j) * W + x * SS + i) * 3 + k]; c = c < .7f ? c : .7f + (1 - expf(-(c - .7f) / .3f)) * .3f; s += srgb(c); } fin[((size_t)y * W0 + x) * 3 + k] = lin(s / SS / SS); }
	if (h[25] > .6f) blur(fin, W0, H0, h[25] * H0 / 720 * .5f + .5f);
	float tint[3] = { h[21], h[22], h[23] };
	for (int y = 0; y < H0; y++) for (int x = 0; x < W0; x++) { float gx = (x + .5f) / 2 - .5f, gy = (y + .5f) / 2 - .5f; int X = gx < 0 ? 0 : gx, Y = gy < 0 ? 0 : gy; if (X > w - 2) X = w - 2; if (Y > hh - 2) Y = hh - 2; float ax = sat(gx - X), ay = sat(gy - Y), c[3]; for (int k = 0; k < 3; k++) { float s = 0; for (int j = 0; j < 4; j++) { size_t o = ((size_t)(Y + (j >> 1)) * w + X + (j & 1)) * 3 + k; s += (j & 1 ? ax : 1 - ax) * (j >> 1 ? ay : 1 - ay) * (b1[o] * .34f + b2[o] * .42f); } c[k] = srgb(fin[((size_t)y * W0 + x) * 3 + k] + s * bi); }
		float lm = c[0] * .3f + c[1] * .59f + c[2] * .11f; for (int k = 0; k < 3; k++) { float v = lm + (c[k] - lm) * (1 + h[20]); v = (v - .5f) * (1 + h[19]) + .5f + h[18]; v *= tint[k]; out[((size_t)y * W0 + x) * 3 + k] = sat(v * (1 - h[26])) * 255 + .5f; } }
	for (int i = 0; i < np; i++) { free(WP[i]); free(WN[i]); } free(WP); free(WN); free(PP); free(zb); free(G); free(cells); free(img); free(glow); free(b1); free(b2); free(fin); for (int i = 0; i < 33; i++) free(sh[i].z);
}
int main(int c, char **v) {
	char path[999]; int W = atoi(v[3]), H = atoi(v[4]), SS = atoi(v[5]); sprintf(path, "%s/meshes", v[1]); FILE *f = fopen(path, "rb"); float n; if (fread(&n, 4, 1, f) != 1) return 1; NM = n; M = calloc(NM, sizeof(Mesh));
	for (int i = 0; i < NM; i++) { Mesh *m = M + i; float h[6]; if (fread(h, 4, 6, f) != 6) return 2; m->nv = h[0]; m->nf = h[1]; m->nb = h[2]; m->p = rd(f, m->nv * 3); m->n = rd(f, m->nv * 3); m->c = rd(f, m->nv * 3); m->f = rd(f, m->nf * 3); if (m->nb) { m->w = rd(f, m->nv * 8); m->b = rd(f, m->nb * 3); } } fclose(f);
	f = fopen(v[2], "rb"); while (NT < 8) { int d[2]; if (fread(d, 4, 2, f) != 2) break; T[NT].w = d[0]; T[NT].h = d[1]; T[NT].d = malloc(d[0] * d[1] * 4); if (fread(T[NT].d, 4, d[0] * d[1], f) != (size_t)d[0] * d[1]) return 3; NT++; } fclose(f);
	int from = c > 6 ? atoi(v[6]) : 0, to = c > 7 ? atoi(v[7]) : 1 << 30, no = 0; Dyn *cur = calloc(NM, sizeof(Dyn)); enum { K = 8 }; Frame fr[K]; float *own[K]; uint8_t *out = malloc((size_t)W * H * 3 * K); int have = 0, end = 0;
	// живые сетки накапливаются: кадр хранит только то, что изменилось
	for (int file = 1; !end || have; ) { static FILE *g; if (!end && !g) { sprintf(path, "%s/f%04d", v[1], file++); g = fopen(path, "rb"); if (!g) end = 1; }
		if (!end) { uint32_t sz; if (fread(&sz, 4, 1, g) != 1) { fclose(g); g = 0; continue; } float *a = malloc(sz); if (fread(a, 1, sz, g) != sz) return 4; int nd = a[27]; float *q = a + 31; for (int i = 0; i < nd; i++) { int id = q[0], nv = q[1], hn = q[2]; Dyn *d = cur + id; d->p = realloc(d->p, nv * 12); memcpy(d->p, q + 3, nv * 12); if (hn) { d->n = realloc(d->n, nv * 12); memcpy(d->n, q + 3 + nv * 3, nv * 12); } d->nv = nv; q += 3 + nv * 3 * (1 + hn); }
			if (no >= from && no < to) { fr[have].a = own[have] = a; fr[have].cur = malloc(NM * sizeof(Dyn)); for (int i = 0; i < NM; i++) { Dyn e = cur[i]; if (e.p) { float *p = malloc(e.nv * 12); memcpy(p, e.p, e.nv * 12); e.p = p; if (e.n) { p = malloc(e.nv * 12); memcpy(p, e.n, e.nv * 12); e.n = p; } } fr[have].cur[i] = e; } have++; } else free(a); no++; if (no >= to) end = 1; }
		if (have == K || end) {
			#pragma omp parallel for schedule(dynamic)
			for (int i = 0; i < have; i++) shot(fr + i, W, H, SS, out + (size_t)i * W * H * 3);
			fwrite(out, 1, (size_t)have * W * H * 3, stdout); for (int i = 0; i < have; i++) { free(own[i]); for (int j = 0; j < NM; j++) { free(fr[i].cur[j].p); free(fr[i].cur[j].n); } free(fr[i].cur); } have = 0; } }
	return 0;
}
