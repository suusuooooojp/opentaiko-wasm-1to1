import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = path.resolve(__dirname, '..');

const WWWROOT = path.resolve(process.env.WWWROOT || path.join(REPO_ROOT, 'render-dist', 'wwwroot'));
const DATA_ROOT = path.resolve(process.env.DATA_ROOT || path.join(REPO_ROOT, 'OpenTaiko-src', 'OpenTaiko'));
const PORT = Number(process.env.PORT || 10000);
const HOST = process.env.HOST || '0.0.0.0';

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.mjs': 'application/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.wasm': 'application/wasm',
  '.css': 'text/css; charset=utf-8',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.gif': 'image/gif',
  '.webp': 'image/webp',
  '.svg': 'image/svg+xml',
  '.ogg': 'audio/ogg',
  '.wav': 'audio/wav',
  '.mp3': 'audio/mpeg',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.woff2': 'font/woff2',
  '.dll': 'application/octet-stream',
  '.dat': 'application/octet-stream',
  '.db3': 'application/octet-stream',
  '.lua': 'text/plain; charset=utf-8',
  '.ini': 'text/plain; charset=utf-8',
  '.tja': 'text/plain; charset=utf-8',
  '.def': 'text/plain; charset=utf-8',
  '.txt': 'text/plain; charset=utf-8',
};

function safeResolve(base, rel) {
  const full = path.normalize(path.join(base, rel));
  if (!full.startsWith(base + path.sep) && full !== base) return null;
  return full;
}

const server = http.createServer((req, res) => {
  const rawUrl = req.url || '/';
  const pathname = decodeURIComponent(rawUrl.split('?')[0]);

  if (pathname === '/healthz') {
    res.writeHead(200, { 'Content-Type': 'text/plain; charset=utf-8' });
    res.end('ok');
    return;
  }

  let filePath = null;
  if (pathname.startsWith('/data/')) {
    filePath = safeResolve(DATA_ROOT, pathname.slice('/data/'.length).replace(/^\/+/, ''));
  } else {
    const rel = (pathname === '/' || pathname === '') ? 'index.html' : pathname.replace(/^\/+/, '');
    filePath = safeResolve(WWWROOT, rel);
  }

  if (!filePath || !fs.existsSync(filePath) || !fs.statSync(filePath).isFile()) {
    res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
    res.end('Not found');
    return;
  }

  const stat = fs.statSync(filePath);
  const ext = path.extname(filePath).toLowerCase();
  const ctype = MIME[ext] || 'application/octet-stream';

  const headers = {
    'Content-Type': ctype,
    'Accept-Ranges': 'bytes',
    'Cross-Origin-Opener-Policy': 'same-origin',
    'Cross-Origin-Embedder-Policy': 'require-corp',
    'Cross-Origin-Resource-Policy': 'same-origin',
  };

  if (pathname.startsWith('/_framework/')) {
    headers['Cache-Control'] = 'public, max-age=31536000, immutable';
  } else if (pathname.startsWith('/data/')) {
    headers['Cache-Control'] = 'public, max-age=86400';
  } else {
    headers['Cache-Control'] = 'no-cache';
  }

  if (stat.size === 0) {
    headers['Content-Length'] = '0';
    res.writeHead(200, headers);
    res.end();
    return;
  }

  const range = req.headers.range;
  let start = 0;
  let end = stat.size - 1;
  let status = 200;

  if (range) {
    const m = /^bytes=(\d*)-(\d*)$/.exec(range);
    if (m) {
      if (m[1]) start = parseInt(m[1], 10);
      if (m[2]) end = parseInt(m[2], 10);
      if (isNaN(start) || isNaN(end) || start > end || start >= stat.size) {
        res.writeHead(416, { 'Content-Range': `bytes */${stat.size}` });
        res.end();
        return;
      }
      end = Math.min(end, stat.size - 1);
      status = 206;
      headers['Content-Range'] = `bytes ${start}-${end}/${stat.size}`;
    }
  }

  headers['Content-Length'] = String(Math.max(0, end - start + 1));
  res.writeHead(status, headers);

  if (req.method === 'HEAD') {
    res.end();
    return;
  }

  const stream = fs.createReadStream(filePath, { start, end });
  stream.on('error', () => {
    if (!res.headersSent) res.writeHead(500);
    res.end();
  });
  stream.pipe(res);
});

server.listen(PORT, HOST, () => {
  console.log(`[render] OpenTaiko WASM listening on http://${HOST}:${PORT}`);
  console.log(`[render] WWWROOT=${WWWROOT}`);
  console.log(`[render] DATA_ROOT=${DATA_ROOT}`);
});
