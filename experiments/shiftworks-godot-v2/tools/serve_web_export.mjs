import { createServer } from 'node:http';
import { createReadStream, existsSync, statSync } from 'node:fs';
import { extname, resolve, sep } from 'node:path';
import { createGzip } from 'node:zlib';
import { fileURLToPath, URL } from 'node:url';

const root = resolve(fileURLToPath(new URL('../exports/web/', import.meta.url)));
const mimeTypes = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.wasm': 'application/wasm',
  '.pck': 'application/octet-stream',
  '.png': 'image/png',
};

createServer((request, response) => {
  const pathname = new URL(request.url ?? '/', 'http://localhost').pathname;
  const requested = resolve(root, `.${decodeURIComponent(pathname)}`);
  if (requested !== root && !requested.startsWith(root + sep)) {
    response.writeHead(403).end('Forbidden');
    return;
  }
  const path =
    pathname === '/favicon.ico'
      ? resolve(root, 'index.png')
      : pathname.endsWith('/')
        ? resolve(root, 'index.html')
        : requested;
  if (!existsSync(path) || !statSync(path).isFile()) {
    response.writeHead(404).end('Not found');
    return;
  }
  const compressible = ['.html', '.js', '.wasm', '.pck'].includes(extname(path));
  const acceptsGzip = request.headers['accept-encoding']?.includes('gzip') ?? false;
  const headers = {
    'Content-Type': mimeTypes[extname(path)] ?? 'application/octet-stream',
    Vary: 'Accept-Encoding',
  };
  if (compressible && acceptsGzip) {
    response.writeHead(200, { ...headers, 'Content-Encoding': 'gzip' });
    createReadStream(path).pipe(createGzip()).pipe(response);
  } else {
    response.writeHead(200, headers);
    createReadStream(path).pipe(response);
  }
}).listen(3001, '127.0.0.1');
