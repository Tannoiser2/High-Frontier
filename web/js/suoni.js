// Suoni sintetici di High Frontier (niente file audio): accensioni, aste, claim, disastri.
let ctx = null;
export function sbloccaAudio() {
  try {
    if (!ctx) ctx = new (window.AudioContext || window.webkitAudioContext)();
    if (ctx.state === 'suspended') ctx.resume();
  } catch (e) { /* ok */ }
}
function nota(freq, da, durata, tipo = 'sine', vol = 0.1, fine = 0) {
  if (!ctx) return;
  const o = ctx.createOscillator();
  const g = ctx.createGain();
  o.type = tipo;
  const t = ctx.currentTime + da;
  o.frequency.setValueAtTime(freq, t);
  if (fine) o.frequency.exponentialRampToValueAtTime(fine, t + durata);
  g.gain.setValueAtTime(0, t);
  g.gain.linearRampToValueAtTime(vol, t + 0.02);
  g.gain.exponentialRampToValueAtTime(0.001, t + durata);
  o.connect(g); g.connect(ctx.destination);
  o.start(t); o.stop(t + durata + 0.05);
}
function rumore(da, durata, vol = 0.15, freq = 900) {
  if (!ctx) return;
  const n = Math.floor(ctx.sampleRate * durata);
  const buf = ctx.createBuffer(1, n, ctx.sampleRate);
  const d = buf.getChannelData(0);
  for (let i = 0; i < n; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / n, 3);
  const src = ctx.createBufferSource();
  src.buffer = buf;
  const f = ctx.createBiquadFilter();
  f.type = 'bandpass'; f.frequency.value = freq;
  const g = ctx.createGain(); g.gain.value = vol;
  src.connect(f); f.connect(g); g.connect(ctx.destination);
  src.start(ctx.currentTime + da);
}
export function suona(n) {
  sbloccaAudio();
  switch (n) {
    case 'viaggio': nota(180, 0, 0.7, 'sawtooth', 0.05, 1400); nota(360, 0.05, 0.6, 'sine', 0.06, 2200); break;
    case 'muovi': nota(520, 0, 0.18, 'triangle', 0.07, 780); break;
    case 'gira': nota(880, 0, 0.12, 'square', 0.04); nota(1320, 0.08, 0.16, 'sine', 0.06); break;
    case 'dado': for (let i = 0; i < 4; i++) rumore(i * 0.06, 0.05, 0.12, 1800); break;
    case 'colpo': rumore(0, 0.35, 0.25, 400); nota(90, 0, 0.4, 'sine', 0.12, 40); break;
    case 'trovato': nota(660, 0, 0.12, 'sine', 0.07); nota(990, 0.1, 0.18, 'sine', 0.07); break;
    case 'altera': nota(392, 0, 0.9, 'sine', 0.05); nota(494, 0.05, 0.9, 'sine', 0.05); nota(587, 0.1, 0.9, 'sine', 0.05); nota(1175, 0.15, 0.6, 'triangle', 0.03); break;
    case 'ruota': nota(300, 0, 0.35, 'triangle', 0.06, 600); break;
    case 'fine': nota(262, 0, 1.4, 'sine', 0.06); nota(330, 0.2, 1.2, 'sine', 0.06); nota(392, 0.4, 1.2, 'sine', 0.06); nota(523, 0.6, 1.4, 'sine', 0.06); break;
    case 'punto': nota(523, 0, 0.18, 'sine', 0.07); nota(784, 0.12, 0.3, 'sine', 0.07); break;
    case 'errore': nota(160, 0, 0.3, 'square', 0.05, 90); break;
    case 'tocca': nota(740, 0, 0.1, 'sine', 0.05); break;
    default: nota(600, 0, 0.08, 'sine', 0.04);
  }
}
