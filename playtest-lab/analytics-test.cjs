'use strict'
const {test}=require('node:test')
const assert=require('node:assert/strict')
const fs=require('node:fs/promises')
const path=require('node:path')
const os=require('node:os')
const {createAnalytics,verifyBackup}=require('./analytics.cjs')
const started=Date.parse('2027-01-01T00:05:00+08:00')
const now=()=>Date.parse('2027-01-02T00:11:00+08:00')
async function fixture(t){
  const base=await fs.mkdtemp(path.join(os.tmpdir(),'pawa-analytics-'))
  const folder=path.join(base,'records'),home=path.join(base,'team'),backupFolder=path.join(base,'backup')
  await fs.mkdir(folder);await fs.mkdir(home)
  t.after(async()=>{
    // All artifacts are exclusively created in the random directory above.
    async function dispose(d){
      for(const f of await fs.readdir(d,{withFileTypes:true})){
        const file=path.join(d,f.name)
        if(f.isDirectory())await dispose(file)
        else await fs.unlink(file)
      }
      await fs.rmdir(d)
    }
    await dispose(base)
  })
  const docs={markers:[{rid:started,pid:0,text:'local-note'}],
    surveys:{first:{rid:started,pid:0,status:'已成型',comment:'private-comment'}},
    changes:[{date:'2027-01-01',version:'dev',parameter:'fireball'}]}
  const team={live:{version:1,source:'live',docs},test:{version:0,source:'test',docs:{}},sim:{version:0,source:'sim',docs:{}}}
  const options={folder,home,now,readTeam:()=>team,backupFolder}
  const cards=require('./registry.cjs').catalog.cards
  async function seed(id,overrides={}){
    const h={format:3,version:'dev',test:false,id,start:id,asc:2,...overrides}
    const base={seat:1,host:true,join:0,lost:0,size:cards.length}
    const start={...base,received:0,age:0,seq:1,end:false,events:[
      [1,0,100,90,100,5,0,0,0,0,0,0,0,0],
      [2,0,90,100,[[0,-1]],[[10,-1]]]
    ]}
    const stop={...base,received:5000,age:5000,seq:2,end:true,events:[
      [13,1000,0,1,100,80,[],19],[13,1200,0,2,100,90,[0],2],
      [3,1250,0,1,[0],0,0,2],[3,1500,0,0,[0],3,99999,4],[9,1599,1],
      [6,2100,0,0,123,50,2],[8,2500,30,5,0,1],
      [1,5000,60,80,100,5,0,41,2,3,1,5,4,2]
    ]}
    const content=[h,start,stop].map(x=>JSON.stringify(x)).join('\n')+'\n'
    await fs.writeFile(path.join(folder,id+'.ndjson'),content)
    return content
  }
  return {folder,home,base,seed,team,options,backupFolder,svc:createAnalytics(options)}
}

test('All history, source isolation, numbered pages, Beijing date boundaries, filters and validation',async t=>{
  const {svc,seed,folder}=await fixture(t)
  for(let i=0;i<37;i++)await seed(started+i)
  await seed(started+37,{test:true})
  await seed(started-600000,{version:'0.1.1'})
  await fs.writeFile(path.join(folder,'1.ndjson'),'not a header')
  await fs.writeFile(path.join(folder,'team.json'),'never read')
  const a=await svc.runs({source:'live',page:'1',limit:'32'})
  const b=await svc.runs({page:2})
  assert.equal(a.total,38)
  assert.equal(a.warnings,1)
  assert.equal(a.pages,2)
  assert.equal(a.runs.length,32)
  assert.equal(b.runs.length,6)
  assert.equal(new Set([...a.runs,...b.runs].map(r=>r.id)).size,38)
  assert.equal((await svc.runs({id:started+37})).total,0)
  assert.equal((await svc.runs({source:'test',id:started+37})).runs[0].id,started+37)
  assert.equal((await svc.runs({date:'2027-01-01',limit:10})).pages,4)
  assert.equal((await svc.runs({to:'2026-12-31'})).total,1)
  assert.equal((await svc.runs({version:'0.1.1'})).total,1)
  assert.equal((await svc.runs({q:String(started+12)})).runs[0].id,started+12)
  for(const p of [{date:'2027-02-29'},{page:-1},{id:'../'},{source:'sim'},{limit:33},{version:'*'},{question:'a'.repeat(501)}])
    await assert.rejects(svc.runs(p),{status:400})
})

test('AI summary reports all matches, keeps polls separate, excludes free text and explains each denominator',async t=>{
  const {svc,seed}=await fixture(t)
  for(let i=0;i<34;i++)await seed(started+i)
  await seed(started+100,{test:true})
  const s=await svc.summary({source:'live',date:'2027-01-01',question:'缺蓝几次？'})
  assert.equal(s.totals.runs,34)
  assert.equal(s.samples.length,32)
  assert(s.samplesTruncated)
  assert.equal((await svc.summary({recent:2})).totals.runs,2)
  assert.equal(s.totals.damage,41*34)
  assert.equal(s.totals.frustration,34)
  assert.equal(s.totals.blocked,2*34)
  assert.equal(s.totals.waitingPolls,19*34)
  assert.equal(s.issues[0].denominator,5*34)
  assert.equal(s.issues[0].kind,'budget')
  assert.equal(s.evidence[0].kind,'budget')
  assert.equal(s.evidence[0].ms,1200)
  assert.equal(s.evidence.length,24)
  assert.equal(s.collaboration.surveys,1)
  assert.equal(s.collaboration.changes,1)
  assert.equal(s.collaboration.markers,1)
  assert.equal(s.versions[0].shortages,34)
  assert.doesNotMatch(JSON.stringify(s),/private-comment|local-note|99999/)
  const single=await svc.summary({id:started,question:'电火花'})
  assert.equal(single.evidence[0].kind,'match')
  assert.equal(single.totals.runs,1)
  assert.equal(single.players[0].blocked,2)
  assert.match(single.answer,/电火花/)
  const empty=await svc.summary({date:'2026-12-31'})
  assert.match(empty.answer,/暂无/)
  assert.equal(empty.collaboration.surveys,0)
})

test('Midnight job generates both reports and a checked backup once, including restart catch-up',async t=>{
  const {svc,options,seed,backupFolder}=await fixture(t)
  await seed(started)
  const stop=svc.schedule()
  await stop.ready;stop()
  const next=createAnalytics(options)
  const stopAgain=next.schedule()
  await stopAgain.ready;stopAgain()
  const snapshots=await fs.readdir(path.join(backupFolder,'snapshots'))
  assert.equal(snapshots.length,1)
  assert.equal((await svc.listReports()).reports.length,2)
  const d=await svc.daily({})
  assert.equal(d.date,'2027-01-01')
  assert.equal(d.summary.totals.runs,1)
  assert.match(d.markdown,/首领/)
  assert.equal((await svc.daily({source:'test'})).summary.totals.runs,0)
  await assert.rejects(svc.daily({date:'../no'}),{status:400})
})

test('Backups keep completed line prefixes, verify before restore, never export credentials or overwrite existing files',async t=>{
  const {svc,seed,team,folder,home,base,backupFolder}=await fixture(t)
  const content=await seed(started)
  await fs.appendFile(path.join(folder,started+'.ndjson'),'{"incomplete":')
  await fs.writeFile(path.join(home,'accounts.json'),'private')
  await fs.writeFile(path.join(home,'bootstrap.txt'),'private')
  await fs.writeFile(path.join(home,'history-live.ndjson'),'{"version":1}\n{"version":2}\n')
  const a=await svc.backup()
  assert.equal(a.files,5)
  const restored=path.join(base,'restored')
  assert.deepEqual(await verifyBackup(backupFolder,a.id),a)
  await verifyBackup(backupFolder,a.id,restored)
  assert.equal(await fs.readFile(path.join(restored,'records',started+'.ndjson'),'utf8'),content)
  assert.deepEqual(JSON.parse(await fs.readFile(path.join(restored,'team-live.json'),'utf8')),team.live)
  assert.equal(await fs.readFile(path.join(restored,'history-live.ndjson'),'utf8'),'{"version":1}\n')
  assert.deepEqual((await fs.readdir(restored)).sort(),['history-live.ndjson','records','team-live.json','team-sim.json','team-test.json'])
  await assert.rejects(verifyBackup(backupFolder,a.id,restored),{code:'EEXIST'})
  const objects=path.join(backupFolder,'objects')
  const names=await fs.readdir(objects)
  await svc.backup()
  assert.deepEqual(await fs.readdir(objects),names)
  await fs.writeFile(path.join(objects,names[0]),'broken')
  await assert.rejects(verifyBackup(backupFolder,a.id))
  await assert.rejects(verifyBackup(backupFolder,'../'))
})
