// Read-only loopback viewer. Raw samples never live in a web root.
const http=require('node:http'),fs=require('node:fs'),path=require('node:path')
const type={html:'text/html',css:'text/css',js:'text/javascript',svg:'image/svg+xml'}
const files=new Set(['index.html','lab.css','review.css','app.js','catalog.js','data.js','glyphs.js','mark.svg','ui.js','observe.js','build.js','insight.js','review.js'])
const folder=path.resolve(process.env.PAWA_LAB_DIR||path.join(__dirname,'../tools-local/lab-v3/records'))
// Tabs requesting the same source can share one consistent snapshot.
// Limit parallel scans by serializing the two data sources.
const pending=new Map()
let queue=Promise.resolve()
function snapshot(source){
 if(!pending.has(source)){
  const load=queue.then(()=>require('./live.cjs').loadRuns(folder,source))
    .then(data=>JSON.stringify(data)).finally(()=>pending.delete(source))
  pending.set(source,load)
  queue=load.then(()=>{},()=>{})
 }
 return pending.get(source)
}
const port=Number(process.argv[2]||18688)
http.createServer(async (req,res)=>{
 if(!['127.0.0.1:'+port,'localhost:'+port].includes(req.headers.host)){res.writeHead(403);return res.end()}
 const url=req.url.split('?')[0]
 if(url==='/api/runs'&&req.method==='GET'){
   const source=new URL(req.url,'http://localhost').searchParams.get('source')
   res.setHeader('Cache-Control','no-store')
   res.setHeader('Content-Type','application/json;charset=utf-8')
   res.setHeader('X-Content-Type-Options','nosniff')
   res.setHeader('Cross-Origin-Resource-Policy','same-origin')
   if(!['test','live'].includes(source)||req.headers['sec-fetch-site']&&req.headers['sec-fetch-site']!=='same-origin'){res.writeHead(403);return res.end('{}')}
   try{res.end(await snapshot(source))}
   catch(e){console.warn(e.message);res.writeHead(503);res.end('{}')}
   return
 }
 const file=url==='/'?'index.html':url.slice(1)
 if(!['HEAD','GET'].includes(req.method)||!files.has(file)){res.writeHead(404);res.end();return}
 fs.readFile(path.join(__dirname,file),(e,b)=>{
 if(e){res.writeHead(404);return res.end()}
 res.writeHead(200,{'Content-Type':type[file.split('.').pop()]+'; charset=utf-8','X-Content-Type-Options':'nosniff','Cache-Control':'no-store','Content-Security-Policy':"default-src 'self'; img-src 'self' data:; style-src 'self' 'unsafe-inline'; object-src 'none'; frame-ancestors 'self'; connect-src 'self'; base-uri 'none'"})
 res.end(b)
 })
}).listen(port,'127.0.0.1',()=>console.log('http://127.0.0.1:'+port+'/'))
