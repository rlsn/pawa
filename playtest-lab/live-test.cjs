'use strict'
const { test } = require('node:test')
const assert = require('node:assert/strict')
const { mkdtemp, writeFile, unlink, rmdir } = require('node:fs/promises')
const path = require('node:path')
const os = require('node:os')
const { fold,loadRuns } = require('./live.cjs')
const { catalog } = require('./registry.cjs')
const h={id:1000,start:1000,test:true,version:catalog.version,asc:0,format:3}
const sample=(ms,coins=100,damage=0,casts=0)=>[1,ms,90,100,80,coins,0,damage,0,casts,0,casts,casts,0]
const initial=[2,0,100,80,[[0,-1]],[[10,-1]]]
const batch=(seat,age,seq,events,flags={})=>({seat,host:seat===17,join:0,received:age,age,seq,lost:0,
  size:catalog.cards.length,end:false,events,...flags})
const start=seat=>batch(seat,0,1,[initial,sample(0)])
const render=(head,...rows)=>[head,...rows].map(x=>JSON.stringify(x)).join('\n')+'\n'

test('Real seating, attribution, drops, payments, failures, notes, boss shares and end state',()=>{
  const r=fold(h,[
    start(17),start(80),
    batch(17,5000,2,[[8,100,55,45,1],[10,1040,4,45,55,2],[7,1900,4,45,-1],
      [8,2010,55,45,0],[11,2500,4,46],[9,3999,2],[3,5000,0,0,[0],1,9999,3],
      [3,5000,1,1,[],0,0,4],sample(5000,45,70,1)]),
    batch(80,5000,2,[[7,2550,4,46,-1],[2,3000,100,80,[[0,-1],[4,-1]],[[10,-1]]],
      [4,3600,[[2100,70,120,1,0],[3100,40,150,2,1]],3,1],[5,4200,17],sample(5000)]),
    batch(17,9000,3,[[12,6000,0,17,70,3],[6,6100,0,1,100,0,5],sample(9000,58,70,1)],{end:true}),
    batch(80,9400,3,[[12,6200,0,80,30,5],sample(9400,100,30,1)],{end:true})
  ])
  assert.equal(r.capture.ended,true)
  assert.equal(r.capture.partial,false)
  assert.equal(r.capture.observedSeconds,18.4)
  assert.equal(r.minutes,1)
  assert.equal(r.capture.warnings,0)
  assert.equal(r.capabilities.chains,false)
  const [a,b]=r.players
  assert.deepEqual(r.players.map(x=>[x.id,x.seat,x.name]),[[0,17,'席位 1'],[1,80,'席位 2']])
  assert.equal(a.formed,1)
  assert.equal(b.formed,null)
  assert.equal(a.damage,70)
  assert.equal(a.steps[1].damage,70)
  assert.equal(a.estimates[0].estimate,9999)
  assert.equal(a.estimates[0].damage,null)
  assert.equal(a.estimates[0].hits,2)
  assert.equal(a.chains.length,0)
  assert.equal(a.attempts[1].opportunities,4)
  assert.equal(a.attempts[1].reason,'等待或缺蓝')
  assert.equal(a.loot[0].cast,1)
  assert.equal(a.loot[0].active,null)
  assert.equal(a.spent,55)
  assert.equal(a.income,13)
  assert.equal(a.coins,58)
  assert.deepEqual(a.ledger.map(x=>x.kind),['扭蛋','余额不足','余额变动'])
  assert.equal(a.loot.length,3)
  assert.equal(a.loot[2].source,'扭蛋')
  assert.equal(a.loot[2].uid,b.loot[2].uid)
  assert.equal(b.loot[2].equip,1)
  assert.equal(b.minutes[1].leftIds[1],b.loot[2].uid)
  assert.deepEqual(r.team.map(x=>[x.type,x.from,x.to]),[['赠物',0,1],['救援',0,1]])
  assert.equal(b.deaths[0].last[1].hits,1)
  assert.equal(b.deaths[0].last[1].hit,null)
  assert.equal(r.bosses[0].damage,null)
  assert.deepEqual(r.bosses[0].shares.map(x=>[x.pid,x.damage,x.seconds]),[[0,70,3],[1,30,5]])
})
test('Malformed input, missing batches, catalog mismatch, incomplete windows and a late join',()=>{
  const rows=[start(17),batch(17,315000,3,[sample(315000,0,4,1)],{lost:7}),
    batch(42,0,1,[initial,sample(0)],{join:311000,received:311000,size:1}),
    batch(42,8000,2,[[12,100,0,17,100,5],sample(8000)],{join:311000,received:319000,size:1})]
  const r=fold(render(h,...rows)+'{"broken":',undefined,h.start+320000)
  assert.equal(r.capture.active,true)
  assert.equal(r.capture.missing,1)
  assert.equal(r.capture.lost,7)
  assert.equal(r.capture.partial,true)
  assert.equal(r.capture.catalogMatch,false)
  assert.equal(r.capture.warnings,2)
  assert.equal(r.capture.observedSeconds,8)
  assert.equal(r.capture.expectedSeconds,323)
  assert.equal(r.minutes,6)
  assert.equal(r.players[0].minutes[4].observed,false)
  assert.equal(r.players[0].minutes[6].observed,false)
  assert.equal(r.players[1].minutes[5].observed,false)
  assert.equal(r.players[1].minutes[6].observed,true)
  assert.equal(r.players[1].steps[2].left[0],'未知模块 #0')
  assert.deepEqual(r.players[1].steps.map(x=>x.t),[0,5,6])
  assert.equal(r.players[1].bossShares.length,0)
  assert.equal(fold(h,[batch(1,0,1,[[9,99,1]])]),null)
  assert.equal(fold({...h,version:'<script>'},rows),null)
})
test('Uncertain boss pairings remain unassigned and non-host results are excluded',()=>{
  const r=fold(h,[start(17),start(80),
    batch(80,7000,2,[[12,2000,0,80,8,1],[6,6000,1,1,5,0,1]]),
    batch(17,8000,2,[[6,1000,0,0,8,8,1],[6,7000,0,1,8,0,1]])])
  assert.equal(r.bosses.length,2)
  assert.equal(r.players[1].bossShares[0].matched,false)
  assert.equal(r.bosses[0].shares.length,0)
  assert.equal(r.capture.warnings,1)
})
test('Catalogs need a matching layout and release, with dev builds allowed',()=>{
  const rows=[start(17),batch(17,1000,2,[
    [3,100,0,0,[0],1,12,2],[6,250,0,1,8,0,1],sample(1000)
  ])]
  const old=fold({...h,version:'99.99.99'},rows)
  assert.equal(old.capture.catalogMatch,false)
  assert.equal(old.players[0].minutes[0].zone,'未知区域')
  assert.equal(old.players[0].loot[0].name,'未知模块 #0')
  assert.equal(old.players[0].attempts[0].names[0],'未知模块 #0')
  assert.equal(old.bosses[0].name,'未知首领')
  assert.equal(old.capabilities.loot,false)
  const dev=fold({...h,version:'dev'},rows)
  assert.equal(dev.capture.catalogMatch,true)
  assert.equal(dev.players[0].loot[0].name,catalog.cards[0][1])
  assert.equal(dev.bosses[0].name,catalog.bosses[0][1])
})
test('Spending categories, waiting polls, cast blockers and causes of death',()=>{
  const s=sample(5000,10,7,1)
  s[13]=2
  const rows=[start(17),batch(17,5000,2,[
    [8,100,150,100,0,2],[8,150,150,100,0,1],[8,180,30,70,1,1],
    [8,220,30,40,1,2],[10,1250,4,95,30,2],[8,1500,10,30,1,3],
    [8,1520,10,20,1,4],[8,1540,10,10,1,5],[8,1800,100,10,0,0],
    [13,1900,0,1,80,60,[],20],[13,2100,0,2,110,80,[0],2],
    [13,2300,1,3,90,80,[10],1],[3,2500,0,1,[0],0,0,2],[3,2500,1,0,[10],1,9,2],
    [4,2700,[],0,0,1,-1],[4,3600,[],0,0,-1,0],[4,4300,[],0,0,-1,-1],s
  ],{end:true})]
  const r=fold(h,rows)
  assert.equal(r.capture.warnings,0)
  const [p]=r.players
  assert.deepEqual(p.ledger.map(x=>x.kind),['余额不足','余额不足','扭蛋','商店','饮料','刷新','开箱','余额不足'])
  assert.deepEqual(p.ledger.map(x=>x.purpose),['商店','扭蛋','扭蛋','商店','饮料','刷新','开箱','未知'])
  assert.equal(p.spent,90)
  assert.equal(p.attempts.length,2)
  assert.deepEqual(p.attempts[0].uids,[])
  assert.deepEqual(p.attempts[0].skipped,[p.loot[0].uid])
  assert.deepEqual(p.attempts[0].reasons,['预算跳过'])
  assert.equal(p.attempts[0].reason,'预算跳过')
  assert.equal(p.loot[0].cast,null)
  assert.deepEqual(p.attempts[1].skipped,[])
  assert.equal(p.attempts.reduce((n,a)=>n+a.opportunities,0),3)
  assert.equal(p.minutes[1].blocked,2)
  assert.equal(p.minutes[1].casts,1)
  assert.deepEqual(p.blockers.map(x=>[x.status,x.count]),[[1,20],[2,2],[3,1]])
  assert.deepEqual(p.blockers[1],{t:1,ms:2100,hand:'左手',status:2,needed:110,mana:80,names:[catalog.cards[0][1]],count:2})
  assert.deepEqual(p.deaths.map(d=>d.enemy),[catalog.enemies[1][1],catalog.bosses[0][1],'未知'])
  const other=fold({...h,version:'99.99.99'},rows).players[0]
  assert.equal(other.blockers[1].names[0],'未知模块 #0')
  assert.deepEqual(other.deaths.map(d=>d.enemy),['未知','未知','未知'])
})
test('Numeric files only, bounded results, separated sources and malformed record warnings',async t=>{
  const folder=await mkdtemp(path.join(os.tmpdir(),'pawa-live-'))
  const files=[]
  t.after(async()=>{for(const file of files)await unlink(file);await rmdir(folder)})
  async function add(name,body){
    const file=path.join(folder,name)
    await writeFile(file,body)
    files.push(file)
  }
  for(let i=101;i<=134;i++)await add(i+'.ndjson',render({...h,id:i,test:i!==101},start(17)))
  await add('x.ndjson',render(h,start(17)))
  await add('500.ndjson','bad header')
  await add('501.ndjson',render(h,start(17)))
  const a=await loadRuns(folder,'test'),b=await loadRuns(folder,'live')
  assert.equal(a.runs.length,32)
  assert.equal(a.total,33)
  assert.equal(a.warnings,2)
  assert.equal(a.runs[0].id,134)
  assert.equal(a.runs.at(-1).id,103)
  assert.deepEqual(b.runs.map(r=>r.id),[101])
  assert.equal(b.total,1)
  await assert.rejects(loadRuns(folder,'invalid'))
})
