import * as THREE from 'three';

const TARGETS = [
  { display: 'بَ', hint: 'Be + Üstün', steps: ['ب', 'َ'] },
  { display: 'بِ', hint: 'Be + Esre', steps: ['ب', 'ِ'] },
  { display: 'بُ', hint: 'Be + Ötre', steps: ['ب', 'ُ'] },
  { display: 'با', hint: 'Be + Elif', steps: ['ب', 'ا'] },
  { display: 'تَ', hint: 'Te + Üstün', steps: ['ت', 'َ'] },
  { display: 'تِ', hint: 'Te + Esre', steps: ['ت', 'ِ'] },
  { display: 'مَ', hint: 'Mim + Üstün', steps: ['م', 'َ'] },
  { display: 'نُ', hint: 'Nun + Ötre', steps: ['ن', 'ُ'] },
  { display: 'لِ', hint: 'Lam + Esre', steps: ['ل', 'ِ'] },
  { display: 'سَ', hint: 'Sin + Üstün', steps: ['س', 'َ'] },
  { display: 'قُ', hint: 'Kaf + Ötre', steps: ['ق', 'ُ'] },
  { display: 'دا', hint: 'Dal + Elif', steps: ['د', 'ا'] },
  { display: 'كَ', hint: 'Kef + Üstün', steps: ['ك', 'َ'] },
  { display: 'رِ', hint: 'Ra + Esre', steps: ['ر', 'ِ'] },
  { display: 'هُ', hint: 'He + Ötre', steps: ['ه', 'ُ'] },
  { display: 'يا', hint: 'Ye + Elif', steps: ['ي', 'ا'] },
];

const DECOYS = ['ا', 'ب', 'ت', 'ث', 'ج', 'ح', 'د', 'ر', 'س', 'ش', 'ص', 'ع', 'ف', 'ق', 'ك', 'ل', 'م', 'ن', 'ه', 'و', 'ي', 'َ', 'ِ', 'ُ'];
const LANE_X = [-2.4, 0, 2.4];

const canvas = document.getElementById('c');
const flashEl = document.getElementById('flash');
const comboFlashEl = document.getElementById('comboFlash');

const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: false });
renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
renderer.setClearColor(0x7ec8e3, 1);
renderer.shadowMap.enabled = true;

const scene = new THREE.Scene();
scene.fog = new THREE.Fog(0x9fd4e8, 18, 55);

const camera = new THREE.PerspectiveCamera(58, 1, 0.1, 80);
camera.position.set(0, 4.2, 7.5);
camera.lookAt(0, 1.2, -6);

const hemi = new THREE.HemisphereLight(0xfff2d6, 0x3a7a4a, 1.05);
scene.add(hemi);
const sun = new THREE.DirectionalLight(0xfff5e0, 1.15);
sun.position.set(6, 14, 4);
sun.castShadow = true;
scene.add(sun);

const ambientFill = new THREE.AmbientLight(0x88bbff, 0.25);
scene.add(ambientFill);

// Ground + road
const ground = new THREE.Mesh(
  new THREE.PlaneGeometry(40, 120),
  new THREE.MeshLambertMaterial({ color: 0x6db86d }),
);
ground.rotation.x = -Math.PI / 2;
ground.position.z = -40;
ground.receiveShadow = true;
scene.add(ground);

const road = new THREE.Mesh(
  new THREE.PlaneGeometry(8.2, 120),
  new THREE.MeshLambertMaterial({ color: 0x8d6e63 }),
);
road.rotation.x = -Math.PI / 2;
road.position.y = 0.02;
road.position.z = -40;
road.receiveShadow = true;
scene.add(road);

// Lane lines
for (const x of [-1.2, 1.2]) {
  const line = new THREE.Mesh(
    new THREE.PlaneGeometry(0.12, 120),
    new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.45 }),
  );
  line.rotation.x = -Math.PI / 2;
  line.position.set(x, 0.04, -40);
  scene.add(line);
}

// Side hills (parallax depth)
for (let i = 0; i < 8; i++) {
  const hill = new THREE.Mesh(
    new THREE.SphereGeometry(3 + (i % 3), 10, 8),
    new THREE.MeshLambertMaterial({ color: i % 2 ? 0x5aaa5a : 0x4a9a4a }),
  );
  hill.position.set(i % 2 ? 10 : -10, 0.5, -8 - i * 10);
  hill.scale.y = 0.45;
  scene.add(hill);
}

// Sky clouds
for (let i = 0; i < 6; i++) {
  const cloud = new THREE.Mesh(
    new THREE.SphereGeometry(1.4, 8, 6),
    new THREE.MeshLambertMaterial({ color: 0xffffff, transparent: true, opacity: 0.85 }),
  );
  cloud.position.set((i - 2.5) * 4.5, 7 + (i % 2), -20 - i * 5);
  cloud.scale.set(1.8, 0.7, 1);
  scene.add(cloud);
}

// Player
const playerGroup = new THREE.Group();
const body = new THREE.Mesh(
  new THREE.CapsuleGeometry(0.45, 0.7, 6, 10),
  new THREE.MeshStandardMaterial({ color: 0x26c6da, metalness: 0.1, roughness: 0.4 }),
);
body.castShadow = true;
body.position.y = 1.05;
playerGroup.add(body);
const head = new THREE.Mesh(
  new THREE.SphereGeometry(0.38, 12, 10),
  new THREE.MeshStandardMaterial({ color: 0xffe0b2 }),
);
head.position.y = 1.95;
head.castShadow = true;
playerGroup.add(head);
const star = new THREE.Mesh(
  new THREE.OctahedronGeometry(0.22),
  new THREE.MeshStandardMaterial({ color: 0xffd54f, emissive: 0xffa000, emissiveIntensity: 0.4 }),
);
star.position.y = 2.45;
playerGroup.add(star);
playerGroup.position.set(0, 0, 0);
scene.add(playerGroup);

// State
let lane = 1;
let targetLane = 1;
let score = 0;
let combo = 0;
let lives = 3;
let wave = 1;
let stepIndex = 0;
let target = TARGETS[0];
let speed = 12;
let running = true;
let gameOverSent = false;
let spawnTimer = 0;
let distance = 0;
let bounceT = 0;
let popScale = 1;
let items = [];
let particles = [];
let clock = new THREE.Clock();
let touchStartX = null;

function post(msg) {
  try {
    parent.postMessage({ source: 'hece3d', ...msg }, '*');
  } catch (_) {}
}

function pickTarget() {
  const poolSize = Math.min(TARGETS.length, 6 + Math.floor(wave / 2));
  target = TARGETS[Math.floor(Math.random() * poolSize)];
  stepIndex = 0;
}

function needed() {
  return target.steps[stepIndex];
}

function hud() {
  post({
    type: 'hud',
    score,
    combo,
    lives,
    wave,
    target: target.display,
    hint: target.hint,
    step: stepIndex,
    steps: target.steps,
  });
}

function sfx(name) {
  post({ type: 'sfx', name });
}

function flash(kind) {
  flashEl.className = kind;
  setTimeout(() => { flashEl.className = ''; }, 180);
}

function comboFlash(on) {
  comboFlashEl.classList.toggle('on', on);
  if (on) setTimeout(() => comboFlashEl.classList.remove('on'), 280);
}

function makeLetterTexture(ch, good) {
  const c = document.createElement('canvas');
  c.width = 256;
  c.height = 256;
  const ctx = c.getContext('2d');
  const grd = ctx.createRadialGradient(128, 128, 20, 128, 128, 120);
  if (good) {
    grd.addColorStop(0, '#FFE082');
    grd.addColorStop(1, '#FFB300');
  } else {
    grd.addColorStop(0, '#FFCC80');
    grd.addColorStop(1, '#FF8A65');
  }
  ctx.fillStyle = grd;
  ctx.beginPath();
  ctx.roundRect(16, 16, 224, 224, 40);
  ctx.fill();
  ctx.strokeStyle = '#fff';
  ctx.lineWidth = 10;
  ctx.stroke();
  ctx.fillStyle = '#1a1a1a';
  ctx.font = 'bold 130px "Segoe UI", "Noto Naskh Arabic", "Arial", sans-serif';
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.direction = 'rtl';
  ctx.fillText(ch, 128, 140);
  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}

function spawnItem() {
  const lanePick = Math.floor(Math.random() * 3);
  const roll = Math.random();
  const z = -48;

  if (roll < 0.26) {
    // Soft bush obstacle (no violence)
    const group = new THREE.Group();
    const base = new THREE.Mesh(
      new THREE.SphereGeometry(0.55, 10, 8),
      new THREE.MeshLambertMaterial({ color: 0x558b2f }),
    );
    base.position.y = 0.45;
    base.castShadow = true;
    group.add(base);
    const top = new THREE.Mesh(
      new THREE.SphereGeometry(0.4, 8, 6),
      new THREE.MeshLambertMaterial({ color: 0x7cb342 }),
    );
    top.position.y = 0.95;
    group.add(top);
    group.position.set(LANE_X[lanePick], 0, z);
    scene.add(group);
    items.push({ mesh: group, lane: lanePick, kind: 'obstacle', label: null, consumed: false });
    return;
  }

  const need = needed();
  const isGood = Math.random() < 0.58;
  const label = isGood ? need : DECOYS[Math.floor(Math.random() * DECOYS.length)];
  const tex = makeLetterTexture(label, isGood && label === need);
  const mat = new THREE.MeshStandardMaterial({
    map: tex,
    transparent: true,
    metalness: 0.05,
    roughness: 0.55,
  });
  const mesh = new THREE.Mesh(new THREE.BoxGeometry(1.15, 1.15, 0.35), mat);
  mesh.position.set(LANE_X[lanePick], 1.0, z);
  mesh.castShadow = true;
  scene.add(mesh);
  items.push({ mesh, lane: lanePick, kind: 'letter', label, consumed: false });
}

function spawnBurst(pos, color) {
  for (let i = 0; i < 14; i++) {
    const p = new THREE.Mesh(
      new THREE.SphereGeometry(0.08, 6, 6),
      new THREE.MeshBasicMaterial({ color }),
    );
    p.position.copy(pos);
    scene.add(p);
    particles.push({
      mesh: p,
      vel: new THREE.Vector3(
        (Math.random() - 0.5) * 4,
        2 + Math.random() * 3,
        (Math.random() - 0.5) * 2,
      ),
      life: 0.55 + Math.random() * 0.25,
    });
  }
}

function hitMiss() {
  lives -= 1;
  combo = 0;
  flash('bad');
  sfx('miss');
  hud();
  if (lives <= 0) {
    running = false;
    if (!gameOverSent) {
      gameOverSent = true;
      post({ type: 'gameOver', score });
    }
  }
}

function collect(label) {
  if (label === needed()) {
    combo += 1;
    score += 20 + combo * 5;
    stepIndex += 1;
    popScale = 1.35;
    flash('good');
    if (combo >= 3) comboFlash(true);
    sfx(combo >= 2 ? 'success' : 'collect');
    spawnBurst(playerGroup.position.clone().add(new THREE.Vector3(0, 1.5, 0)), 0xffd54f);
    if (stepIndex >= target.steps.length) {
      score += 90 + wave * 10;
      wave += 1;
      speed = Math.min(22, 12 + wave * 0.55);
      sfx('success');
      spawnBurst(playerGroup.position.clone().add(new THREE.Vector3(0, 2, 0)), 0x7cff6b);
      pickTarget();
    }
    hud();
  } else {
    hitMiss();
  }
}

function resetRun() {
  for (const it of items) scene.remove(it.mesh);
  items = [];
  for (const p of particles) scene.remove(p.mesh);
  particles = [];
  lane = 1;
  targetLane = 1;
  score = 0;
  combo = 0;
  lives = 3;
  wave = 1;
  speed = 12;
  running = true;
  gameOverSent = false;
  spawnTimer = 0.15;
  distance = 0;
  pickTarget();
  playerGroup.position.x = LANE_X[lane];
  hud();
  post({ type: 'ready' });
}

function moveLane(dir) {
  if (!running) return;
  targetLane = Math.max(0, Math.min(2, targetLane + dir));
}

function onResize() {
  const w = window.innerWidth;
  const h = window.innerHeight;
  camera.aspect = w / Math.max(h, 1);
  camera.updateProjectionMatrix();
  renderer.setSize(w, h, false);
}

window.addEventListener('resize', onResize);
onResize();

window.addEventListener('message', (ev) => {
  const d = ev.data;
  if (!d || d.source !== 'flutter') return;
  if (d.type === 'reset') resetRun();
  if (d.type === 'lane') moveLane(d.dir);
  if (d.type === 'pause') running = false;
  if (d.type === 'resume' && lives > 0) running = true;
});

canvas.addEventListener('pointerdown', (e) => {
  touchStartX = e.clientX;
  const mid = window.innerWidth / 2;
  if (e.clientX < mid * 0.72) moveLane(-1);
  else if (e.clientX > mid * 1.28) moveLane(1);
});
canvas.addEventListener('pointerup', (e) => {
  if (touchStartX == null) return;
  const dx = e.clientX - touchStartX;
  if (dx < -40) moveLane(-1);
  else if (dx > 40) moveLane(1);
  touchStartX = null;
});
window.addEventListener('keydown', (e) => {
  if (e.key === 'ArrowLeft' || e.key === 'a' || e.key === 'A') moveLane(-1);
  if (e.key === 'ArrowRight' || e.key === 'd' || e.key === 'D') moveLane(1);
});

function tick() {
  requestAnimationFrame(tick);
  const dt = Math.min(clock.getDelta(), 0.05);
  bounceT += dt;

  // Lane lerp
  const wantX = LANE_X[targetLane];
  playerGroup.position.x += (wantX - playerGroup.position.x) * Math.min(1, dt * 14);
  lane = targetLane;
  playerGroup.position.y = Math.sin(bounceT * 10) * 0.06;
  star.rotation.y += dt * 3;
  popScale += (1 - popScale) * Math.min(1, dt * 8);
  playerGroup.scale.setScalar(popScale);

  if (running) {
    distance += speed * dt;
    spawnTimer -= dt;
    if (spawnTimer <= 0) {
      spawnItem();
      // Dense early spawns so first 10s aren't empty
      const base = Math.max(0.28, 0.62 - wave * 0.025);
      spawnTimer = base * (0.75 + Math.random() * 0.4);
    }

    for (const it of items) {
      if (it.consumed) continue;
      it.mesh.position.z += speed * dt;
      if (it.kind === 'letter') {
        it.mesh.rotation.y += dt * 2.2;
        it.mesh.position.y = 1.0 + Math.sin(distance * 0.4 + it.mesh.position.z) * 0.12;
      }
      // Collision near player (z ~ 0)
      if (it.mesh.position.z > -0.8 && it.mesh.position.z < 1.2) {
        if (it.lane === lane) {
          it.consumed = true;
          scene.remove(it.mesh);
          if (it.kind === 'obstacle') hitMiss();
          else collect(it.label);
        }
      }
    }
    items = items.filter((it) => {
      if (it.consumed) return false;
      if (it.mesh.position.z > 6) {
        scene.remove(it.mesh);
        return false;
      }
      return true;
    });
  }

  // Particles
  for (const p of particles) {
    p.life -= dt;
    p.vel.y -= 9 * dt;
    p.mesh.position.addScaledVector(p.vel, dt);
    p.mesh.scale.setScalar(Math.max(0.01, p.life * 1.6));
  }
  particles = particles.filter((p) => {
    if (p.life <= 0) {
      scene.remove(p.mesh);
      return false;
    }
    return true;
  });

  // Camera follow slight
  camera.position.x += (playerGroup.position.x * 0.35 - camera.position.x) * 0.08;
  camera.lookAt(playerGroup.position.x * 0.3, 1.3, -5);

  // Scroll ground illusion via texture offset would need UV; move hills slightly
  renderer.render(scene, camera);
}

pickTarget();
hud();
post({ type: 'ready' });
tick();
// Immediate first cluster so start feels alive
spawnItem();
setTimeout(spawnItem, 220);
setTimeout(spawnItem, 480);
