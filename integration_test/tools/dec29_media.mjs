// LOCAL ONLY: stands in for file storage on 127.0.0.1:3098 and takes simulator screenshots for dec29_flows_test.
import { createServer } from 'node:http';
import { statSync, createReadStream, mkdirSync, existsSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
const out = process.env.SHOT_DIR ?? 'build/flow_shots';
mkdirSync(out, { recursive: true });
const mp4 = `${out}/lesson.mp4`;
if (!existsSync(mp4)) execFileSync('ffmpeg', ['-loglevel', 'error', '-f', 'lavfi', '-i', 'testsrc=size=640x360:rate=25', '-f', 'lavfi', '-i', 'sine=frequency=330', '-t', '90', '-pix_fmt', 'yuv420p', '-c:v', 'libx264', '-preset', 'veryfast', '-movflags', '+faststart', '-c:a', 'aac', mp4]);
createServer((req, res) => {
  const u = new URL(req.url, 'http://x');
  if (u.pathname === '/__shot') {
    execFileSync('xcrun', ['simctl', 'io', 'booted', 'screenshot', '--type=png', `${out}/${u.searchParams.get('name').replace(/[^\w-]/g, '_')}.png`]);
    return res.end('ok');
  }
  if (!u.pathname.includes('.mp4')) { res.writeHead(404); return res.end(); }
  const size = statSync(mp4).size;
  const m = /bytes=(\d*)-(\d*)/.exec(req.headers.range ?? '');
  const a = m && m[1] ? +m[1] : 0, b = m && m[2] ? +m[2] : size - 1;
  res.writeHead(m ? 206 : 200, { 'content-type': 'video/mp4', 'accept-ranges': 'bytes', 'content-length': b - a + 1, ...(m ? { 'content-range': `bytes ${a}-${b}/${size}` } : {}) });
  createReadStream(mp4, { start: a, end: b }).pipe(res);
}).listen(3098, '127.0.0.1', () => console.log('media on 3098'));
