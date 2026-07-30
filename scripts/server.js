const http = require('http');
const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..');
const port = Number(process.env.PORT || 3000);
const types = {
  '.html':'text/html; charset=utf-8','.js':'text/javascript; charset=utf-8','.json':'application/json; charset=utf-8',
  '.css':'text/css; charset=utf-8','.jpg':'image/jpeg','.jpeg':'image/jpeg','.png':'image/png','.svg':'image/svg+xml',
  '.woff2':'font/woff2','.mp4':'video/mp4'
};

http.createServer((req,res)=>{
  const pathname = decodeURIComponent(new URL(req.url,'http://localhost').pathname);
  const relative = pathname === '/' ? 'index.html' : pathname.replace(/^\/+/, '');
  const target = path.resolve(root, relative);
  if(!target.startsWith(root + path.sep)){
    res.writeHead(403).end('Forbidden');return;
  }
  fs.stat(target,(error,stat)=>{
    if(error || !stat.isFile()){res.writeHead(404).end('Not found');return;}
    res.writeHead(200,{
      'Content-Type':types[path.extname(target).toLowerCase()]||'application/octet-stream',
      'Cache-Control':pathname.includes('/frames/')?'public, max-age=31536000, immutable':'no-cache'
    });
    fs.createReadStream(target).pipe(res);
  });
}).listen(port,'127.0.0.1',()=>console.log(`CareWell preview: http://127.0.0.1:${port}`));
