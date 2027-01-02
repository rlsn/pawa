'use strict'
// Runs inside the analysis worker only. The relay owns the only external port.
const http=require('node:http'), zlib=require('node:zlib'),fs=require('node:fs'),path=require('node:path')
const {createAccounts}=require('../playtest-lab/accounts.cjs')
const {createAnalytics}=require('../playtest-lab/analytics.cjs')
const types={html:'text/html',js:'text/javascript',css:'text/css',svg:'image/svg+xml'}
const root='/lab/'
const viewerReads=new Set(['api/runs','api/ai','api/summary','api/reports','api/daily'])
function launch({home,folder,origin,backupFolder,setupHash,adminName},assets){
 const accounts=createAccounts({home,origin,setupHash,adminName})
 const analytics=createAnalytics({home,folder,readTeam:accounts.readTeam,backupFolder})
 const stop=analytics.schedule()
 const host=new URL(origin).host
 const server=http.createServer(async(req,res)=>{
   res.setHeader('Cache-Control','private, no-store')
   res.setHeader('X-Content-Type-Options','nosniff')
   res.setHeader('Referrer-Policy','no-referrer')
   res.setHeader('Cross-Origin-Resource-Policy','same-origin')
   res.setHeader('Content-Security-Policy',"default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; connect-src 'self'; frame-ancestors 'none'; object-src 'none'; base-uri 'none'; form-action 'self'")
   const respond=(code,data)=>{
     const raw=Buffer.from(JSON.stringify(data))
     res.statusCode=code
     res.setHeader('Content-Type','application/json; charset=utf-8')
     if(raw.length>8192&&/\bgzip\b/.test(req.headers['accept-encoding']||'')){
       res.setHeader('Content-Encoding','gzip')
       zlib.gzip(raw,{level:2},(err,body)=>err?res.destroy():res.end(body))
     }else res.end(raw)
   }
   try{
     if(req.headers.host!==host)return respond(403,{error:'无效的访问地址'})
     const url=new URL(req.url,origin)
     if(!url.pathname.startsWith(root)||url.origin!==origin)return respond(404,{error:'路径不存在'})
     const file=url.pathname.slice(root.length)||'index.html'
     if(!file.startsWith('api/')){
       if(!['GET','HEAD'].includes(req.method)||!Object.hasOwn(assets,file))return respond(404,{error:'资源不存在'})
       const body=Buffer.from(assets[file],'base64')
       res.setHeader('Content-Type',types[file.split('.').pop()]+'; charset=utf-8')
       if(/\bgzip\b/.test(req.headers['accept-encoding']||'')){
         res.setHeader('Content-Encoding','gzip')
         return res.end(body)
       }
       return res.end(zlib.gunzipSync(body))
     }
     if(req.headers.origin&&req.headers.origin!==origin ||
       req.headers['sec-fetch-site']&&!['same-origin','none'].includes(req.headers['sec-fetch-site']))return respond(403,{error:'请在团队后台内访问'})
     if(await accounts.handle(req,res,url.pathname))return
     const user=accounts.requireUser(req,res,req.method==='GET'&&viewerReads.has(file))
     if(!user)return
     const params=Object.fromEntries(url.searchParams)
     if(req.method!=='GET')return respond(405,{error:'仅提供读取操作'})
     switch(file){
       case 'api/runs':return respond(200,await analytics.runs(params))
       case 'api/ai':
       case 'api/summary':return respond(200,await analytics.summary(params,user.role!=='viewer'))
       case 'api/reports':return respond(200,await analytics.listReports())
       case 'api/daily':return respond(200,await analytics.daily(params,user.role!=='viewer'))
       case 'api/status':{
         const info=await fs.promises.readFile(path.join(home,'scheduled.json'),'utf8').then(JSON.parse).catch(()=>null)
         return respond(200,{service:'playtest',schedule:'00:10 Asia/Shanghai',lastBackup:info?.snapshot||null,day:info?.day||null})
       }
       default:return respond(404,{error:'接口不存在'})
     }
   }catch(e){
     if(res.headersSent)return res.destroy()
     if([400,404,413,422,429].includes(e.statusCode))return respond(e.statusCode,{error:e.message})
     console.warn('Lab request failed',e.code||e.name)
     respond(500,{error:'读取失败，请重试或检查后台日志'})
   }
 })
 server.on('close',stop)
 server.on('clientError',(_,s)=>s.destroy())
 return server
}
module.exports={launch}
