'use strict'
const {test}=require('node:test')
const assert=require('node:assert/strict')
const http=require('node:http')
const crypto=require('node:crypto')
const fs=require('node:fs')
const path=require('node:path')
const os=require('node:os')
const {createAccounts,passwordHash}=require('./accounts.cjs')

const fresh=()=>crypto.randomBytes(20).toString('base64url')

async function fixture(t,config={}){
  const home=fs.mkdtempSync(path.join(os.tmpdir(),'pawa-accounts-'))
  const file=name=>path.join(home,name)
  let accounts
  const server=http.createServer(async(req,res)=>{
    const route=new URL(req.url,'http://localhost').pathname.replace('/lab/','/')
    if(await accounts.handle(req,res,route))return
    const user=accounts.requireUser(req,res)
    if(user)res.end(JSON.stringify(user))
  })
  await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve))
  t.after(async()=>{
    const closing=new Promise(resolve=>server.close(resolve))
    server.closeAllConnections?.()
    await closing
    for(const item of fs.readdirSync(home))fs.unlinkSync(file(item))
    fs.rmdirSync(home)
  })
  const remote='http://127.0.0.1:'+server.address().port
  const origin=config.origin||remote
  const restart=()=>accounts=createAccounts({home,origin,adminName:'',setupHash:'',...config})
  restart()
  function client(){
    let cookie,csrf
    return async(route,body,status=200,headers={})=>{
      const h={Origin:origin,...headers}
      if(cookie)h.Cookie=cookie
      if(csrf&&!Object.hasOwn(h,'X-CSRF-Token'))h['X-CSRF-Token']=csrf
      if(body)h['Content-Type']='application/json'
      const res=await fetch(remote+'/lab/api/'+route,{method:!body?'GET':route==='team'?'PUT':'POST',headers:h,body:JSON.stringify(body)})
      const json=await res.json()
      assert.equal(res.status,status,route+': '+(json.error||'unexpected code'))
      const header=res.headers.get('set-cookie')
      if(header){
        assert.match(header,/HttpOnly/)
        assert.match(header,/Path=\/lab\//)
        assert.match(header,/SameSite=Strict/)
        if(origin.startsWith('https:'))assert.match(header,/; Secure/)
        cookie=header.split(';')[0]
        csrf=json.csrf
      }
      return json
    }
  }
  return {file,client,restart,readTeam:(source)=>accounts.readTeam(source)}
}

test('One-time bootstrap, same-origin writes, account roles and session revocation',async t=>{
  const {file,client,restart}=await fixture(t)
  const admin=client(),other=client(),dev=client(),dev2=client()
  const username='玩家开发',code=fs.readFileSync(file('bootstrap.txt'),'utf8').trim(),password=fresh()
  const setup={username,code,password}
  assert.deepEqual(await admin('session'),{setupRequired:true,csrf:null,user:null,adminName:null})
  await dev('private',undefined,401)
  await dev('team?source=live',undefined,401)
  await dev('users',undefined,401)
  await admin('setup',{...setup,code:'invalid'},403)
  await admin('setup',{...setup,password:'tiny'},400)
  await admin('setup',setup,403,{Origin:'https://another.example'})
  const s=await admin('setup',setup)
  assert.deepEqual(s.user,{username,role:'admin'})
  assert(!fs.existsSync(file('bootstrap.txt')))
  await other('setup',setup,409)
  const creds={username:'dev02',password:fresh()}
  const create={...creds,action:'create'}
  await admin('users',create,403,{'X-CSRF-Token':'wrong'})
  await admin('users',create,403,{Origin:'https://another.example'})
  const {users}=await admin('users',create)
  assert.equal(users[1].role,'developer')
  assert(!JSON.stringify(users).includes('hash'))
  await admin('users',{action:'disable',username},400)
  await dev('login',creds)
  await dev2('login',creds)
  await dev('users',undefined,403)
  await dev('users',create,403)
  assert.deepEqual(await dev('private'),{username:'dev02',role:'developer'})
  const replacement=fresh()
  await dev('password',{currentPassword:creds.password,password:replacement})
  await dev2('private',undefined,401)
  await dev2('login',creds,401)
  await admin('users',{action:'disable',username:'dev02'})
  await dev('private',undefined,401)
  await dev('login',{username:'dev02',password:replacement},401)
  await admin('users',{action:'enable',username:'dev02'})
  await dev('login',{username:'dev02',password:replacement})
  await admin('users',{action:'reset',...creds})
  await dev('private',undefined,401)
  await dev('login',creds)
  await dev('logout',{})
  await dev('private',undefined,401)
  restart()
  assert.equal((await admin('session')).setupRequired,false)
  await admin('setup',setup,409)
  await admin('private',undefined,401)
  await admin('login',{username,password})
  for(const name of ['accounts.json','audit.ndjson']){
    const text=fs.readFileSync(file(name),'utf8')
    for(const secret of [code,password,replacement,creds.password,s.csrf])assert(!text.includes(secret))
    if(process.platform!=='win32')assert.equal(fs.statSync(file(name)).mode&0o077,0)
  }
})

test('Concurrent setup permits only one owner and a preset bootstrap is single use',async t=>{
  const code=fresh(),setupHash=await passwordHash(code)
  const {file,client,restart}=await fixture(t,{origin:'https://rooms.example',adminName:'boss',setupHash})
  assert(!fs.existsSync(file('bootstrap.txt')))
  const first=client(),second=client()
  assert.equal((await first('session')).adminName,'boss')
  await first('setup',{username:'other',password:fresh(),code},400)
  const body={username:'boss',password:fresh(),code}
  const requests=[first,second].map(c=>c('setup',body).catch(e=>e.actual))
  const results=await Promise.all(requests)
  assert.equal(results.filter(x=>x.user?.role==='admin').length,1)
  assert.equal(results.filter(x=>x===409).length,1)
  restart()
  await client()('setup',body,409)
  assert.equal(JSON.parse(fs.readFileSync(file('accounts.json'))).users.length,1)
})

test('Document versions, isolated sources, server-side authors and persistent history',async t=>{
  const {file,client,restart,readTeam}=await fixture(t)
  const admin=client(),member=client()
  await admin('setup',{username:'admin',password:fresh(),code:fs.readFileSync(file('bootstrap.txt'),'utf8').trim()})
  const creds={username:'analyst',password:fresh()}
  await admin('users',{action:'create',...creds})
  await member('login',creds)
  const first=await admin('team?source=live')
  assert.equal(first.version,0)
  const marker={rid:5,pid:2,t:1,key:812,text:'测试',source:'本机',author:'spoof',type:'发现'}
  const survey={rid:5,pid:2,status:'已成型',formed:0,stamp:'today'}
  const experiment={id:'exp1',title:'新实验',hypothesis:'一次记录',status:'复测中'}
  const change={id:'c1',date:'2027-01-02',version:'1.0',priorVersion:'0.16',parameter:'A',before:'4',after:'5',reason:'原因',experimentId:'exp1'}
  const patch={source:'live',version:0,docs:{markers:[marker],surveys:{'5/2':survey},experiments:[experiment],changes:[change],checked:['a'],checkedRaw:['b']}}
  const edit=await admin('team',patch)
  assert.equal(edit.docs.markers[0].author,'admin')
  assert.equal(edit.docs.surveys['5/2'].author,'admin')
  assert.equal(edit.docs.changes[0].parameter,'A')
  assert.deepEqual((await member('team',patch,409)).latest,edit)
  assert.deepEqual(await member('team?source=live'),edit)
  const next=await member('team',{source:'live',version:1,docs:{markers:[marker,{...marker,key:813}]}})
  assert.deepEqual(next.docs.markers.map(m=>m.author),['admin','analyst'])
  assert.equal(next.docs.surveys['5/2'].formed,0)
  assert.equal(next.version,2)
  assert.equal((await member('team?source=test')).version,0)
  assert.equal((await member('team?source=sim')).version,0)
  await member('team',{source:'live',version:2,docs:{unknown:[]}},400)
  await member('team',{source:'live',version:2,docs:{markers:[{...marker,pid:8}]}},400)
  await member('team',{source:'live',version:2,docs:{surveys:{'5/4':survey}}},400)
  await member('team',{source:'live',version:2,docs:{markers:[marker,marker]}},400)
  const h=await member('history?source=live')
  assert.deepEqual(h.history.map(e=>[e.author,e.version]),[['analyst',2],['admin',1]])
  restart()
  assert.deepEqual(readTeam('live'),next)
  assert.deepEqual(readTeam().live,next)
  assert.throws(()=>readTeam('unsupported'))
})

test('Rate limits are applied before repeated bootstrap attempts',async t=>{
  const {client}=await fixture(t)
  const requester=client()
  for(let i=0;i<9;i++)await requester('setup',{code:'incorrect',username:'owner',password:fresh()},i===8?429:403)
})

test('Share links work across devices, survive restarts, and never grant team or write access',async t=>{
  const {file,client,restart}=await fixture(t)
  const admin=client(),member=client(),one=client(),two=client()
  const username='owner',password=fresh(),code=fs.readFileSync(file('bootstrap.txt'),'utf8').trim()
  const owner=await admin('setup',{username,password,code})
  await one('sharing',undefined,401)
  assert.equal((await admin('sharing')).enabled,false)
  await admin('sharing',{action:'rotate'},403,{'X-CSRF-Token':'bad'})
  const dev={username:'tester',password:fresh()}
  await admin('users',{action:'create',...dev})
  await member('login',dev)
  await member('sharing',{action:'rotate'},403)
  const grant=await admin('sharing',{action:'rotate'})
  assert.match(grant.token,/^[a-zA-Z0-9_-]{43}$/)
  assert(!('token' in await admin('sharing')))
  const open={token:grant.token}
  assert.equal((await admin('view',open)).csrf,owner.csrf)
  await one('view',open,403,{Origin:'https://another.example'})
  await one('view',{token:'x'.repeat(43)},403)
  await one('view',undefined,405)
  const a=await one('view',open),b=await two('view',open)
  assert.equal(a.user.role,'viewer')
  assert.notEqual(a.csrf,b.csrf)
  assert.deepEqual(await one('view',open),a)
  for(const route of ['users','team?source=live','history?source=live','sharing','private'])await one(route,undefined,403)
  for(const route of ['team','users','sharing','password'])await one(route,{action:'rotate'},403)
  await one('logout',{})
  assert.equal((await one('session')).user,null)
  assert.equal((await two('session')).user.role,'viewer')
  for(const name of ['accounts.json','audit.ndjson','sharing.json'])assert(!fs.readFileSync(file(name),'utf8').includes(grant.token))
  restart()
  assert.equal((await one('view',open)).user.role,'viewer')
  await admin('login',{username,password})
  const next=await admin('sharing',{action:'rotate'})
  assert.equal((await one('session')).user,null)
  await two('view',open,403)
  await two('view',{token:next.token})
  assert.equal((await admin('sharing',{action:'revoke'})).enabled,false)
  assert.equal((await two('session')).user,null)
  restart()
  await one('view',{token:next.token},403)
})
