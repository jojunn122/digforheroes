// КАМЕРА: свой ракурс у каждого куска времени.
import { V3, T, ss, lin, mix, out3, noise1, SUN } from './world.js';
const lerp = (a, b, k) => a.clone().lerp(b, k);
const jit = (t, k, f = 23) => V3(noise1(t * f) * k, noise1(t * f + 40) * k, noise1(t * f + 80) * k);
export function shot(t, hero) {
	const a = t - T.hit, s = t - T.strike;
	if (t < T.cut1) { // длинный объектив: он чёрным силуэтом прямо в огромном солнце, море как зеркало
		const k = ss(-0.3, T.cut1 + 0.2, t); return { eye: V3(0.2, 0.9, mix(50, 44, k)), at: V3(mix(1.5, 0.5, k), mix(3.0, 2.9, k), 0), fov: mix(19, 17.5, k), shadow: 14 };
	}
	if (t < T.cut2) { // скрещённые кулаки и взгляд исподлобья
		const k = lin(T.cut1, T.cut2, t), sh = 0.012 + 0.03 * k; return { eye: lerp(V3(-2.1, 2.5, -6.4), V3(-1.5, 2.5, -5.6), k).add(jit(t, sh, 26)), at: V3(0.05, 3.25, 0).add(jit(t + 5, sh, 26)), fov: 36, roll: 0.05, shadow: 7, near: 0.05, mirror: 0 };
	}
	if (t < T.cut3) { // УДАР: в лоб, снизу. Кулаки в стороны, лучи на весь кадр
		const w = lin(T.cut2, T.strike, t), pull = s > 0 ? out3(s / 0.35) : 0, dr = Math.max(0, s), sh = s > 0 ? 0.30 * Math.exp(-s * 5) + 0.14 * Math.exp(-Math.max(0, s - 0.42) * 8) * (s > 0.42 ? 1 : 0) + 0.12 * Math.exp(-Math.max(0, s - 0.86) * 8) * (s > 0.86 ? 1 : 0) + 0.02 : 0.03 * w;
		return { eye: V3(0.5, 1.5, mix(-9.6 + 0.8 * w, -12.6, pull) - 0.9 * dr).add(jit(t, sh, 28)), at: V3(0, mix(2.7, 3.0, pull), 0).add(jit(t + 9, sh * 0.8, 28)), fov: mix(40, 46, pull), roll: noise1(t * 22) * sh * 0.08, shadow: 9 };
	}
	if (t < T.cut4) { // сверху: крошечная фигура, вода расходится к двум горизонтам
		const k = ss(T.cut3 - 0.2, T.cut4 + 0.2, t); return { eye: V3(0, mix(30, 46, k), mix(56, 74, k)).add(jit(t, 0.35 * (1 - k), 20)), at: V3(0, mix(-2, 2, k), -46), fov: 62, shadow: 14, near: 0.5 };
	}
	if (t < T.cut5) { // стена воды вблизи: в толще проплывает тень, открывается глаз
		const k = lin(T.cut4, T.cut5, t); return { eye: V3(mix(14, 22, k), 3.4, mix(-16, -26, k)).add(jit(t, 0.12 + 0.25 * k, 14)), at: V3(110, mix(34, 56, ss(0, 1, k)), mix(-40, -52, k)), fov: 70, roll: mix(0.02, 0.07, k), shadow: 0, near: 0.5 };
	}
	if (t < T.cut6) { // за спиной: стены выше неба сходятся, щель света гаснет. Удар в том же кадре
		const k = ss(T.cut5, T.hit, t), pull = a > 0 ? out3(a / 0.9) : 0, sh = a > 0 ? 0.85 * Math.exp(-a * 4) : 0.02 + 0.10 * k * k; return { eye: V3(0.5 - 0.4 * k, 7.6, 25.5 - 3.5 * k + 3 * pull).add(jit(t, sh * 0.5, 27)), at: V3(0, mix(24, 27, k) + 6 * pull, -90).add(jit(t + 9, sh * 6, 27)), fov: 64 - 5 * k + 7 * pull, roll: noise1(t * 25 + 7) * sh * 0.05, shadow: 14 };
	}
	if (t < T.cut7) { // лицо против взрыва: он не моргнул
		const k = lin(T.cut6, T.cut7, t), sh = 0.05 * (1 - 0.6 * k); return { eye: V3(-2.5 + 0.3 * k, 2.5, -6.6 + 0.7 * k).add(jit(t, sh, 24)), at: V3(0.25, 3.3, 0).add(jit(t + 5, sh, 24)), fov: 40, roll: -0.05, shadow: 8, near: 0.05, mirror: 0 };
	}
	if (t < T.cut8) { // издали: столб воды пробил облака
		const k = lin(T.cut7, T.cut8, t); return { eye: V3(-44 - 5 * k, 5.5 + 2 * k, 88 + 9 * k).add(jit(t, 0.10 * (1 - k), 18)), at: V3(16, 104 + 6 * k, -150), fov: 64, shadow: 0, near: 0.5 };
	}
	const k = ss(T.cut8 - 0.5, T.end + 0.3, t); return { eye: V3(3.6 - 0.9 * k, 6.2 + 2.2 * k, 17.5 + 2.6 * k), at: V3(-1.6 + 0.6 * k, 1.2 + 0.2 * k, -24), fov: 46, shadow: 14 }; // тишина: он стоит, солнце вернулось
}
