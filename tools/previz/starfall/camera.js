// КАМЕРА: свой ракурс у каждого куска времени.
import { V3, T, ss, lin, mix, clamp, out3, noise1, planetAt, C, FROM, FALL, RIFT_N, RIFT_T } from './world.js';
const lerp = (a, b, k) => a.clone().lerp(b, k);
const jit = (t, k, f = 23) => V3(noise1(t * f) * k, noise1(t * f + 40) * k, noise1(t * f + 80) * k);
export function shot(t, hero) {
	const a = t - T.hit;
	if (t < T.cut1) { // клинок поднимается перед лицом, снизу и сбоку
		const k = ss(0, T.cut1, t); return { eye: lerp(V3(-2.6, 3.3, -8.6), V3(-1.9, 3.5, -7.4), k), at: lerp(V3(0.35, 4.0, 0), V3(0.35, 4.6, 0), k), fov: 40, roll: 0.03, shadow: 9 };
	}
	if (t < T.cut2) { // руки и ножны крупно. После щелчка камера едет за бликом к концу ножен
		const g = hero.on('case', -0.45), tip = hero.on('case', -2.3), e = ss(T.cut1, T.click, t), k = ss(T.click, T.click + 0.34, t), m = lerp(g, tip, 0.26 + 0.40 * k);
		const ax = tip.clone().sub(g).normalize(), side = V3(-0.42, 0.16, -0.95).normalize(); const eye = m.clone().addScaledVector(side, mix(3.5, 2.9, e) - 0.1 * k).addScaledVector(ax, 0.25);
		return { eye, at: m, fov: 38, roll: mix(-0.44, -0.60, e), shadow: 7, near: 0.05 };
	}
	if (t < T.cut3) { // крошечная фигура, огромное небо
		const k = ss(T.cut2, T.cut3, t); return { eye: V3(7.5, 1.5, 24 - 2.2 * k), at: V3(-6, 15.5, -20), fov: 74, shadow: 30 };
	}
	if (t < T.cut4) { // в глубину космоса
		const k = lin(T.cut3, T.cut4, t); const d = FROM.clone().addScaledVector(RIFT_T, 0.10 - 0.05 * k).addScaledVector(RIFT_N, 0.015); return { eye: V3(2, 60, 9), at: V3(2, 60, 9).addScaledVector(d, 100), fov: mix(44, 33, ss(0, 1, k)), roll: 0.16 - 0.05 * k, shadow: 0 };
	}
	if (t < T.cut5) { // камера висит в небе, планета вырастает, проходит вплотную и уходит вниз
		const Q0 = planetAt(6.22), e2 = V3().crossVectors(FALL, RIFT_N).normalize(), eye = Q0.clone().addScaledVector(RIFT_N, 96).addScaledVector(e2, 62); const P = planetAt(t), look = lerp(P, planetAt(t + 0.05), 1);
		const near = Math.exp(-(((t - 6.22) / 0.20) ** 2)); return { eye: eye.add(jit(t, 1.6 * near, 30)), at: look, fov: mix(56, 64, near), roll: mix(0.12, -0.10, ss(6.0, 6.42, t)), shadow: 0, near: 1 };
	}
	if (t < T.cut6) { // за спиной: он маленький, планета огромная. Удар в том же кадре
		const k = ss(T.cut5, T.hit, t), pull = a > 0 ? out3(a / 0.9) : 0, rum = t < T.hit ? 0.05 * ss(6.9, 7.5, t) : 0; const sh = a > 0 ? 0.85 * Math.exp(-a * 4.2) : rum;
		return { eye: V3(7.0 - 0.5 * k, 1.5 + 0.1 * k, 12.6 - 2.2 * k + 1.8 * pull).add(jit(t, sh * 0.42, 27)), at: V3(4, 33, -120).add(jit(t + 9, sh * 6.5, 27)), fov: 56 - 3 * k + 5 * pull, roll: noise1(t * 25 + 7) * sh * 0.05, shadow: 26 };
	}
	if (t < T.cut7) { // лицо против взрыва: он не моргнул
		const k = lin(T.cut6, T.cut7, t), sh = 0.05 * (1 - 0.6 * k); return { eye: V3(-2.4 + 0.3 * k, 2.9, -6.9 + 0.8 * k).add(jit(t, sh, 24)), at: V3(0.3, 4.2, 0).add(jit(t + 5, sh, 24)), fov: 38, roll: -0.05, shadow: 12 };
	}
	if (t < T.cut8) { // воронка: планета застряла и гаснет
		const k = lin(T.cut7, T.cut8, t); return { eye: lerp(V3(-84, 40, -62), V3(-74, 37, -72), k), at: lerp(V3(24, 17, -205), V3(24, 21, -205), k), fov: 46, roll: 0.02, shadow: 160, focus: V3(-20, 5, -140) };
	}
	// тишина: он спокоен, за спиной ветер уносит последнее
	const k = ss(T.cut8 - 0.6, T.end + 0.4, t); return { eye: V3(4.1 - 0.5 * k, 2.5 + 0.2 * k, 8.7 - 0.6 * k), at: V3(6.6 - 0.3 * k, 6.2 + 0.7 * k, -30), fov: 42, shadow: 16 };
}
