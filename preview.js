const byId = id => document.getElementById(id);
const screenView = byId('screen');
const clock = byId('clock');
const photo = byId('photo');
let localUrl;
let request = 0;
function tick() {
  const now = new Date();
  const hours = now.getHours();
  const pad = n => String(n).padStart(2, '0');
  const mode = byId('hours').checked;
  const text = (mode ? pad(hours) : hours % 12 || 12) + ':' + pad(now.getMinutes())
    + (byId('seconds').checked ? ':' + pad(now.getSeconds()) : '');
  byId('time').textContent = text;
  byId('time').dataset.period = mode ? '' : hours < 12 ? 'AM' : 'PM';
  byId('date').textContent = now.toLocaleDateString('en-AU', {weekday:'long',day:'numeric',month:'long'});
}
function update() {
  const position = byId('position').selectedIndex;
  const align = ['start','center','end'];
  screenView.style.justifyItems = align[position % 3];
  screenView.style.alignItems = align[Math.floor(position / 3)];
  screenView.style.setProperty('--shade', byId('dim').value / 100);
  clock.className = byId('face').value.toLowerCase();
  clock.hidden = !byId('visible').checked;
  byId('date').hidden = !byId('showDate').checked;
  tick();
}
document.querySelector('.controls').addEventListener('input', update);
byId('file').onchange = async event => {
  const file = event.target.files[0];
  if (!file) return;
  const token = ++request;
  const url = URL.createObjectURL(file);
  const test = new Image();
  test.src = url;
  try {
    await test.decode();
    if (request !== token) return URL.revokeObjectURL(url);
    if (localUrl) URL.revokeObjectURL(localUrl);
    localUrl = url;
    photo.src = url;
    photo.alt = 'Your local photo';
    byId('message').textContent = 'Preview only. Your photo stays on this device.';
  } catch {
    URL.revokeObjectURL(url);
    if (request === token) byId('message').textContent = 'Could not display that file. Try a JPEG, PNG or WebP image.';
  }
  event.target.value = '';
};
byId('reset').onclick = () => {
  request++;
  photo.src = 'coast.png';
  photo.alt = 'Pacific coast at dusk';
  if (localUrl) URL.revokeObjectURL(localUrl);
  localUrl = null;
  byId('message').textContent = '';
  byId('face').selectedIndex = 0;
  byId('position').selectedIndex = 4;
  byId('dim').value = 10;
  document.querySelectorAll('input[type=checkbox]').forEach(el => el.checked = el.defaultChecked);
  update();
};
update();
setInterval(tick,1000);
