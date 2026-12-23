// Время, шум и формы: всё, что не зависит от рисования.
import * as THREE from 'three';
import time from './time.json' with { type: 'json' };
export const V3 = (x, y, z) => new THREE.Vector3(x, y, z);
// ВРЕМЯ (секунды). Те же числа читает pose.luau и sound.py
export const T = time;
export const CUTS = [0, T.cut1, T.cut2, T.cut3, T.cut4, T.cut5, T.cut6, T.cut7, T.cut8, T.end];
export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
export const ss = (a, b, t) => { const k = clamp((t - a) / (b - a)); return k * k * (3 - 2 * k); };
export const lin = (a, b, t) => clamp((t - a) / (b - a));
export const mix = (a, b, k) => a + (b - a) * k;
export const out3 = (k) => 1 - (1 - clamp(k)) ** 3;
export function rngOf(seed) { let a = seed >>> 0; return () => { a |= 0; a = (a + 0x6d2b79f5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
const h1 = (n) => { const s = Math.sin(n * 127.1) * 43758.5453; return s - Math.floor(s); };
export const noise1 = (x) => { const i = Math.floor(x), f = x - i, u = f * f * (3 - 2 * f); return (h1(i) * (1 - u) + h1(i + 1) * u) * 2 - 1; };
const h3 = (x, y, z) => { const s = Math.sin(x * 127.1 + y * 311.7 + z * 74.7) * 43758.5453; return s - Math.floor(s); };
export function noise3(x, y, z) {
	const i = Math.floor(x), j = Math.floor(y), k = Math.floor(z); let f = x - i, g = y - j, h = z - k; f = f * f * (3 - 2 * f); g = g * g * (3 - 2 * g); h = h * h * (3 - 2 * h);
	const l = (a, b, t) => a + (b - a) * t;
	return l(l(l(h3(i, j, k), h3(i + 1, j, k), f), l(h3(i, j + 1, k), h3(i + 1, j + 1, k), f), g), l(l(h3(i, j, k + 1), h3(i + 1, j, k + 1), f), l(h3(i, j + 1, k + 1), h3(i + 1, j + 1, k + 1), f), g), h) * 2 - 1;
}

export const SEA = -1.1; // уровень воды: верх скалы на нуле
export const SUN = V3(0, 0.052, -1).normalize(); // герой стоит лицом к солнцу
export const HIT = V3(0, 0, -150); // где столкнутся волны

// ФОРМЫ
export function flat(tris) {
	const g = new THREE.BufferGeometry(), n = tris.length, p = new Float32Array(n * 3), q = new Float32Array(n * 3), a = V3(), b = V3(), c = V3();
	for (let i = 0; i < n; i += 3) { a.subVectors(tris[i + 1], tris[i]); b.subVectors(tris[i + 2], tris[i]); c.crossVectors(a, b).normalize(); for (let k = 0; k < 3; k++) { tris[i + k].toArray(p, (i + k) * 3); c.toArray(q, (i + k) * 3); } }
	g.setAttribute('position', new THREE.BufferAttribute(p, 3)); g.setAttribute('normal', new THREE.BufferAttribute(q, 3)); return g;
}
export function rock(seed, detail = 1, squash = 1, rough = 0.35) {
	const g = new THREE.IcosahedronGeometry(1, detail), p = g.attributes.position, t = [];
	for (let i = 0; i < p.count; i++) { const v = V3().fromBufferAttribute(p, i).normalize(); const k = 1 + rough * noise3(v.x * 1.7 + seed * 9.1, v.y * 1.7 + seed, v.z * 1.7) + rough * 0.5 * noise3(v.x * 4 + seed, v.y * 4, v.z * 4 + seed * 3); v.multiplyScalar(k); v.y *= squash; t.push(v); }
	return flat(t);
}
// СКАЛА под ногами: плоский верх, рваные бока уходят глубоко в воду (она отступит и покажет их)
export function skerry() {
	const N = 44, rows = [[0, 0, 0], [2.6, 0.02, 0.1], [4.7, -0.03, 0.35], [6.3, -0.16, 0.9], [7.3, -0.75, 1.1], [7.7, -1.7, 1.0], [8.4, -3.6, 1.3], [8.2, -6, 1.5], [9.8, -9.5, 1.8], [12, -16, 2]], t = [];
	const at = (j, i) => { const [r, y, w] = rows[j], a = (i % N) / N * 6.28318, k = r + w * (noise3(Math.cos(a) * 1.6 + j * 0.35, y * 0.25, Math.sin(a) * 1.6) + 0.6 * noise3(Math.cos(a) * 4.5, y * 0.7 + 9, Math.sin(a) * 4.5)); return V3(Math.cos(a) * k * 1.12, y + (j > 1 ? 0.10 * w * noise3(Math.cos(a) * 5, j * 3.1, Math.sin(a) * 5) : 0), Math.sin(a) * k * 0.92); };
	for (let j = 0; j < rows.length - 1; j++) for (let i = 0; i < N; i++) { const a = at(j, i), b = at(j, i + 1), c = at(j + 1, i), d = at(j + 1, i + 1); if ((i + j) % 2) t.push(a, b, c, b.clone(), d, c.clone()); else t.push(a, b, d, a.clone(), d.clone(), c); }
	return flat(t);
}

// ТРЕЩИНЫ ВОЗДУХА и молнии: ломаные в плоскости удара. Возвращает список { pts, w, at }: at = когда ветка начинает расти (доля)
export function bolts(seed, count, reach, bias) {
	const rnd = rngOf(seed), out = [];
	const grow = (x, y, z, a, len, w, lvl, at) => {
		const pts = [[x, y, z]]; let left = len, b = a, k = 0; const step0 = Math.max(0.35, len * 0.055);
		while (left > 0) {
			const st = step0 * (0.5 + 1.1 * rnd()); b = a + (rnd() - 0.5) * 1.25; x += Math.cos(b) * st; y += Math.sin(b) * st; z += (rnd() - 0.5) * st * 0.5; left -= st; pts.push([x, y, z]); k = 1 - left / len;
			if (lvl < 2 && rnd() < 0.34 && left > step0) grow(x, y, z, a + (rnd() < 0.5 ? -1 : 1) * (0.35 + rnd() * 0.75), left * (0.35 + 0.4 * rnd()), w * 0.55, lvl + 1, at + (1 - at) * k * 0.7);
		}
		out.push({ pts, w, at, seed: rnd() });
	};
	for (let i = 0; i < count; i++) { const a = (i + (rnd() - 0.5) * 0.8) / count * 6.28318, side = 0.5 + 0.5 * Math.cos(a); grow(Math.cos(a) * 0.45, Math.sin(a) * 0.45, 0, a, reach * (0.35 + 0.75 * rnd()) * mix(1, 0.45 + 0.8 * side, bias), 0.5 + 0.5 * rnd(), 0, 0); }
	return out;
}
