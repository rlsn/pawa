'use strict'
const {test}=require('node:test')
const assert=require('node:assert/strict')
const fs=require('node:fs/promises'),os=require('node:os'),path=require('node:path')
const {validBatch,recorder}=require('./playtest.cjs')
const {loadRuns}=require('../playtest-lab/live.cjs')
const {catalog}=require('../playtest-lab/registry.cjs')
const packet=(seq,age,events,rev=1,end=false)=>({seq,age,rev,events,size:catalog.cards.length,lost:0,end})
const snap=(age,dmg)=>[1,age,97,75,80,0,1,dmg,0,0,0,0,0,0]
const begin=[[2,0,80,90,[[0,-1]],[[10,-1]]],snap(0,0)]
test('Reject untyped data, invalid arrays, oversized payloads and unsafe storage',()=>{
 assert(!validBatch(packet(1,1,[[9,0,'private']])))
 assert(!validBatch(packet(1,1,[[13,0,0,1,1,1,Array(25).fill(1),0]])))
 assert(!validBatch(packet(1,1,[[9,5,1]])))
 assert(!validBatch(packet(1,1,Array(97).fill([9,0,1]))))
 assert.throws(()=>recorder(path.resolve('build/web/records'),path.resolve('build/web')))
})
test('Anonymous recordings, duplicate suppression, final frames, rejoining, consent and world changes',async t=>{
 const folder=await fs.mkdtemp(path.join(os.tmpdir(),'pawa-sink-'))
 const sink=recorder(folder,path.resolve('build/web'))
 t.after(async()=>{
   await sink.finish()
   for(const file of await fs.readdir(folder))await fs.unlink(path.join(folder,file))
   await fs.rmdir(folder)
 })
 const room={v:catalog.version,born:900,test:false,asc:1,world:'do-not-collect',host:1}
 const a={id:1,name:'private-name'},b={id:2}
 sink.record(room,a,{...packet(1,0,begin),note:'do-not-collect'},1000)
 sink.record(room,a,packet(1,1,[[9,1,1]]),1001)
 sink.record(room,b,packet(1,0,begin),1000)
 sink.record(room,b,packet(2,5000,[snap(5000,5)]),6000)
 sink.record(room,a,packet(2,5000,[[9,5000,0]],1,true),6000)
 sink.record(room,a,packet(3,5100,[[9,5100,1]],1,true),6100)
 sink.record(room,a,packet(3,0,begin,2),9000)
 sink.record(room,b,packet(3,10000,[snap(10000,9)]),11000)
 sink.record(room,a,packet(4,5000,[snap(5000,0)],2,true),14000)
 sink.record(room,{id:1},packet(1,0,begin),15000)
 room.world='new-world'
 sink.record(room,b,packet(4,0,begin,2),16000)
 await sink.finish()
 const {runs,warnings}=await loadRuns(folder,'live')
 assert.equal(runs.length,4)
 assert.equal(warnings,0)
 assert.equal(runs[3].players[0].notes.length,1)
 assert.equal(runs[2].players[1].damage,4)
 assert.equal(runs[2].players[1].minutes.at(-1).left[0],'电火花')
 assert.equal((await loadRuns(folder,'test')).runs.length,0)
 for(const f of await fs.readdir(folder))assert.doesNotMatch(await fs.readFile(path.join(folder,f),'utf8'),/private-name|do-not-collect|new-world/)
})
