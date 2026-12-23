// Время, путь планеты, формы: всё, что не зависит от рисования.
import * as THREE from 'three';
export const V3 = (x, y, z) => new THREE.Vector3(x, y, z);
// ВРЕМЯ (секунды)
export const T = { cut1: 1.45, click: 2.62, cut2: 2.95, line0: 3.05, line1: 3.38, open0: 3.62, open1: 4.75, cut3: 4.45, spark: 4.66, cut4: 5.5, cut5: 6.5, dark0: 7.08, dark1: 7.5, hit: 7.6, cut6: 8.5, cut7: 9.1, cut8: 9.95, end: 12 };
export const CUTS = [0, T.cut1, T.cut2, T.cut3, T.cut4, T.cut5, T.cut6, T.cut7, T.cut8, T.end];
export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
export const ss = (a, b, t) => { const k = clamp((t - a) / (b - a)); return k * k * (3 - 2 * k); };
export const lin = (a, b, t) => clamp((t - a) / (b - a));
export const mix = (a, b, k) => a + (b - a) * k;
export const out3 = (k) => 1 - (1 - clamp(k)) ** 3;
export function rngOf(seed) { let a = seed >>> 0; return () => { a |= 0; a = (a + 0x6d2b79f5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
const h1 = (n) => { const s = Math.sin(n * 127.1) * 43758.5453; return s - Math.floor(s); };
export const noise1 = (x) => { const i = Math.floor(x), f = x - i, u = f * f * (3 - 2 * f); return (h1(i) * (1 - u) + h1(i + 1) * u) * 2 - 1; };
// трёхмерный шум для форм
const h3 = (x, y, z) => { const s = Math.sin(x * 127.1 + y * 311.7 + z * 74.7) * 43758.5453; return s - Math.floor(s); };
export function noise3(x, y, z) {
	const i = Math.floor(x), j = Math.floor(y), k = Math.floor(z); let f = x - i, g = y - j, h = z - k; f = f * f * (3 - 2 * f); g = g * g * (3 - 2 * g); h = h * h * (3 - 2 * h);
	const l = (a, b, t) => a + (b - a) * t;
	return l(l(l(h3(i, j, k), h3(i + 1, j, k), f), l(h3(i, j + 1, k), h3(i + 1, j + 1, k), f), g), l(l(h3(i, j, k + 1), h3(i + 1, j, k + 1), f), l(h3(i, j + 1, k + 1), h3(i + 1, j + 1, k + 1), f), g), h) * 2 - 1;
}
export const fbm = (x, y, z, o = 4) => { let a = 0.5, s = 0; for (let i = 0; i < o; i++) { s += a * noise3(x, y, z); x = x * 2.03 + 5.1; y = y * 2.03 + 1.7; z = z * 2.03 + 9.2; a *= 0.5; } return s; };

// ПЛАНЕТА: одна прямая, скорость только растёт, в T.hit стоп
export const R = 55;
export const C = V3(26, 19, -205); // где застряла
export const FROM = V3(-0.44, 0.55, -0.71).normalize(); // откуда летит (точка в разломе)
export const FALL = FROM.clone().negate();
const T0 = 4.4, DIST = 2600, POW = 2.2;
export const planetAt = (t) => { const u = clamp((t - T0) / (T.hit - T0)); return C.clone().addScaledVector(FROM, DIST * (1 - u ** POW)); };
export const planetSpeed = (t) => t >= T.hit ? 0 : DIST * POW * clamp((t - T0) / (T.hit - T0)) ** (POW - 1) / (T.hit - T0);
// разлом: большой круг через FROM
export const RIFT_T = V3(0.87, 0.47, 0.0); RIFT_T.addScaledVector(FROM, -RIFT_T.dot(FROM)).normalize();
export const RIFT_N = new THREE.Vector3().crossVectors(FROM, RIFT_T).normalize();

// ФОРМЫ
function flat(tris, extra) { // tris: массив точек по три, extra: { имя: [размер, значения на вершину] }
	const g = new THREE.BufferGeometry(), n = tris.length, p = new Float32Array(n * 3), q = new Float32Array(n * 3), a = V3(), b = V3(), c = V3();
	for (let i = 0; i < n; i += 3) {
		a.subVectors(tris[i + 1], tris[i]); b.subVectors(tris[i + 2], tris[i]); c.crossVectors(a, b).normalize();
		for (let k = 0; k < 3; k++) { tris[i + k].toArray(p, (i + k) * 3); c.toArray(q, (i + k) * 3); }
	}
	g.setAttribute('position', new THREE.BufferAttribute(p, 3)); g.setAttribute('normal', new THREE.BufferAttribute(q, 3));
	for (const k in extra || {}) g.setAttribute(k, new THREE.BufferAttribute(new Float32Array(extra[k][1]), extra[k][0]));
	return g;
}
export function rock(seed, detail = 1, squash = 1, rough = 0.35) {
	const g = new THREE.IcosahedronGeometry(1, detail), p = g.attributes.position, t = [];
	for (let i = 0; i < p.count; i++) {
		const v = V3().fromBufferAttribute(p, i).normalize(); const k = 1 + rough * noise3(v.x * 1.7 + seed * 9.1, v.y * 1.7 + seed, v.z * 1.7) + rough * 0.5 * noise3(v.x * 4 + seed, v.y * 4, v.z * 4 + seed * 3);
		v.multiplyScalar(k); v.y *= squash; t.push(v);
	}
	return flat(t);
}
// шестигранный столб базальта, верх сколот
export function column(seed) {
	const t = [], r = rngOf(seed), top = [], bot = [], n = 6; const tilt = r() * 6.28;
	for (let i = 0; i < n; i++) { const a = i / n * 6.2832, k = 0.9 + 0.2 * r(); top.push(V3(Math.cos(a) * k, 1 + 0.05 * Math.cos(a - tilt), Math.sin(a) * k)); bot.push(V3(Math.cos(a) * k * 1.04, 0, Math.sin(a) * k * 1.04)); }
	for (let i = 0; i < n; i++) { const j = (i + 1) % n; t.push(bot[i], top[i], top[j], bot[i], top[j], bot[j]); t.push(V3(0, 1, 0), top[j].clone(), top[i].clone()); }
	return flat(t.map((v) => v.clone()));
}
// обломок плиты: сплющенный многогранник
export function slab(seed) {
	const r = rngOf(seed), n = 7, a = [], b = [], t = [];
	for (let i = 0; i < n; i++) { const w = (i + r() * 0.6) / n * 6.2832, k = 0.65 + 0.5 * r(); a.push(V3(Math.cos(w) * k, 0.16 + 0.06 * r(), Math.sin(w) * k)); b.push(V3(Math.cos(w) * k * 0.8, -0.2 - 0.2 * r(), Math.sin(w) * k * 0.8)); }
	for (let i = 0; i < n; i++) { const j = (i + 1) % n; t.push(b[i], a[i], a[j], b[i], a[j], b[j], V3(0, 0.22, 0), a[j].clone(), a[i].clone(), V3(0, -0.45, 0), b[i].clone(), b[j].clone()); }
	return flat(t.map((v) => v.clone()));
}
// КОРА ПЛАНЕТЫ: куски, как у разбитого мяча. Между ними щели, в щелях видна лава
export function crust(count, seed) {
	const rnd = rngOf(seed), pts = [];
	for (let i = 0; i < count; i++) { const y = 1 - 2 * (i + 0.5) / count, a = i * 2.39996, r = Math.sqrt(1 - y * y); pts.push(V3(Math.cos(a) * r + (rnd() - 0.5) * 0.16, y + (rnd() - 0.5) * 0.16, Math.sin(a) * r + (rnd() - 0.5) * 0.16).normalize()); }
	const tris = [], id = [], depth = [], centers = [];
	pts.forEach((c, n) => {
		const ex = V3(0, 1, 0).cross(c).lengthSq() > 1e-3 ? V3(0, 1, 0).cross(c).normalize() : V3(1, 0, 0), ey = c.clone().cross(ex);
		let poly = [[-0.6, -0.6], [0.6, -0.6], [0.6, 0.6], [-0.6, 0.6]];
		for (const o of pts) { // режем касательный квадрат плоскостями посередине между соседями
			if (o === c || o.dot(c) < 0.55) continue;
			const d = c.clone().sub(o), A = d.dot(ex), B = d.dot(ey), K = d.dot(c), next = [];
			for (let i = 0; i < poly.length; i++) { const p = poly[i], q = poly[(i + 1) % poly.length], fp = p[0] * A + p[1] * B + K, fq = q[0] * A + q[1] * B + K; if (fp >= 0) next.push(p); if (fp * fq < 0) { const k = fp / (fp - fq); next.push([p[0] + (q[0] - p[0]) * k, p[1] + (q[1] - p[1]) * k]); } }
			poly = next;
		}
		const M = 30, rim = [], len = poly.map((p, i) => Math.hypot(p[0] - poly[(i + 1) % poly.length][0], p[1] - poly[(i + 1) % poly.length][1])), all = len.reduce((a, b) => a + b, 0);
		const mx = poly.reduce((a, p) => a + p[0], 0) / poly.length, my = poly.reduce((a, p) => a + p[1], 0) / poly.length;
		for (let i = 0; i < M; i++) { let s = i / M * all, k = 0; while (s > len[k]) { s -= len[k]; k++; } const p = poly[k], q = poly[(k + 1) % poly.length], u = s / len[k]; rim.push([p[0] + (q[0] - p[0]) * u, p[1] + (q[1] - p[1]) * u]); }
		const high = 0.985 + rnd() * 0.05, gap = 0.010 + rnd() * 0.012;
		const at = (i, k, rad) => {
			const p = rim[(i + M) % M], dx = p[0] - mx, dy = p[1] - my, L = Math.hypot(dx, dy), world = c.clone().addScaledVector(ex, p[0]).addScaledVector(ey, p[1]).normalize();
			const jag = 0.02 * noise3(world.x * 14, world.y * 14, world.z * 14), kk = k * Math.max(0.2, (L - gap - Math.max(0, jag)) / L), v = c.clone().addScaledVector(ex, mx + dx * kk).addScaledVector(ey, my + dy * kk).normalize();
			const bump = k < 0.95 ? 0.022 * noise3(v.x * 7, v.y * 7, v.z * 7) + 0.014 * noise3(v.x * 17, v.y * 17, v.z * 17) : 0.006 * noise3(v.x * 17, v.y * 17, v.z * 17);
			return v.multiplyScalar(rad * high + bump);
		};
		const rings = [[0.42, 1.012], [0.72, 1.005], [0.92, 0.992], [1, 0.965], [0.99, 0.9], [0.9, 0.82]], mid = c.clone().addScaledVector(ex, mx).addScaledVector(ey, my).normalize();
		const top = mid.clone().multiplyScalar(high * 1.015), bot = mid.clone().multiplyScalar(0.8); centers.push(mid.clone().multiplyScalar(0.93));
		const add = (a, b, d, u, v, w) => { tris.push(a, b, d); id.push(n, n, n); depth.push(u, v, w); };
		for (let i = 0; i < M; i++) {
			const g = rings.map(([k, r]) => [at(i, k, r), at(i + 1, k, r)]), D = [0, 0, 0.05, 0.35, 0.8, 1];
			add(top.clone(), g[0][0], g[0][1], 0, 0, 0);
			for (let j = 0; j < 5; j++) { add(g[j][0].clone(), g[j + 1][0].clone(), g[j + 1][1].clone(), D[j], D[j + 1], D[j + 1]); add(g[j][0].clone(), g[j + 1][1].clone(), g[j][1].clone(), D[j], D[j + 1], D[j]); }
			add(bot.clone(), g[5][1].clone(), g[5][0].clone(), 1, 1, 1);
		}
	});
	return { geo: flat(tris, { aPlate: [1, id], aDeep: [1, depth] }), centers, count };
}
// МЕЧ в осях рукояти: клинок смотрит в -Z. Возвращает { hilt, blade, sheath }: списки [точки, цвет, шероховатость, металл]
export function sword() {
	const lathe = (rows, n = 10, sx = 1, sy = 1) => { const t = [], at = (r, i) => V3(Math.cos(i / n * 6.2832) * r[1] * sx, Math.sin(i / n * 6.2832) * r[1] * sy, r[0]); for (let j = 0; j < rows.length - 1; j++) for (let i = 0; i < n; i++) { const a = at(rows[j], i), b = at(rows[j], i + 1), c = at(rows[j + 1], i), d = at(rows[j + 1], i + 1); t.push(a, c, b, b.clone(), c.clone(), d); } return t; };
	const hilt = [], blade = [], sheath = [];
	const STEEL = [0.80, 0.84, 0.94], SILVER = [0.62, 0.56, 0.78], INK = [0.012, 0.009, 0.018], CORD = [0.13, 0.035, 0.27];
	for (let i = 0; i < 9; i++) { const z = 0.52 - i * 0.1; hilt.push([lathe([[z, 0.074], [z - 0.012, 0.09], [z - 0.088, 0.09], [z - 0.1, 0.074]], 8, 0.86, 1.08), i % 2 ? INK : CORD, 0.55, 0]); }
	hilt.push([lathe([[0.63, 0], [0.62, 0.06], [0.58, 0.1], [0.5, 0.098], [0.5, 0]], 8, 0.86, 1.08), SILVER, 0.22, 1]);
	hilt.push([lathe([[-0.375, 0], [-0.375, 0.17], [-0.385, 0.205], [-0.415, 0.205], [-0.425, 0.17], [-0.425, 0]], 16), INK, 0.3, 0.6]);
	hilt.push([lathe([[-0.378, 0.19], [-0.386, 0.216], [-0.414, 0.216], [-0.422, 0.19]], 16), SILVER, 0.18, 1]);
	hilt.push([lathe([[-0.42, 0.075], [-0.5, 0.07], [-0.5, 0]], 8, 0.6, 1), SILVER, 0.2, 1]);
	const L = 2.42, w = 0.074, th = 0.019, ring = (z, y0, y1, k) => [V3(0, y0, z), V3(th * k, (y0 * 0.38 + y1 * 0.62), z), V3(th * 0.75 * k, y1, z), V3(-th * 0.75 * k, y1, z), V3(-th * k, (y0 * 0.38 + y1 * 0.62), z)];
	const rs = [ring(-0.44, -w, w, 1), ring(-L + 0.24, -w * 0.9, w * 0.95, 0.9), ring(-L + 0.1, -w * 0.45, w * 0.95, 0.75), ring(-L, w * 0.9, w * 0.96, 0.05)], t = [];
	for (let j = 0; j < 3; j++) for (let i = 0; i < 5; i++) { const a = rs[j][i], b = rs[j][(i + 1) % 5], c = rs[j + 1][i], d = rs[j + 1][(i + 1) % 5]; t.push(a.clone(), b.clone(), c.clone(), b.clone(), d.clone(), c.clone()); }
	blade.push([t, STEEL, 0.1, 1]);
	const E = 2.56; sheath.push([lathe([[-0.43, 0.06], [-0.43, 0.088], [-0.5, 0.09], [-1.2, 0.088], [-2.0, 0.083], [-E + 0.1, 0.078]], 14, 0.78, 1.12), INK, 0.07, 0]);
	sheath.push([lathe([[-0.428, 0.05], [-0.428, 0.098], [-0.5, 0.1], [-0.51, 0.088]], 14, 0.8, 1.12), SILVER, 0.18, 1]);
	sheath.push([lathe([[-E + 0.14, 0.079], [-E + 0.13, 0.092], [-E + 0.02, 0.086], [-E, 0.05], [-E, 0]], 14, 0.8, 1.12), SILVER, 0.2, 1]);
	for (const z of [-0.94, -1.0, -1.06]) sheath.push([lathe([[z + 0.026, 0.086], [z + 0.014, 0.104], [z - 0.014, 0.104], [z - 0.026, 0.086]], 12, 0.82, 1.1), CORD, 0.6, 0]);
	sheath.push([lathe([[-1.36, 0.086], [-1.365, 0.0925], [-1.385, 0.0925], [-1.39, 0.086]], 14, 0.79, 1.12), SILVER, 0.18, 1]);
	return { hilt, blade, sheath };
}
