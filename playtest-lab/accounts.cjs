'use strict'
// Private team workspace. One process owns its files. Session cookies never go to
// disk and a normal restart invalidates outstanding sessions, not user accounts.
const crypto = require('node:crypto')
const fs = require('node:fs')
const path = require('node:path')
const { promisify, isDeepStrictEqual } = require('node:util')
const scrypt = promisify(crypto.scrypt)
const options = { N:32768, r:8, p:3, maxmem:64*1024*1024 }
const hashPattern = /^s1\.[A-Za-z0-9_-]{22}\.[A-Za-z0-9_-]{43}$/
const token = () => crypto.randomBytes(32).toString('base64url')
const now = () => new Date().toISOString()
const iso = /^\d{4}-\d{2}-\d{2}$/
const sessionTTL = 12*3600
const teamLimit = 2*1024*1024

async function passwordHash(password) {
  const salt = crypto.randomBytes(16)
  const hash = await scrypt(password, salt, 32, options)
  return ['s1',salt.toString('base64url'),hash.toString('base64url')].join('.')
}

async function matches(password,encoded) {
  if(!hashPattern.test(encoded))return false
  const [,salt,hash] = encoded.split('.')
  const digest = await scrypt(password,Buffer.from(salt,'base64url'),32,options)
  return crypto.timingSafeEqual(digest,Buffer.from(hash,'base64url'))
}

class ClientError extends Error {
  constructor(status,message,extra){ super(message); this.status=status; this.extra=extra }
}
function check(ok,message='请求内容无效。',status=400){
  if(!ok)throw new ClientError(status,message)
}
const object = v=>v!==null && typeof v==='object' && !Array.isArray(v)
const validText = (v,max)=>typeof v==='string' && v.length<=max && !v.includes('\0')
const integer = x=>Number.isSafeInteger(x) && x>=0
const sources = ['sim','live','test']
const nameKey = name=>name.toLowerCase()
function userName(value){
  check(validText(value,80))
  const name=value.normalize('NFKC').trim()
  check(/^[\p{L}\p{N}._-]{2,40}$/u.test(name),'用户名须为 2 至 40 个文字、数字、点、横线或下划线。')
  return name
}
function validatePassword(password){
  check(validText(password,256) && password.length>=12 && password.trim().length>0,'密码须为 12 至 256 个字符。')
  return password
}
function json(res,status,body){
  res.writeHead(status,{
    'Content-Type':'application/json; charset=utf-8',
    'Cache-Control':'no-store',
    'Cross-Origin-Resource-Policy':'same-origin',
    'X-Content-Type-Options':'nosniff'
  })
  res.end(JSON.stringify(body))
}
async function readBody(req,limit){
  check(/^application\/json(?:\s*;|$)/i.test(req.headers['content-type']||''),'仅接受 JSON。',415)
  check(!(Number(req.headers['content-length'])>limit),'提交内容过大。',413)
  const chunks=[]
  let bytes=0
  for await (const data of req){
    bytes+=data.length
    check(bytes<=limit,'提交内容过大。',413)
    chunks.push(data)
  }
  let obj
  try{obj=JSON.parse(Buffer.concat(chunks).toString('utf8'))}catch{}
  check(object(obj))
  return obj
}

// Authoritative files are replaced only after a complete, flushed write.
function atomic(file,data){
  const tmp=file+'.'+token()+'.tmp'
  const fd=fs.openSync(tmp,'wx',0o600)
  try{
    try{fs.writeFileSync(fd,data);fs.fsyncSync(fd)}finally{fs.closeSync(fd)}
    fs.renameSync(tmp,file)
  }catch(error){
    try{fs.unlinkSync(tmp)}catch{}
    throw error
  }
}
function readJson(file,initial){
  try{return JSON.parse(fs.readFileSync(file,'utf8'))}
  catch(error){if(error.code==='ENOENT')return initial;throw error}
}
function journal(file,entry){
  try{fs.appendFileSync(file,JSON.stringify(entry)+'\n',{mode:0o600})}
  catch(error){console.error('Lab journal write failed',error.code)}
}
function recent(file){
  let fd
  try{
    fd=fs.openSync(file,'r')
    const size=fs.fstatSync(fd).size
    const buf=Buffer.alloc(Math.min(size,128*1024))
    fs.readSync(fd,buf,0,buf.length,size-buf.length)
    return buf.toString('utf8').trim().split('\n').slice(-200).reverse().flatMap(line=>{
      try{return [JSON.parse(line)]}catch{return []}
    })
  }catch(error){if(error.code==='ENOENT')return [];throw error}
  finally{if(fd!=null)fs.closeSync(fd)}
}

const emptyDocs=()=>({markers:[],surveys:{},checked:[],checkedRaw:[],experiments:[],changes:[]})
const fields={
  markers:['rid','pid','t','type','key','text','source'],
  surveys:['rid','pid','stamp','formed','status','selfBuild','intent','switchReason','block','joy','team','teammate','comment'],
  experiments:['id','title','hypothesis','change','status','check','result','scope','stamp'],
  changes:['id','date','version','priorVersion','parameter','before','after','reason','experimentId']
}
function validateRow(key,row){
  check(object(row))
  for(const [k,v] of Object.entries(row)){
    if(k==='author')continue
    check(fields[key].includes(k),'不支持该文档字段。')
    if(['rid','pid','t','key'].includes(k))check(integer(v))
    else if(k==='formed')check(v===null||integer(v)&&v<=1440)
    else check(validText(v,4096),'文档文字字段无效或过长。')
  }
  if(key==='markers'||key==='surveys'){
    check(integer(row.rid)&&integer(row.pid)&&row.pid<6,'场次或玩家编号无效。')
    if(key==='markers'){
      check(integer(row.key)&&integer(row.t)&&row.t<=1440&&validText(row.text,280)&&row.text.trim())
      check(['爽点','挫败','发现','配合','疑似数值问题'].includes(row.type))
      check(row.source==='本机'||row.source==='团队')
    }else{
      check(['已成型','未成型','未评价'].includes(row.status))
      check(row.formed==null||row.status==='已成型')
    }
  }else{
    check(validText(row.id,100)&&/^[\w.-]+$/.test(row.id),'文档编号无效。')
    if(key==='changes')check(iso.test(row.date)&&row.version?.trim()&&row.parameter?.trim(),'请填写改动日期、版本和涉及的参数。')
    else check(row.title?.trim(),'请填写实验名称。')
  }
}
function documentEdit(key,value,prior,user){
  if(key==='checked'||key==='checkedRaw'){
    check(Array.isArray(value)&&value.every(x=>validText(x,512)))
    return [...new Set(value)]
  }
  const survey=key==='surveys'
  check(survey?object(value):Array.isArray(value))
  const rowId=r=>survey?r.rid+'/'+r.pid:key==='markers'?r.key:r.id
  const old=new Map(Object.values(prior).map(r=>[rowId(r),r]))
  const seen=new Set()
  const rows=Object.entries(value).map(([k,row])=>{
    validateRow(key,row)
    const id=rowId(row)
    check(!seen.has(id)&&(!survey||k===id),'文档编号重复或不匹配。')
    seen.add(id)
    const before=old.get(id)
    const next={...row,author:before?.author}
    if(!isDeepStrictEqual(next,before))next.author=user.username
    return next
  })
  return survey?Object.fromEntries(rows.map(r=>[rowId(r),r])):rows
}

function createAccounts({home,origin,adminName=process.env.PAWA_LAB_ADMIN,setupHash=process.env.PAWA_LAB_SETUP_HASH}){
  const url=new URL(origin)
  const secure=url.protocol==='https:'
  if(!secure&&!(url.protocol==='http:'&&['127.0.0.1','[::1]','localhost'].includes(url.hostname)))
    throw Error('The team dashboard requires HTTPS outside loopback')
  const file=name=>path.join(home,name)
  fs.mkdirSync(home,{recursive:true,mode:0o700})
  const usersFile=file('accounts.json'),bootstrap=file('bootstrap.txt')
  if(adminName)adminName=userName(adminName)
  const stored=readJson(usersFile,undefined)
  if(stored!==undefined&&(!Array.isArray(stored?.users)||!stored.users.some(u=>u.role==='admin'&&!u.disabled)))
    throw Error('Invalid account store')
  let users=stored?.users||[]
  const setupRequired=()=>!users.length
  if(setupRequired()){
    if(setupHash){
      if(!hashPattern.test(setupHash))throw Error('Invalid setup hash')
    }else if(!fs.existsSync(bootstrap)){
      fs.writeFileSync(bootstrap,token()+'\n',{mode:0o600,flag:'wx'})
    }
  }
  const lookup=name=>users.find(u=>nameKey(u.username)===nameKey(name))
  const publicUser=u=>({username:u.username,role:u.role})
  const info=u=>({...publicUser(u),disabled:u.disabled,createdAt:u.createdAt,updatedAt:u.updatedAt})
  const audit=(event,by,target)=>journal(file('audit.ndjson'),{at:now(),event,by,target})
  function persist(row){
    const updated=users.filter(u=>u.username!==row.username).concat(row)
    atomic(usersFile,JSON.stringify({users:updated}))
    users=updated
  }
  function addUser(username,role,hash){
    check(!lookup(username),'此用户名已存在。',409)
    check(['admin','developer'].includes(role),'账号角色无效。')
    check(users.length<128,'账号数量已达上限。',409)
    const stamp=now(),row={username,role,hash,disabled:false,createdAt:stamp,updatedAt:stamp}
    persist(row)
    return row
  }

  // The room relay overwrites X-Forwarded-For in its loopback-only worker
  // request. A directly connected client cannot select the rate-limit key.
  function remote(req){
    const peer=req.socket.remoteAddress||'unknown'
    const forwarded=req.headers['x-forwarded-for']
    return /^(::1|(::ffff:)?127\.0\.0\.1)$/.test(peer)&&typeof forwarded==='string'&&
      /^[0-9a-f.:/]{1,60}$/i.test(forwarded)?forwarded:peer
  }
  const limits=new Map()
  function throttle(key,max,period){
    const t=Date.now()
    if(limits.size>2048)for(const [k,v] of limits)if(v.end<=t)limits.delete(k)
    let current=limits.get(key)
    if(!current||current.end<=t){
      check(limits.size<4096,'请求过多，请稍后重试。',429)
      limits.set(key,current={end:t+period,count:0})
    }
    check(++current.count<=max,'请求过多，请稍后重试。',429)
  }
  let busy=0
  async function expensive(work){
    check(busy<2,'登录请求较多，请稍后再试。',429)
    busy++
    try{return await work()}finally{busy--}
  }

  const sessions=new Map()
  // A link grants read access to anonymous play observations only. There is
  // no shared developer password and no link material in the user database.
  const viewer={username:'团队查看',role:'viewer'}
  const sharingFile=file('sharing.json')
  let grant=setupRequired()?null:readJson(sharingFile,null)
  const digest=value=>crypto.createHash('sha256').update(value).digest()
  const linkInfo=()=>({enabled:!!grant,createdAt:grant?.createdAt||null})
  function changeLink(action){
    const value=action==='rotate'?token():null
    const next=value?{digest:digest(value).toString('hex'),createdAt:now()}:null
    atomic(sharingFile,JSON.stringify(next))
    grant=next
    for(const [id,s] of sessions)if(s.user===viewer)sessions.delete(id)
    return value?{...linkInfo(),token:value}:linkInfo()
  }
  const cookie=secure?'__Secure-pawa_lab':'pawa_lab'
  function sid(req){
    const list=(req.headers.cookie||'').split(';').map(x=>x.trim()).filter(x=>x.startsWith(cookie+'='))
    return list.length===1?list[0].slice(cookie.length+1):''
  }
  function session(req){
    const id=sid(req),s=sessions.get(id)
    if(!s)return null
    if(s.expires<=Date.now()||(s.user===viewer?!grant:lookup(s.user.username)!==s.user)||s.user.disabled){
      sessions.delete(id)
      return null
    }
    return s
  }
  function requireUser(req,res,allowView=false){
    const s=session(req)
    if(!s){json(res,401,{error:'请先登录开发者账号。'});return null}
    if(s.user===viewer&&!allowView){json(res,403,{error:'查看链接不包含此权限。'});return null}
    return publicUser(s.user)
  }
  const sessionInfo=s=>({user:s?publicUser(s.user):null,csrf:s?.csrf||null,setupRequired:setupRequired(),adminName:setupRequired()?adminName||null:null})
  function setCookie(res,id){
    res.setHeader('Set-Cookie',cookie+'='+id+'; Path=/lab/; HttpOnly; SameSite=Strict; Max-Age='+(id?sessionTTL:0)+(secure?'; Secure':''))
  }
  function signIn(req,res,user){
    sessions.delete(sid(req))
    const id=token(),s={user,expires:Date.now()+sessionTTL*1000,csrf:token()}
    for(const [key,item] of sessions)if(item.expires<=Date.now())sessions.delete(key)
    if(sessions.size>=512)sessions.delete(sessions.keys().next().value)
    sessions.set(id,s)
    setCookie(res,id)
    return sessionInfo(s)
  }
  function revoke(username){
    for(const [id,s] of sessions)if(s.user.username===username)sessions.delete(id)
  }
  function readTeam(source){
    if(source===undefined)return Object.fromEntries(sources.map(k=>[k,readTeam(k)]))
    check(sources.includes(source),'数据源无效。')
    return readJson(file('team-'+source+'.json'),{source,version:0,docs:emptyDocs(),author:null,updatedAt:null})
  }
  function putTeam(body,user){
    const {source,version,docs}=body
    check(sources.includes(source)&&integer(version)&&object(docs)&&Object.keys(docs).length)
    const previous=readTeam(source)
    if(version!==previous.version)throw new ClientError(409,'其他成员已更新文档，请核对后重新保存。',{latest:previous})
    const next={...previous,author:user.username,version:version+1,updatedAt:now()}
    const keys=Object.keys(docs)
    for(const k of keys){
      check(Object.hasOwn(next.docs,k),'文档类型无效。')
      next.docs[k]=documentEdit(k,docs[k],previous.docs[k],user)
    }
    const data=JSON.stringify(next)
    check(Buffer.byteLength(data)<=teamLimit,'此来源的共享记录已达容量上限，请先归档。',413)
    atomic(file('team-'+source+'.json'),data)
    journal(file('history-'+source+'.ndjson'),{version:next.version,author:next.author,updatedAt:next.updatedAt,keys})
    return next
  }

  const routes={
    session:['GET'],login:['POST'],setup:['POST'],logout:['POST'],password:['POST'],
    users:['GET','POST'],team:['GET','PUT'],history:['GET'],
    view:['POST'],sharing:['GET','POST']
  }
  async function route(req,res,key,query){
    const read=req.method==='GET'
    check(routes[key].includes(req.method),'不支持此请求方式。',405)
    if(!read){
      check(req.headers.origin===url.origin,'请求来源不匹配。',403)
      check(!req.headers['sec-fetch-site']||req.headers['sec-fetch-site']==='same-origin','请求来源不匹配。',403)
    }
    const s=session(req)
    if(key==='session')return sessionInfo(s)
    if(key==='view'){
      throttle('view:'+remote(req),60,60*1000)
      const {token:value}=await readBody(req,1024)
      check(typeof value==='string'&&/^[A-Za-z0-9_-]{43}$/.test(value)&&grant&&
        /^[a-f0-9]{64}$/.test(grant.digest)&&crypto.timingSafeEqual(digest(value),Buffer.from(grant.digest,'hex')),
        '查看链接已失效，请向管理员获取新链接。',403)
      const existing=session(req)
      if(existing)return sessionInfo(existing)
      return signIn(req,res,viewer)
    }
    if(key==='setup'||key==='login'){
      if(key==='setup')check(setupRequired(),'管理员已初始化。',409)
      throttle('remote:'+remote(req),40,60*1000)
      const body=await readBody(req,4096)
      if(key==='setup')check(setupRequired(),'管理员已初始化。',409)
      const username=userName(body.username)
      const limitKey=key==='setup'?'setup':'account:'+nameKey(username)
      throttle(limitKey,8,5*60*1000)
      if(key==='setup'){
        const password=validatePassword(body.password)
        check(validText(body.code,256)&&body.code.length>0,'请输入一次性初始化口令。')
        check(!adminName||username===adminName,'请使用预设管理员名。')
        let valid=false
        if(setupHash)valid=await expensive(()=>matches(body.code,setupHash))
        else {
          const expected=Buffer.from(fs.readFileSync(bootstrap,'utf8').trim())
          const supplied=Buffer.from(body.code)
          valid=expected.length>0&&expected.length===supplied.length&&crypto.timingSafeEqual(expected,supplied)
        }
        if(!valid){audit('setup-denied');throw new ClientError(403,'初始化口令无效。')}
        check(body.code!==password,'登录密码不能与初始化口令相同。')
        const hash=await expensive(()=>passwordHash(password))
        check(setupRequired(),'管理员已初始化。',409)
        const user=addUser(username,'admin',hash)
        if(fs.existsSync(bootstrap))fs.unlinkSync(bootstrap)
        audit('setup',username)
        return signIn(req,res,user)
      }
      check(validText(body.password,256))
      const user=lookup(username)
      // Unknown users incur the same hash workload.
      const hash=user?.hash||users[0]?.hash
      const valid=hash&&await expensive(()=>matches(body.password,hash))
      if(!valid||!user||user.disabled||lookup(username)!==user){
        audit('login-denied')
        throw new ClientError(401,'用户名或密码不正确，或账号已停用。')
      }
      limits.delete(limitKey)
      audit('login',user.username)
      return signIn(req,res,user)
    }

    check(s,'请先登录开发者账号。',401)
    const current=s.user
    const stillAuthorized=()=>check(session(req)===s,'会话已过期，请重新登录。',401)
    if(current===viewer)check(key==='logout','此会话只能查看匿名对局。',403)
    if(key==='users'||key==='sharing')check(current.role==='admin','仅管理员可管理账号和查看链接。',403)
    let body
    if(!read){
      check(req.headers['x-csrf-token']===s.csrf,'登录状态已变化，请刷新页面。',403)
      throttle('write:'+current.username,120,60*1000)
      body=await readBody(req,key==='team'?teamLimit+16384:4096)
      stillAuthorized()
    }
    if(key==='logout'){
      sessions.delete(sid(req))
      setCookie(res,'')
      audit('logout',current.username)
      return sessionInfo(null)
    }
    if(key==='sharing'){
      if(read)return linkInfo()
      check(['rotate','revoke'].includes(body.action))
      const result=changeLink(body.action)
      audit('link-'+body.action,current.username)
      return result
    }
    if(key==='password'){
      const password=validatePassword(body.password)
      check(validText(body.currentPassword,256))
      throttle('change:'+current.username,8,5*60*1000)
      const hash=await expensive(async()=>{
        check(await matches(body.currentPassword,current.hash),'原密码错误。',403)
        return passwordHash(password)
      })
      stillAuthorized()
      const user={...current,hash,updatedAt:now()}
      persist(user)
      revoke(current.username)
      audit('password',current.username)
      return signIn(req,res,user)
    }
    if(key==='users'){
      if(!read){
        const username=userName(body.username),action=body.action
        check(['create','reset','enable','disable'].includes(action))
        const prior=lookup(username)
        if(action==='create'){
          const hash=await expensive(()=>passwordHash(validatePassword(body.password)))
          stillAuthorized()
          addUser(username,body.role||'developer',hash)
        }else{
          check(prior,'找不到该账号。',404)
          check(current!==prior,'请勿停用或重置本人，请用修改密码功能。')
          const changes=action==='reset'?{hash:await expensive(()=>passwordHash(validatePassword(body.password)))}:{disabled:action==='disable'}
          stillAuthorized()
          check(lookup(username)===prior,'账号已被修改，请刷新。',409)
          persist({...prior,...changes,updatedAt:now()})
          revoke(prior.username)
          limits.delete('account:'+nameKey(username))
        }
        audit(action,current.username,username)
      }
      return {users:users.map(info)}
    }
    if(key==='team'&&!read)return putTeam(body,current)
    const source=query.get('source')
    check(sources.includes(source),'请选择数据源。')
    if(key==='team')return readTeam(source)
    return {history:recent(file('history-'+source+'.ndjson'))}
  }
  async function handle(req,res,pathname){
    const request=new URL(req.url,'http://localhost')
    const key=String(pathname||request.pathname).split('?')[0].replace(/^\/(?:lab\/)?api\//,'')
    if(!Object.hasOwn(routes,key))return false
    try{json(res,200,await route(req,res,key,request.searchParams))}
    catch(err){
      if(err instanceof ClientError)json(res,err.status,{error:err.message,...err.extra})
      else{
        console.error('Lab account operation failed',err.code||err.name)
        json(res,500,{error:'团队存储暂不可用，请稍后重试。'})
      }
    }
    return true
  }
  return {handle,requireUser,readTeam}
}

module.exports = { createAccounts,passwordHash }
