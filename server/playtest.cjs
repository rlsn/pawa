'use strict'
// Optional private write-only sink for an active room socket. Only the
// authenticated dashboard can read derived statistics from these files.
const fs = require('node:fs'), path = require('node:path')
const lengths = {1:14,2:6,3:8,4:7,5:3,6:7,7:5,8:6,9:3,10:6,11:4,12:6,13:8}
const valid = n => Number.isSafeInteger(n) && n >= -1 && n <= 2 ** 48
const numbers = (a,n) => Array.isArray(a) && a.length === n && a.every(valid)
function event(row,age) {
  if (!Array.isArray(row) || !Number.isInteger(row[0]) || !valid(row[1]) || row[1]<0 || row[1]>age) return false
  if (lengths[row[0]]!==row.length && !(row[0]===4&&row.length===5) && !(row[0]===8&&row.length===5)) return false
  return row.every((value,i)=>{
    if(row[0]===2 && i>=4) return Array.isArray(value) && value.length<=96 && value.every(a=>numbers(a,2))
    if(row[0]===3 && i===4 || row[0]===13 && i===6) return Array.isArray(value) && value.length<=24 && value.every(valid)
    if(row[0]===4 && i===2) return Array.isArray(value) && value.length<=16 && value.every(a=>numbers(a,5))
    return valid(value)
  })
}
function validBatch(j){
  return j && valid(j.seq) && j.seq>0 && valid(j.rev) && j.rev>0 && valid(j.age) && j.age>=0 && j.age<86400000 &&
    valid(j.size) && j.size>=0 && j.size<4096 && valid(j.lost) && j.lost>=0 && Array.isArray(j.events) && j.events.length<=96 && j.events.every(e=>event(e,j.age))
}
function recorder(dir,root) {
  const folder=path.resolve(dir)
  const rel=path.relative(root,folder)
  if (rel!=='..' && !rel.startsWith('..'+path.sep) && !path.isAbsolute(rel)) throw Error('Keep PAWA_LAB_DIR outside the public game directory')
  fs.mkdirSync(folder,{recursive:true,mode:0o700})
  const streams=new Map()
  const release = s=>{if(s){s.stream.end();streams.delete(s.id)}}
  let stamp=0,blocked=false,checking=false,nextCheck=0,windowAt=0,opens=0
  // Leave space for the OS, scores and daily counts. Never prune recordings
  // or block the game loop to check capacity. Skip samples during pressure.
  function capacity(){
    const now=Date.now()
    if(!checking&&now>=nextCheck&&fs.statfs){
      checking=true
      fs.statfs(folder,(err,stats)=>{
        checking=false
        nextCheck=Date.now()+5000
        const pause=!!err||stats.bavail*stats.bsize<512*1024*1024
        if(pause!==blocked)console.warn(pause?'Playtest recording paused: check free space':'Playtest recording resumed')
        blocked=pause
      })
    }
    return !blocked
  }
  function open(room, now) {
    if(streams.size>=64)return
    if(now-windowAt>=60000){windowAt=now;opens=0}
    if(opens>=180)return
    opens++
    const id=stamp=Math.max(stamp+1,now)
    const stream=fs.createWriteStream(path.join(folder,id+'.ndjson'),{flags:'wx',mode:0o600})
    const s={id,stream,start:now,world:room.world,size:0,failed:false,seats:new Map()}
    stream.on('error',err=>{s.failed=true;console.warn('Cannot write playtest samples',err.code)})
    const version=String(room.v||'').match(/^\d+(\.\d+){0,3}$/)?.[0]||'dev'
    stream.write(JSON.stringify({id,start:now,test:room.test,version,asc:room.asc,format:3})+'\n')
    streams.set(id,s)
    room.labSession=s
    return s
  }
  function record(room,me,j,now){
    if(!validBatch(j)||j.seq<=(me.labSeq||0)||j.rev<(me.rev||0)||!capacity())return
    if(j.rev!==me.rev && j.age>now-room.born+5000)return
    if(me.labEnd && j.rev<=me.labEnd)return
    if (!me.labSince || now-me.labSince>=1000){me.labSince=now;me.labCount=0}
    if (++me.labCount>6)return
    let s=room.labSession
    // A reused socket seat or a resumed capture starts a new observation segment.
    // Never attribute the new occupant's feedback to the previous occupant.
    const prior=s?.seats.get(me.id)
    if(s&&(s.world!==room.world || prior&&(prior.conn!==me.labToken || prior.rev!==j.rev))){
      release(s);room.labSession=s=null
    }
    if(!s)s=open(room,now)
    if(!s||s.failed||s.size>32*1024*1024||s.stream.writableLength>512*1024)return
    const continued=me.sid && me.sid!==s.id && me.rev===j.rev
    if(!me.labSeq||j.rev!==me.rev||me.sid!==s.id){
      me.zero=now-j.age
      me.cut=continued?Math.max(0,s.start-me.zero):0
      me.base=continued?me.lastSnap:null
      me.seqBase=continued?me.labSeq:j.seq-1
      if(!continued){me.lastSnap=null;me.lastGear=null}
      me.rev=j.rev;me.sid=s.id
    }
    if(j.age>now-me.zero+5000)return
    me.labToken??=Symbol()
    s.seats.set(me.id,{conn:me.labToken,rev:j.rev})
    // A peer already in the room keeps its own clock across another seat's
    // reconnect. Rebase that peer's cumulative counters to this segment.
    const events=[]
    if(continued && me.lastGear && j.events.length<96)events.push([2,0,...me.lastGear.slice(2)])
    for(const raw of j.events){
      if(raw[0]===1)me.lastSnap=raw
      if(raw[0]===2)me.lastGear=raw
      if(raw[1]<me.cut)continue
      const e=raw.slice()
      e[1]-=me.cut
      if(e[0]===1&&me.base)for(let i=7;i<e.length;i++)e[i]=Math.max(0,e[i]-me.base[i])
      if(e[0]===4&&me.cut)e[2]=e[2].filter(a=>a[0]>=me.cut).map(a=>[a[0]-me.cut,...a.slice(1)])
      events.push(e)
    }
    const row=JSON.stringify({seat:me.id,host:me.id===room.host,join:me.zero+me.cut-s.start,received:now-s.start,age:j.age-me.cut,seq:j.seq-me.seqBase,lost:j.lost,size:j.size,end:j.end===true,events})+'\n'
    me.labSeq=j.seq
    if(j.end===true)me.labEnd=j.rev
    s.size+=Buffer.byteLength(row)
    s.stream.write(row)
  }
  function close(room){
    release(room.labSession)
    room.labSession=null
  }
  return {record,close,finish:()=>Promise.all([...streams.values()].map(s=>new Promise(resolve=>{
    if(s.stream.destroyed)return resolve()
    s.stream.once('close',resolve);release(s)
  })))}
}
module.exports={recorder,validBatch}
