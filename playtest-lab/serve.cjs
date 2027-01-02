'use strict'
// The playtest dashboard, for admins, on this computer only:  node playtest-lab/serve.cjs [port]
// It listens on 127.0.0.1 and nowhere else. Records come from the room server over SSH, see pull.cjs, and everything is kept in tools-local/lab.
// With PAWA_LAB_DIR it shows that folder instead and fetches nothing, for records of a room server on this computer.
const http=require('node:http'),fs=require('node:fs'),path=require('node:path'),zlib=require('node:zlib')
const {createNotes}=require('./notes.cjs'),{createAnalytics}=require('./analytics.cjs'),{createPull,settings}=require('./pull.cjs')
const types={html:'text/html',css:'text/css',js:'text/javascript',svg:'image/svg+xml'}
const files=new Set(['index.html','mark.svg','lab.css','review.css','app.js','workspace.js','data.js','glyphs.js','ui.js','review.js','build.js','observe.js','insight.js','catalog.js'])
const root='/labs/',EVERY=60000
function createLab({home,folder,login}){
 const notes=createNotes(home),puller=createPull({folder,login})
 const analytics=createAnalytics({home,folder,readTeam:notes.read})
 const server=http.createServer(async(req,res)=>{
  const send=(code,data,type='application/json')=>{
   const raw=Buffer.isBuffer(data)?data:Buffer.from(JSON.stringify(data)),zip=raw.length>8192&&/\bgzip\b/.test(req.headers['accept-encoding']||'')
   res.writeHead(code,{'Content-Type':type+'; charset=utf-8','Cache-Control':'no-store','X-Content-Type-Options':'nosniff','Referrer-Policy':'no-referrer','Cross-Origin-Resource-Policy':'same-origin',
    'Content-Security-Policy':"default-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; frame-ancestors 'none'; object-src 'none'; base-uri 'none'; form-action 'self'",...(zip?{'Content-Encoding':'gzip'}:{})})
   if(req.method==='HEAD')return res.end()
   res.end(zip?zlib.gzipSync(raw,{level:2}):raw)
  }
  try{
   // Any page in this browser can send requests here. The name keeps out a foreign address that points to 127.0.0.1, the rest keeps out foreign pages.
   const port=server.address().port,host=req.headers.host
   if(!['127.0.0.1:'+port,'localhost:'+port].includes(host))return send(403,{error:'无效的访问地址'})
   const url=new URL(req.url,'http://'+host),site=req.headers['sec-fetch-site']
   if(['/','/lab','/lab/','/labs'].includes(url.pathname)&&req.method==='GET')return res.writeHead(302,{Location:root}).end()
   if(!url.pathname.startsWith(root))return send(404,{error:'路径不存在'})
   const file=url.pathname.slice(root.length)||'index.html'
   if(!file.startsWith('api/')){
    if(!['GET','HEAD'].includes(req.method)||!files.has(file))return send(404,{error:'资源不存在'})
    return send(200,await fs.promises.readFile(path.join(__dirname,file)),types[file.split('.').pop()])
   }
   if(req.headers.origin&&req.headers.origin!==url.origin||site&&!['same-origin','none'].includes(site))return send(403,{error:'请在后台页面内访问'})
   const query=Object.fromEntries(url.searchParams),call=req.method+' '+file.slice(4)
   switch(call){
    case 'GET runs':return send(200,await analytics.runs(query))
    case 'GET summary':return send(200,await analytics.summary(query))
    case 'GET daily':return send(200,await analytics.daily(query))
    case 'GET reports':return send(200,await analytics.listReports())
    case 'GET team':return send(200,notes.read(query.source||''))
    case 'GET history':return send(200,{history:notes.history(query.source)})
    case 'PUT team':return send(200,notes.write(await notes.body(req)))
    case 'POST pull':await puller.pull()      // falls through to the status
    case 'GET status':{
     const info=await fs.promises.readFile(path.join(home,'scheduled.json'),'utf8').then(JSON.parse).catch(()=>null)
     return send(200,{pull:{...puller.state,every:EVERY/1000,from:login?'ssh':'folder'},schedule:'00:10 Asia/Shanghai',lastBackup:info?.snapshot||null})
    }
    default:return send(404,{error:'接口不存在'})
   }
  }catch(e){
   if(res.headersSent)return res.destroy()
   if(e.statusCode)return send(e.statusCode,{error:e.message,...e.extra})
   console.warn('Request failed:',e.message)
   send(500,{error:'读取失败，请重试或查看运行后台的终端'})
  }
 })
 server.on('clientError',(_,s)=>s.destroy())
 server.on('listening',()=>{
  const timer=setInterval(puller.pull,EVERY)
  let stop=()=>{}
  // The daily report wants yesterday's records, so the first copy comes first.
  puller.pull().then(()=>{if(server.listening)stop=analytics.schedule()})
  server.on('close',()=>{clearInterval(timer);stop()})
 })
 return server
}
module.exports={createLab}
if(require.main===module){
 const port=Number(process.argv[2]||18688),home=path.join(__dirname,'..','tools-local','lab'),own=process.env.PAWA_LAB_DIR
 const file=path.join(home,'ssh.json'),login=own?null:settings(file)
 fs.mkdirSync(home,{recursive:true})
 if(!own&&!login)console.log('没有 '+file+'，只显示本机已有的记录。写法见 playtest-lab/TEAM.md')
 const server=createLab({home,folder:own?path.resolve(own):path.join(home,'records'),login})
 server.on('error',e=>{console.error(e.code==='EADDRINUSE'?'端口 '+port+' 已被占用，后台可能已经在运行：http://localhost:'+port+root:e.message);process.exit(1)})
 server.listen(port,'127.0.0.1',()=>console.log('http://localhost:'+port+root))
}
