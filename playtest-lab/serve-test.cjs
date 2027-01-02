'use strict'
const {test}=require('node:test'),assert=require('node:assert/strict')
const fs=require('node:fs'),os=require('node:os'),path=require('node:path'),http=require('node:http')
const {createPull,settings}=require('./pull.cjs'),{createLab}=require('./serve.cjs'),{catalog}=require('./registry.cjs')
const temp=t=>{const d=fs.mkdtempSync(path.join(os.tmpdir(),'pawa-labs-'));t.after(()=>fs.rmSync(d,{recursive:true,force:true,maxRetries:5}));return d}
// The room server as pull.cjs sees it
function fake(far){
 const asked=[]
 const run=async(_,words)=>{
  asked.push(words)
  const [,...want]=words.split(' '),name=id=>path.join(far,id+'.ndjson')
  if(!want.length)return Buffer.from(fs.readdirSync(far).map(f=>f+' '+fs.statSync(path.join(far,f)).size+'\n').join(''))
  return Buffer.concat(want.flatMap(w=>{const [id,from]=w.split(':'),b=fs.readFileSync(name(id)).subarray(+from);return [Buffer.from(id+' '+from+' '+b.length+'\n'),b]}))
 }
 return {asked,run}
}
test('Copies what is new, continues a growing record at whole lines and asks no more than it has to',async t=>{
 const far=temp(t),folder=path.join(temp(t),'records'),{asked,run}=fake(far),p=createPull({folder,login:{},run})
 const put=(id,s)=>fs.writeFileSync(path.join(far,id+'.ndjson'),s),got=id=>fs.readFileSync(path.join(folder,id+'.ndjson'),'utf8')
 put(1,'a\nb\n');put(20,'é\nhal');await p.pull()
 assert.equal(got(1),'a\nb\n');assert.equal(got(20),'é\n');assert.deepEqual(asked,['lab','lab 20:0 1:0'])
 await p.pull();assert.equal(asked.length,3,'half a line is not fetched again and again')
 put(20,'é\nhalf\nnext\n');await Promise.all([p.pull(),p.pull()])
 assert.equal(got(20),'é\nhalf\nnext\n');assert.deepEqual(asked.slice(3),['lab','lab 20:3'],'two who ask share one answer')
 assert.equal(p.state.error,null);assert.equal(p.state.files,2)
})
test('A server that is away or talks nonsense changes nothing here',async t=>{
 const folder=temp(t);let say='../../x.ndjson 5\n';const p=createPull({folder,login:{},run:async()=>{if(!say)throw Error('away');return Buffer.from(say)}})
 const warn=console.warn;console.warn=()=>{};t.after(()=>{console.warn=warn})
 await p.pull();assert.match(p.state.error,/列表/);say='';await p.pull();assert.equal(p.state.error,'away');assert.deepEqual(fs.readdirSync(folder),[])
 const file=path.join(folder,'ssh.json');assert.equal(settings(file),null)
 for(const to of ['-oProxyCommand=x@y','a b@c','host'])assert.throws(()=>{fs.writeFileSync(file,JSON.stringify({to,key:'k'}));settings(file)})
 fs.writeFileSync(file,JSON.stringify({to:'me@host.test',key:'~/k'}));assert.equal(settings(file).key,os.homedir()+'/k')
})
test('The dashboard answers this computer only, and keeps notes',async t=>{
 const home=temp(t),folder=path.join(home,'records');fs.mkdirSync(folder)
 const id=Date.now()-60000,row={seat:1,host:true,join:0,received:0,age:0,seq:1,lost:0,size:catalog.cards.length,end:true,events:[[2,0,80,90,[[0,-1]],[[10,-1]]],[1,0,100,80,90,0,0,0,0,0,0,0,0,0],[9,0,3]]}
 const write=(id,more)=>fs.writeFileSync(path.join(folder,id+'.ndjson'),[{id,start:id,version:'0.24.0',asc:0,format:3,...more},row].map(x=>JSON.stringify(x)+'\n').join(''))
 write(id);write(id+1,{test:true})
 const server=createLab({home,folder,login:null});await new Promise(ok=>server.listen(0,'127.0.0.1',ok));t.after(()=>new Promise(ok=>{server.close(ok);server.closeAllConnections()}))
 const at='http://127.0.0.1:'+server.address().port,get=(u,o)=>fetch(at+'/labs/'+u,o)
 assert.equal((await fetch(at+'/')).url,at+'/labs/')
 for(const f of ['','app.js','workspace.js','catalog.js'])assert.equal((await get(f)).status,200,f)
 for(const f of ['serve.cjs','../server/server.js','%2e%2e/README.md'])assert.equal((await get(f)).status,404,f)
 const r=await (await get('api/runs')).json();assert.deepEqual(r.runs.map(x=>x.id),[id],'rooms where everything was free are left out');assert.equal(r.runs[0].players[0].minutes[0].left[0],catalog.cards[0][1])
 assert.equal((await (await get('api/summary')).json()).totals.marks,1);assert.match((await (await get('api/daily')).json()).markdown,/日报/)
 assert.equal((await (await get('api/status')).json()).pull.from,'folder')
 const put=(version,headers={})=>get('api/team',{method:'PUT',headers:{'content-type':'application/json',...headers},body:JSON.stringify({source:'live',version,docs:{changes:[{id:'1',date:'2027-01-02',version:'0.24.0',parameter:'mana',before:'1',after:'2'}]}})})
 assert.equal((await put(0,{origin:'https://evil.test'})).status,403);assert.equal((await put(0)).status,200);assert.equal((await put(0)).status,409)
 assert.equal((await (await get('api/team?source=live')).json()).docs.changes[0].parameter,'mana');assert.equal((await (await get('api/history?source=live')).json()).history.length,1)
 assert.equal((await get('api/runs',{headers:{'sec-fetch-site':'cross-site'}})).status,403)
 const named=await new Promise(ok=>http.get(at+'/labs/',{headers:{host:'evil.test'}},x=>{x.resume();ok(x.statusCode)}));assert.equal(named,403)
 const env={...process.env,PAWA_LAB_PORT:String(server.address().port)}
 const out=await new Promise((ok,bad)=>require('node:child_process').execFile(process.execPath,[path.join(__dirname,'ai.cjs'),'history'],{env},(e,s)=>e?bad(e):ok(s)));assert.equal(JSON.parse(out).total,1)
})
