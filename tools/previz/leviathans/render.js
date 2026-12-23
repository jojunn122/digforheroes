// Рисует кадры в браузере без окна и собирает видео.
// node render.js папка_данных выход.mp4 [--w 1920 --h 804 --sub 4 --fps 30 --from 0 --to 13]   или --times 0.5,1.2 --sheet кадры.png
const http = require('http'), fs = require('fs'), path = require('path'), { spawn, execSync } = require('child_process');
const { chromium } = require('playwright');
const args = process.argv.slice(2), opt = (n, d) => { const i = args.indexOf('--' + n); return i < 0 ? d : args[i + 1]; };
const [DATA, OUT] = args, W = +opt('w', 960), H = +opt('h', 402), SUB = +opt('sub', 1), FPS = +opt('fps', 30), FX = +opt('fx', 0.5), PAD = +opt('pad', 0), A = +opt('from', 0), B = +opt('to', 13);
const THREE_JS = process.env.THREE_JS || path.join(process.cwd(), 'node_modules/three/build/three.module.js');
const TYPES = { '.js': 'text/javascript', '.html': 'text/html', '.json': 'application/json' };
let sink = () => {};
const srv = http.createServer((q, r) => {
	const u = new URL(q.url, 'http://x');
	if (u.pathname === '/frame') { const b = []; q.on('data', (d) => b.push(d)); q.on('end', async () => { await sink(Buffer.concat(b), u.search.slice(1)); r.end('ok'); }); return; }
	const f = u.pathname === '/three.module.js' ? THREE_JS : u.pathname.startsWith('/data/') ? path.join(DATA, path.basename(u.pathname)) : u.pathname === '/three.core.js' ? path.join(path.dirname(THREE_JS), 'three.core.js') : path.join(__dirname, u.pathname === '/' ? 'index.html' : path.basename(u.pathname));
	fs.readFile(f, (e, d) => { if (e) { r.statusCode = 404; return r.end(); } r.setHeader('content-type', TYPES[path.extname(f)] || 'application/octet-stream'); r.end(d); });
});
(async () => {
	await new Promise((k) => srv.listen(0, '127.0.0.1', k)); const port = srv.address().port;
	const br = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--no-sandbox'] }), pg = await br.newPage({ viewport: { width: 400, height: 300 } });
	const seen = new Set(); pg.on('console', (m) => { const s = m.text().slice(0, 1800); if (!seen.has(s)) { seen.add(s); console.log('[page]', s); } }); pg.on('pageerror', (e) => console.log('[error]', e.stack)); pg.setDefaultTimeout(0);
	await pg.goto(`http://127.0.0.1:${port}/?w=${W}&h=${H}&sub=${SUB}&fps=${FPS}&fx=${FX}`); await pg.waitForFunction(() => window.ready, null, { timeout: 180000 });
	const times = opt('times') ? opt('times').split(',').map(Number) : Array.from({ length: Math.round((B - A) * FPS) }, (_, i) => A + i / FPS);
	const t0 = Date.now(); let ff, raw = [];
	if (opt('times')) sink = async (b) => { raw.push(b); };
	else { const vf = 'vflip' + (PAD ? `,pad=${W}:${PAD}:0:(oh-ih)/2:black` : ''); ff = spawn('ffmpeg', ['-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', `${W}x${H}`, '-r', String(FPS), '-i', '-', '-vf', vf, '-c:v', 'libx264', '-preset', 'slow', '-crf', opt('crf', '15'), '-pix_fmt', 'yuv420p', '-movflags', '+faststart', OUT], { stdio: ['pipe', 'inherit', 'inherit'] }); sink = (b) => new Promise((k) => ff.stdin.write(b, k)); }
	for (let i = 0; i < times.length; i++) { await pg.evaluate(([t, i]) => window.renderFrame(t, 'i=' + i), [times[i], i]); if (i % 15 === 0) console.log(i, times[i].toFixed(2), ((Date.now() - t0) / 1000 / (i + 1)).toFixed(2) + ' s/frame'); }
	await br.close(); srv.close();
	if (ff) { ff.stdin.end(); await new Promise((k) => ff.on('close', k)); }
	else { fs.writeFileSync(OUT + '.raw', Buffer.concat(raw)); const cols = +opt('cols', 3), tw = +opt('tw', W); execSync(`ffmpeg -v error -y -f rawvideo -pix_fmt rgba -s ${W}x${H} -r 1 -i "${OUT}.raw" -vf "vflip,scale=${tw}:-2,tile=${cols}x${Math.ceil(times.length / cols)}:padding=4" -frames:v 1 "${OUT}"`); fs.unlinkSync(OUT + '.raw'); }
	console.log('done', ((Date.now() - t0) / 1000).toFixed(1) + ' s');
})();
