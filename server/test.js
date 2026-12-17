const { spawn } = require('child_process');
const assert = require('assert');
const port = 8799;
const server = spawn(process.execPath, [__dirname + '/server.js'], { env: { ...process.env, PORT: port, MOD_KEY: 'SECRETKEY123' } });

const client = () => new Promise(ok => {
  const ws = new WebSocket('ws://127.0.0.1:' + port), inbox = [], waiting = [];
  ws.onmessage = e => { const m = JSON.parse(e.data); const w = waiting.findIndex(x => x.t === m.t);
    w < 0 ? inbox.push(m) : waiting.splice(w, 1)[0].ok(m); };
  ws.onopen = () => ok({
    send: m => ws.send(JSON.stringify(m)),
    next: t => new Promise(ok => { const i = inbox.findIndex(m => m.t === t);
      i < 0 ? waiting.push({ t, ok }) : ok(inbox.splice(i, 1)[0]); }),
  });
});

server.stdout.once('data', async () => {
  const a = await client(), b = await client();
  a.send({ t: 'join', room: 'public', code: 'AAAAAA', name: 'A', colour: '111' });
  await a.next('welcome');
  b.send({ t: 'join', room: 'public', code: 'BBBBBB', name: 'B', colour: '222' });
  const welcome = await b.next('welcome');
  assert.equal(welcome.peers[0].name, 'A');
  const joined = await a.next('join');
  a.send({ t: 'state', p: [1, 2, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0] });
  assert.equal((await b.next('state')).p[1], 2);
  a.send({ t: 'score', tags: 7 });
  b.send({ t: 'score', tags: 3 });
  b.send({ t: 'board' });
  const top = (await b.next('board')).top;
  assert.deepEqual(top.map(e => e[1]), [7, 3]);
  a.send({ t: 'voice', d: 'AAAA' });
  const heard = await b.next('voice');
  assert.equal(heard.d, 'AAAA');
  assert.equal(typeof heard.id, 'number');
  a.send({ t: 'modkey', key: 'secretkey123' });
  assert.equal((await a.next('mod')).ok, true);
  b.send({ t: 'report', id: welcome.peers[0].id });
  assert.equal((await a.next('reported')).count, 1);
  b.send({ t: 'kick', id: welcome.peers[0].id });          // not a moderator: ignored
  a.send({ t: 'modkey', key: 'secretkey123' });
  assert.equal((await a.next('mod')).ok, true);
  a.send({ t: 'gift', id: joined.peer.id, n: 100 });
  assert.equal((await b.next('gift')).n, 100);
  a.send({ t: 'ban', id: joined.peer.id });
  assert.equal((await b.next('bye')).reason, 'You were banned.');
  const again = await client();
  again.send({ t: 'join', room: 'public', code: 'BBBBBB' });
  assert.equal((await again.next('bye')).reason, 'You are banned.');
  console.log('server tests passed');
  server.kill();
  process.exit(0);
});
setTimeout(() => { console.error('server test timed out'); server.kill(); process.exit(1); }, 10000);
