'use strict'
// Exercise the single file shipped by the systemd updater, with no checkout next to it.
const {test}=require('node:test')
const {spawn,execFileSync}=require('node:child_process')
const fs=require('node:fs/promises'),path=require('node:path'),os=require('node:os'),net=require('node:net'),crypto=require('node:crypto')
const assert=require('node:assert/strict')
const delay=ms=>new Promise(r=>setTimeout(r,ms))
test('release payload supports login, a real room socket, paged history, daily job and read-only AI', {timeout:35000},async t=>{
 const temp=await fs.mkdtemp(path.join(os.tmpdir(),'pawa-lab-release-'))
 const listener=net.createServer()
 await new Promise(ok=>listener.listen(0,'127.0.0.1',ok))
 const port=listener.address().port
 await new Promise(ok=>listener.close(ok))
 const origin='http://127.0.0.1:'+port
 await fs.copyFile(path.join(__dirname,'server.js'),path.join(temp,'server.js'))
 await fs.writeFile(path.join(temp,'version'),'v0.23.2')
 const state=path.join(temp,'private'),home=path.join(state,'lab')
 await fs.mkdir(state)
 const env={...process.env,NODE_ENV:'production',STATE_DIRECTORY:'private',PAWA_ORIGINS:'https://pawa.dev',PAWA_LAB_ORIGIN:origin,PAWA_LAB_DIR:'',PAWA_LAB_HOME:'',PAWA_LAB_OFF:'',PAWA_LAB_URL:origin+'/lab/',PAWA_LAB_SESSION_DIR:temp,BIND:'127.0.0.1'}
 for(const k of ['PAWA_STATS','PAWA_BOARD','PAWA_LAB_SETUP_HASH','PAWA_LAB_ADMIN','PAWA_LAB_BACKUPS','PAWA_WEB'])delete env[k]
 const child=spawn(process.execPath,['server.js',String(port)],{cwd:temp,env,windowsHide:true})
 let err=''
 child.stderr.on('data',v=>{err+=v})
 t.after(async()=>{
   if(child.exitCode===null){const done=new Promise(ok=>child.on('exit',ok));child.kill();await done}
   await fs.rm(temp,{recursive:true,force:true})
 })
 const api=origin+'/lab/api/'
 for(let i=0;i<100;i++){
   if((await fetch(api+'session').catch(()=>null))?.ok)break
   if(i===99)assert.fail('Not ready '+err)
   await delay(60)
 }
 assert.equal((await fetch(origin+'/health').then(r=>r.json())).version,'0.23.2')
 for(const url of ['runs','ai','summary','daily','reports','status','team?source=live','users'])assert.equal((await fetch(api+url)).status,401,url)
 for(const name of ['','team.js','app.js','catalog.js'])assert.equal((await fetch(origin+'/lab/'+name)).status,200)
 const code=(await fs.readFile(path.join(home,'bootstrap.txt'),'utf8')).trim()
 const password=crypto.randomBytes(32).toString('hex')
 const setup=await fetch(api+'setup',{method:'POST',headers:{'Content-Type':'application/json',Origin:origin},body:JSON.stringify({username:'labtester',password,code})})
 assert.equal(setup.status,200)
 const cookie=setup.headers.get('set-cookie').split(';')[0]
 const get=async uri=>{
   const r=await fetch(api+uri,{headers:{Cookie:cookie}})
   assert.equal(r.status,200,uri)
   return r.json()
 }
 const ws=new WebSocket('ws://127.0.0.1:'+port+'/ws')
 const joined=await new Promise((ok,bad)=>{
   ws.onopen=()=>ws.send(JSON.stringify({t:'join',name:'name-not-retained',ver:'0.23.2',new:{test:true}}))
   ws.onmessage=e=>ok(JSON.parse(e.data))
   ws.onerror=bad
 })
 assert.equal(joined.lab,1)
 ws.send(JSON.stringify({t:'lab1',rev:1,seq:1,lost:0,age:0,size:363,end:true,events:[[2,0,80,90,[[0,-1]],[[10,-1]]],[1,0,100,80,90,0,0,0,0,0,0,0,0,0],[9,0,3]]}))
 await new Promise(ok=>{ws.onclose=ok;ws.close()})
 await delay(150)
 const history=await get('runs?source=test&limit=1')
 assert.equal(history.total,1)
 assert.equal(history.runs[0].players[0].minutes[0].left[0],'电火花')
 assert(!JSON.stringify(history).includes('name-not-retained'))
 assert.equal((await get('runs?source=live')).total,0)
 assert.equal((await get('ai?source=test')).totals.marks,1)
 assert((await get('daily?source=test')).markdown)
 assert((await get('reports')).reports.length)
 await fs.writeFile(path.join(temp,'session.json'),JSON.stringify({origin,cookie,expires:Date.now()+20000}))
 const ai=path.resolve(__dirname,'../playtest-lab/ai.cjs')
 const cli=(cmd,input='')=>execFileSync(process.execPath,[ai,...cmd],{env,cwd:temp,input,encoding:'utf8',windowsHide:true})
 assert.equal(JSON.parse(cli(['summary','--source','test'])).totals.runs,1)
 const {csrf}=await get('session')
 const docs={experiments:[{id:'a',title:'Linked experiment'},{id:'b',title:'Other'}],
   changes:[{id:'c',date:'2027-01-01',version:'0.23.1',priorVersion:'0.23.0',experimentId:'a',parameter:'mana'}]}
 const saved=await fetch(api+'team',{method:'PUT',headers:{Cookie:cookie,Origin:origin,'X-CSRF-Token':csrf,'Content-Type':'application/json'},
   body:JSON.stringify({source:'live',version:0,docs})})
 assert.equal(saved.status,200)
 const post=async (uri,body,headers={})=>fetch(api+uri,{method:'POST',headers:{...headers,Origin:origin,'Content-Type':'application/json'},body:JSON.stringify(body)})
 const owner={Cookie:cookie,'X-CSRF-Token':csrf}
 const share=await (await post('sharing',{action:'rotate'},owner)).json()
 const viewer=await post('view',{token:share.token})
 assert.equal(viewer.status,200)
 const readLink=uri=>fetch(api+uri,{headers:{Cookie:viewer.headers.get('set-cookie').split(';')[0]}})
 for(const uri of ['team?source=live','history?source=live','status','users','sharing'])assert.equal((await readLink(uri)).status,403)
 const future='2099-12-30'
 for(const uri of ['runs?source=test','summary?source=test','reports','daily?source=live&date='+future,'ai?source=live']){
   const response=await readLink(uri)
   assert.equal(response.status,200,uri)
   const raw=await response.text()
   assert(!raw.includes('Linked experiment')&&!raw.includes('labtester')&&!raw.includes(share.token)&&!raw.includes('"collaboration"'))
   if(uri.startsWith('runs'))assert.equal(JSON.parse(raw).runs[0].capture.catalogMatch,true)
 }
 assert(!(await get('reports')).reports.some(x=>x.date===future))
 await post('sharing',{action:'revoke'},owner)
 assert.equal((await readLink('runs?source=live')).status,401)
 for(const version of ['0.23.1','0.23.0']){
   const linked=JSON.parse(cli(['changes','--version',version]))
   assert.deepEqual(linked.changes.map(x=>x.id),['c'])
   assert.deepEqual(linked.experiments.map(x=>x.id),['a'])
 }
 const input=[{id:1,method:'initialize'},{id:2,method:'tools/list'},{id:3,method:'tools/call',params:{name:'pawa_summary',arguments:{source:'test'}}}].map(x=>JSON.stringify({jsonrpc:'2.0',...x})).join('\n')+'\n'
 const mcp=cli(['mcp'],input).trim().split('\n').map(JSON.parse)
 assert(mcp[1].result.tools.every(d=>d.annotations.readOnlyHint))
 assert.equal(JSON.parse(mcp[2].result.content[0].text).totals.events,3)
 assert.equal(err,'')
})
