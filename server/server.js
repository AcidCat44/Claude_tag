// Claude Tag server: groups players into rooms and passes their movements along.
// No packages needed. Set MOD_KEY to a long secret to allow kicking and banning.
const http = require('http');
const crypto = require('crypto');

const PORT = process.env.PORT || 8765;
const MOD_KEY = process.env.MOD_KEY || '';
const MAX_ROOM = 10, MAX_MESSAGE = 4096, MAX_PER_SECOND = 100;
const rooms = new Map();
const banned = new Set((process.env.BANNED || '').split(',').filter(Boolean));
let nextId = 1;

function send(socket, data) {
  if (socket.destroyed || socket.writableLength > 1 << 20) return;
  const body = Buffer.from(JSON.stringify(data));
  const head = body.length < 126 ? Buffer.from([0x81, body.length])
    : Buffer.from([0x81, 126, body.length >> 8, body.length & 255]);
  socket.write(Buffer.concat([head, body]));
}

const text = (v, n) => String(v ?? '').replace(/[^\w ]/g, '').slice(0, n);
const look = c => ({ id: c.id, code: c.code, name: c.name, colour: c.colour, worn: c.worn });
const others = c => c.room ? [...rooms.get(c.room)].filter(o => o !== c) : [];
const hostOf = room => Math.min(...[...rooms.get(room)].map(c => c.id));

function dress(c, m) {
  c.name = text(m.name, 12) || 'PLAYER';
  c.colour = /^\d{3}$/.test(m.colour) ? m.colour : '853';
  c.worn = Array.isArray(m.worn) ? m.worn.slice(0, 6).map(w => text(w, 16)) : [];
}

function leave(c) {
  if (!c.room) return;
  const members = rooms.get(c.room);
  members.delete(c);
  if (!members.size) rooms.delete(c.room);
  else for (const o of members) {
    send(o.socket, { t: 'leave', id: c.id });
    send(o.socket, { t: 'host', id: hostOf(c.room) });
  }
  c.room = null;
}

function drop(c, reason) {
  send(c.socket, { t: 'bye', reason });
  leave(c);
  c.socket.end();
}

const DEVELOPERS = new Set(
  (process.env.DEV_CODES || '').split(',').concat(
    (() => { try { return require('fs').readFileSync(__dirname + '/../developers.txt', 'utf8').split('\n').filter(l => l.trim() && !l.startsWith('#')).map(l => l.trim().split(' ')[0]); } catch { return []; } })()
  ).map(x => x.trim().toUpperCase()).filter(Boolean));
const reports = new Map();  // player code -> codes that reported them
const board = new Map();   // player code -> best tag count; resets when the server restarts

function handle(c, m) {
  if (m.t === 'join') {
    const code = text(m.code, 8);
    if (!code) return drop(c, 'No player code.');
    if (banned.has(code)) return drop(c, 'You are banned.');
    leave(c);
    const room = text(m.room, 8).toUpperCase() || 'PUBLIC';
    // public rooms overflow into PUBLIC2, PUBLIC3 ...
    let name = room;
    for (let i = 2; rooms.get(name)?.size >= MAX_ROOM; i++) {
      if (room !== 'PUBLIC') return drop(c, 'Room is full.');
      name = room + i;
    }
    c.code = code;
    dress(c, m);
    if (!rooms.has(name)) rooms.set(name, new Set());
    rooms.get(name).add(c);
    c.room = name;
    send(c.socket, { t: 'welcome', id: c.id, room: name, host: hostOf(name), peers: others(c).map(look) });
    if (DEVELOPERS.has(code.toUpperCase())) { c.mod = true; send(c.socket, { t: 'mod', ok: true }); }
    for (const o of others(c)) send(o.socket, { t: 'join', peer: look(c) });
  } else if (!c.room) {
    return;
  } else if (m.t === 'state') {
    if (Array.isArray(m.p) && m.p.length === 18 && m.p.every(Number.isFinite))
      for (const o of others(c)) send(o.socket, { t: 'state', id: c.id, p: m.p });
  } else if (m.t === 'look') {
    dress(c, m);
    for (const o of others(c)) send(o.socket, { t: 'join', peer: look(c) });
  } else if (m.t === 'game') {
    if (c.id === hostOf(c.room) && Array.isArray(m.it))
      for (const o of others(c)) send(o.socket, { t: 'game', it: m.it.slice(0, MAX_ROOM).map(Number), on: !!m.on });
  } else if (m.t === 'modkey') {
    const a = Buffer.from(String(m.key).toUpperCase()), b = Buffer.from(MOD_KEY.toUpperCase());
    c.mod = MOD_KEY.length >= 8 && a.length === b.length && crypto.timingSafeEqual(a, b);
    send(c.socket, { t: 'mod', ok: c.mod });
    if (!c.mod && ++c.wrong >= 5) drop(c, 'Too many wrong keys.');
  } else if (m.t === 'voice') {
    if (typeof m.d === 'string' && m.d.length <= 2400)
      for (const o of others(c)) send(o.socket, { t: 'voice', id: c.id, d: m.d });
  } else if (m.t === 'report') {
    const target = others(c).find(o => o.id === m.id);
    if (!target) return;
    if (!reports.has(target.code)) reports.set(target.code, new Set());
    reports.get(target.code).add(c.code);
    const count = reports.get(target.code).size;
    console.log('report: ' + target.name + ' (' + target.code + ') x' + count);
    for (const o of others(c)) if (o.mod) send(o.socket, { t: 'reported', id: target.id, name: target.name, count });
  } else if (m.t === 'score') {
    const tags = Math.floor(Number(m.tags));
    if (tags >= 0 && tags < 1e6) board.set(c.code, { name: c.name, tags: Math.max(tags, board.get(c.code)?.tags || 0) });
  } else if (m.t === 'board') {
    const top = [...board.values()].sort((x, y) => y.tags - x.tags).slice(0, 8).map(e => [e.name, e.tags]);
    send(c.socket, { t: 'board', top });
  } else if (m.t === 'gift' && c.mod) {
    const target = others(c).find(o => o.id === m.id);
    const n = Math.floor(Number(m.n));
    if (!target || !(n > 0) || n > 1000) return;
    send(target.socket, { t: 'gift', n, from: c.name });
  } else if ((m.t === 'kick' || m.t === 'ban') && c.mod) {
    const target = others(c).find(o => o.id === m.id);
    if (!target) return;
    if (m.t === 'ban') banned.add(target.code);
    drop(target, m.t === 'ban' ? 'You were banned.' : 'You were kicked.');
  }
}

const server = http.createServer((req, res) => res.end('Claude Tag server is running.\n'));

server.on('upgrade', (req, socket) => {
  const key = req.headers['sec-websocket-key'];
  if (!key) return socket.destroy();
  const accept = crypto.createHash('sha1').update(key + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest('base64');
  socket.write('HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n' +
    `Sec-WebSocket-Accept: ${accept}\r\n\r\n`);
  const c = { id: nextId++, socket, room: null, mod: false, wrong: 0, count: 0 };
  let buffer = Buffer.alloc(0);
  const timer = setInterval(() => c.count = 0, 1000);
  socket.setTimeout(30000, () => socket.destroy());
  socket.on('error', () => socket.destroy());
  socket.on('close', () => { clearInterval(timer); leave(c); });
  socket.on('data', chunk => {
    buffer = Buffer.concat([buffer, chunk]);
    while (buffer.length >= 2) {
      const op = buffer[0] & 15, masked = buffer[1] & 128;
      let length = buffer[1] & 127, at = 2;
      if (length === 126) { if (buffer.length < 4) return; length = buffer.readUInt16BE(2); at = 4; }
      if (length === 127 || length > MAX_MESSAGE || !masked) return socket.destroy();
      if (buffer.length < at + 4 + length) return;
      const mask = buffer.subarray(at, at + 4);
      const body = Buffer.from(buffer.subarray(at + 4, at + 4 + length));
      for (let i = 0; i < body.length; i++) body[i] ^= mask[i % 4];
      buffer = buffer.subarray(at + 4 + length);
      if (op === 8) return socket.end();
      if (op !== 1 || ++c.count > MAX_PER_SECOND) continue;
      try { handle(c, JSON.parse(body.toString())); } catch { /* ignore bad messages */ }
    }
  });
});

server.listen(PORT, () => console.log('Claude Tag server on ' + PORT));
