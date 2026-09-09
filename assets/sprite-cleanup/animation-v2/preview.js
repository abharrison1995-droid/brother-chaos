'use strict';
const actors = ['butters', 'void'];
const clips = {
  idle: {row: 0, set: 'locomotion', fps: [6, 6], loop: true},
  run: {row: 1, set: 'locomotion', fps: [14, 18], loop: true},
  jump: {row: 0, set: 'traversal', fps: [18, 18], loop: false},
  fall: {row: 1, set: 'traversal', fps: [10, 10], loop: true},
  landing: {row: 2, set: 'traversal', fps: [20, 20], loop: false},
  dash: {row: 3, set: 'traversal', fps: [24, 24], loop: false}
};
const images = {};
let animation = 'jump', playing = true, elapsed = 0, last = 0, startFrame = 0;
const $ = id => document.getElementById(id);
function choose(name) {
  animation = name; elapsed = 0; startFrame = 0; playing = true;
  $('pause').textContent = 'Pause';
  for (const key of Object.keys(clips)) $(key).setAttribute('aria-pressed', String(key === name));
}
for (const key of Object.keys(clips)) $(key).onclick = () => choose(key);
$('pause').onclick = () => { playing = !playing; $('pause').textContent = playing ? 'Pause' : 'Play'; };
$('scrub').oninput = () => { playing = false; elapsed = 0; startFrame = Number($('scrub').value); $('pause').textContent = 'Play'; };
for (const actor of actors) for (const set of ['locomotion', 'traversal']) {
  const image = new Image();
  image.onload = () => { images[actor + set] = image; };
  image.onerror = () => { $('error').textContent = 'Could not load an animation sheet. Keep animation-v1 and animation-v2 as neighbouring folders.'; };
  image.src = (set === 'locomotion' ? '../animation-v1/' : '') + actor + '-' + set + '.png';
}
function frameAt(raw, clip, repeat) {
  if (clip.loop) return Math.floor(raw) % 12;
  return Math.min(11, Math.floor(repeat ? raw % 17 : raw));
}
function paint(actor, frame) {
  const clip = clips[animation], image = images[actor + clip.set];
  if (!image) return;
  const canvas = $(actor), ctx = canvas.getContext('2d'), scale = Number($('zoom').value), ground = 294;
  ctx.imageSmoothingEnabled = false;
  ctx.fillStyle = $('backdrop').value; ctx.fillRect(0, 0, canvas.width, canvas.height);
  ctx.fillStyle = '#77899a'; ctx.fillRect(0, ground + 1, canvas.width, 1);
  ctx.drawImage(image, frame * 128, clip.row * 128, 128, 128, (canvas.width - 128 * scale) / 2, ground - 108 * scale, 128 * scale, 128 * scale);
  const native = $(actor + '-native').getContext('2d');
  native.imageSmoothingEnabled = false; native.fillStyle = $('backdrop').value; native.fillRect(0, 0, 128, 128);
  native.drawImage(image, frame * 128, clip.row * 128, 128, 128, 0, 0, 128, 128);
}
function tick(time) {
  const dt = last ? Math.min((time - last) / 1000, .1) : 0; last = time;
  if (playing) elapsed += dt * Number($('speed').value);
  actors.forEach((actor, index) => {
    const clip = clips[animation], fps = clip.fps[index];
    const frame = frameAt(startFrame + elapsed * fps, clip, $('repeat').checked);
    paint(actor, frame);
    $(actor + '-frame').textContent = `${animation} · ${fps} FPS · ${clip.loop ? 'loop' : 'one-shot'} · frame ${frame + 1}/12`;
    if (index === 0) { $('scrub').value = frame; $('frame-number').value = `${frame + 1} / 12`; }
  });
  requestAnimationFrame(tick);
}
requestAnimationFrame(tick);
