'use strict'
// Read the private, numeric relay log. Never expose a path, socket ID, or a raw
// client field through the report. Times are relative to the first room clock.
const fs = require('node:fs/promises')
const path = require('node:path')
const { validBatch } = require('../server/playtest.cjs')
const { catalog } = require('./registry.cjs')
const MAX_FILE = 33 * 1024 * 1024, DAY = 86400000
const grades = ['普通','优秀','稀有','史诗','传说']
const purposes = ['未知','扭蛋','商店','饮料','刷新','开箱']
const cards = catalog.cards.map(([key,name,type,grade,cost,uses]) => ({
  key, name:key==='plot'?name+' · plot':name, shot:type<2, rarity:grades[grade]||'特殊',cost,uses:uses<0?null:uses
}))
const valid = n => Number.isSafeInteger(n) && n>=0
const sum = (arr,k) => arr.reduce((n,x)=>n+(x[k]||0),0)
const seconds = ms => Math.round(ms/100)/10
const at = ms => Math.ceil(ms/60000)
const ratio = (a,b) => b>0 && a!=null ? Math.round(100*a/b) : null
const parse = line => { try {return JSON.parse(line)} catch {return null} }
const header = h => h && h.format===3 && typeof h.test==='boolean' && valid(h.id) &&
  valid(h.start) && h.start<8e15 && valid(h.asc) && typeof h.version==='string' &&
  /^(?:dev|\d{1,8}(?:\.\d{1,8}){0,3})$/.test(h.version)
const metrics = ['damage','kills','casts','hits','fight','engaged','blocked']
function point(t) {
  return {t,observed:false,seconds:0,dps:null,paper:null,mana:null,hp:null,coins:null,zone:'未记录',battleZone:'未记录',
    boss:'',level:null,missed:null,idle:null,enemies:null,leftBudget:null,rightBudget:null,leftMana:null,rightMana:null,
    left:[],right:[],leftIds:[],rightIds:[],core:'未记录',...Object.fromEntries(metrics.map(k=>[k,null]))}
}
function player(id,seat,n) {
  return {id,seat,name:'席位 '+(id+1),build:'未评价',buildTies:[],selfBuild:'',intent:'',starters:[],formed:null,
    formedStatus:'未评价',damage:null,kills:null,income:null,spent:null,coins:null,steps:[],
    minutes:Array.from({length:n+1},(_,t)=>point(t)),loot:[],choices:[],ledger:[],deaths:[],notes:[],
    chains:[],attempts:[],blockers:[],estimates:[],bossShares:[],capture:{}}
}
function capture(groups,now) {
  const ended=groups.every(x=>x.end), lastAt=Math.max(...groups.map(g=>g.lastAt))
  const c={batches:sum(groups,'batches'),events:sum(groups,'events'),missing:sum(groups,'missing'),
    lost:sum(groups,'lost'),warnings:sum(groups,'warnings'),ended,lastAt,
    active:!ended && now-lastAt<=30000 && now-lastAt>=-5000, catalogMatch:groups.every(g=>g.catalogMatch),
    observedSeconds:seconds(sum(groups,'observed')), expectedSeconds:seconds(sum(groups,'age'))}
  c.partial=!!(c.missing || c.lost || c.warnings || !c.catalogMatch || groups.some(g=>g.gap||!g.sample))
  return c
}
function groupLogs(h,rows) {
  const seats=new Map(), events=[]
  let warnings=0, start=0, end=0, slots=0
  for(let row of rows) {
    if(typeof row==='string') {
      if(!row.trim())continue
      row=row.length<65536?parse(row):null
    }
    if(!row || !valid(row.seat) || !Number.isSafeInteger(row.join) || Math.abs(row.join)>=DAY ||
       !valid(row.received) || row.received>2*DAY || !valid(row.lost) || !valid(row.size) ||
       !validBatch({...row,rev:1}) || row.join+row.age>row.received+5000 ||
       typeof row.end!=='boolean' || typeof row.host!=='boolean') {warnings++;continue}
    const {seat,join,age,host,seq,received}=row
    if(!seats.has(seat)){
      if(seats.size>=6){warnings++;continue}
      seats.set(seat,{seat,join,age:0,seq:0,batches:0,events:0,missing:0,lost:0,warnings:0,
        observed:0,end:false,catalogMatch:['dev',catalog.version,'0.23.1','0.23.2','0.24.0'].includes(h.version),host:false})
    }
    const g=seats.get(seat)
    if(seq<=g.seq || age<g.age || g.end || join!==g.join){g.warnings++;continue}
    // A new world can continue the previous world's sequence number. Its
    // first frame and subsequent sequence gaps are the reliable boundaries.
    if(g.seq || age>5000)g.missing+=seq-g.seq-1
    g.age=age;g.seq=seq;g.end=row.end;g.host ||= host
    g.batches++;g.lost=Math.max(g.lost,row.lost);g.lastAt=h.start+received
    g.catalogMatch &&= row.size===cards.length
    start=Math.min(start,join);end=Math.max(end,join+age)
    for(const e of row.events){
      if(e[0]===2)slots+=e[4].length+e[5].length
      if(events.length>=150000 || slots>500000 || end-start>DAY)throw Error('Run exceeds processing limit')
      events.push({ms:join+e[1],g,e,host});g.events++
    }
  }
  const groups=[...seats.values()].sort((a,b)=>a.seat-b.seat)
  events.sort((a,b)=>a.ms-b.ms)
  return {groups,events,warnings,start,duration:end-start}
}
const def=(g,i)=>g.catalogMatch&&cards[i] || {name:'未知模块 #'+i,rarity:'未知',uses:null,cost:null}
function item(g,i,s,source,uid,left=null) {
  const {name,rarity,uses}=def(g,i)
  const x={name,index:i,uid:uid||s.uid(),t:s.t,ms:s.ms,source,rarity,cost:null,level:null,offers:[],
    uses,leftUses:left<0?null:left,empty:left===0?s.t:null,equip:null,removed:null,active:null,cast:null,
    budget:null,mana:null,hand:'',sent:null,giftTo:null,giftFrom:null,issue:'',fixed:null,hint:null,
    reason:'未记录原因',inferred:true}
  g.p.loot.push(x)
  if(!g.inventory.has(i))g.inventory.set(i,new Set())
  g.inventory.get(i).add(x)
  if(source!=='初始'){
    const choice={name,uid:x.uid,t:s.t,options:[],reason:x.reason,decision:'未记录',before:g.gear?.core||'未记录',
      mana:null,budget:null,hand:''}
    g.p.choices.push(choice);g.choices.set(x,choice)
  }
  return x
}
function gear(g,e,s) {
  const [,time,leftBudget,rightBudget,left,right]=e, initial=!g.gear && time<1000
  const old=g.hands.flat(),used=new Set()
  const state={leftBudget,rightBudget,core:'未记录'}
  const hands=[left,right].map((rows,h)=>{
    const label=h?'right':'left',hand=h?'右手':'左手',budget=h?rightBudget:leftBudget
    const next=rows.map(([i,left],k)=>{
      let x=g.hands[h][k]
      if(!x || x.index!==i || used.has(x) || x.sent!=null || x.dropped){
        x=null
        for(const a of g.inventory.get(i)||[])if(!used.has(a)){x=a;break}
      }
      if(!x)x=item(g,i,s,initial?'初始':'装备快照',null,left)
      used.add(x)
      if(x.equip==null){
        Object.assign(x,{hand,budget,equip:s.t})
        const choice=g.choices.get(x)
        if(choice)Object.assign(choice,{decision:'装入',hand,budget})
      }
      x.leftUses=left<0?null:left
      if(left===0)x.empty??=s.t
      if(!h && state.core==='未记录' && def(g,i).shot)state.core=x.name
      return x
    })
    state[label]=next.map(x=>x.name)
    state[label+'Ids']=next.map(x=>x.uid)
    return next
  })
  for(const x of old)if(!used.has(x))x.removed??=s.t
  g.hands=hands;g.gear=state
}
function balance(g,gold,s){
  if(g.p.coins!=null && g.p.coins!==gold) {
    const delta=gold-g.p.coins
    g.p.ledger.push({...s,kind:'余额变动',delta,balance:gold,price:0,info:'两次记录间净变化，来源未记录'})
    if(delta>0)g.p.income+=delta
  }
  if(g.p.coins==null){g.p.opening=gold;g.p.income=0;g.p.spent??=0}
  g.p.coins=gold
}
function sample(g,e,s) {
  const [,,hp,leftMana,rightMana,coins,area,...values]=e
  if(hp>100||hp<0||coins<0||values.some(v=>v<0)){g.warnings++;return}
  const prev=g.sample, m=g.p.minutes[s.t], gap=s.ms-(prev?.ms??s.ms)
  const zone=g.catalogMatch&&catalog.regions[area]||'未知区域'
  balance(g,coins,s)
  Object.assign(m,g.gear,{hp,leftMana,rightMana,coins,zone,battleZone:zone,
    mana:ratio(leftMana+rightMana,g.gear?.leftBudget+g.gear?.rightBudget)})
  if(!prev && e[1]>12000)g.gap=m.incomplete=true
  if(gap>12000 || values.some((v,i)=>v<(prev?.values[i]??0)))g.gap=m.incomplete=true
  else if(prev){
    // Count actual covered time; never fill long silent gaps by interpolation.
    g.observed+=gap
    for(let i=at(prev.ms+1);i<=s.t;i++){
      const a=g.p.minutes[i]
      a.seconds+=(Math.min(i*60000,s.ms)-Math.max((i-1)*60000,prev.ms))/1000
    }
  }
  if(!m.observed)m.observed=true
  metrics.forEach((key,i)=>{
    const d=values[i]-(prev?.values[i]??0)
    if(d>=0)m[key]+=d
  })
  g.p.damage=values[0];g.p.kills=values[1]
  g.sample={...s,values,zone}
}
function attempt(g,e,s,r) {
  const [,,h,code,ids,count,estimate,n]=e
  if(h<0||h>1||code<0||code>4||[count,estimate,n].some(x=>x<0)){g.warnings++;return}
  const hand=h?'右手':'左手', budget=h?g.gear?.rightBudget:g.gear?.leftBudget
  const names=ids.map(i=>def(g,i).name),uids=[],hits=code?null:Math.max(0,n-count)
  const overBudget=code===1&&ids.length>0
  for(const i of ids) {
    const a=g.hands[h].filter(x=>x.index===i)
    if(a.length!==1)continue
    uids.push(a[0].uid)
    if(count&&!code)a[0].cast??=s.t
  }
  const reason=overBudget?'预算跳过':['已施放','等待或缺蓝','次数用尽','未能施放','其他受阻'][code]
  const id=[r.id,g.p.id,'a',g.p.attempts.length].join('-')
  g.p.attempts.push({...s,id,hand,budget:budget??null,mana:null,spent:null,opportunities:code?n:count,
    count,uids:overBudget?[]:uids,names,skipped:overBudget?uids:[],
    reasons:overBudget?uids.map(()=>reason):code?[reason]:[],reason,hit:hits?true:null,hits,estimate})
  // The client reports projectile contacts, including possible overkill.
  // Keep these accessible but outside p.chains and effective damage totals.
  if(hits)g.p.estimates.push({...s,id,hand,names,uids,count,hits,estimate,estimated:true,damage:null,bonus:null})
}
function death(g,e,s,r) {
  const budget=g.gear?.leftBudget+g.gear?.rightBudget
  const history=e[2].filter(v=>v[0]<=e[1])
  const last=history.map(([ms,hp,mana,hits,casts],i)=>{
    const prev=history[i-1]
    return {sec:seconds(ms-e[1]),hp,mana:ratio(mana,budget),hit:null,hits:prev?hits-prev[3]:null,
      casts:prev?casts-prev[4]:null,action:!prev?'采样':casts>prev[4]?'施放':hits>prev[3]?'受击':'未记录动作'}
  })
  const id=[r.id,g.p.id,'d',g.p.deaths.length].join('-')
  const enemy=g.catalogMatch&&(catalog.enemies?.[e[5]]?.[1]||catalog.bosses[e[6]]?.[1])||'未知'
  g.p.deaths.push({...s,id,enemy,reason:'未记录',zone:g.sample?.zone||'未记录',last,hits:e[3],casts:e[4]})
}
function processEvents(r,logs) {
  const {events,groups,start}=logs
  const drops=new Map(), challenges=new Map()
  let counter=0
  const uid=()=>'S'+r.id+'-'+String(++counter).padStart(3,'0')
  for(const entry of events) {
    const {g,e,host}=entry, {p}=g
    const ms=entry.ms-start,s={ms,t:at(ms)},[code,,a,b,c,d,f]=e
    const create=(source,id,uses)=>item(g,a,{...s,uid},source,id,uses)
    const key=b+'-'+a
    switch(code) {
      case 1: sample(g,e,s);break
      case 2: gear(g,e,{...s,uid});break
      case 3: attempt(g,e,s,r);break
      case 4: death(g,e,s,r);break
      case 5: {
        const from=groups.find(v=>v.seat===a)?.p.id
        if(from!=null && from!==p.id)r.team.push({...s,type:'救援',from,to:p.id,bonus:0})
        else g.warnings++
        break
      }
      case 6: {
        if(!host || ![0,1].includes(b) || c<=0 || d<0 || f<0){g.warnings++;break}
        const name=g.catalogMatch&&catalog.bosses[a]?.[1]||'未知首领'
        const start=Math.max(0,Math.floor((ms-f*1000)/60000))
        const boss={...s,start,name,zone:g.sample?.zone||'未记录',level:null,seconds:f,win:!!b,
          remain:ratio(d,c),reason:b?'击破':'未击破',alive:null,hp:c,endHp:d,bonusApplied:null,damage:null,shares:[]}
        r.bosses.push(boss)
        if(!challenges.has(a))challenges.set(a,[])
        challenges.get(a).push(boss)
        break
      }
      case 7: {
        const drop=drops.get(key)
        drops.delete(key)
        if(!drop){create('拾取',null,c);break}
        const {x,owner}=drop
        if(owner===g){
          x.picked=s.t;x.leftUses=c<0?null:c;x.dropped=false
          g.inventory.get(a).add(x)
        }else{
          const y=create('赠送',x.uid,c)
          x.sent=s.t;x.giftTo=p.id;y.giftFrom=owner.p.id
          const choice=owner.choices.get(x)
          if(choice && !x.hand)choice.decision='转赠'
          r.team.push({...s,type:'赠物',from:owner.p.id,to:p.id,bonus:0,uid:x.uid,mod:x.name})
        }
        break
      }
      case 8: {
        if(a<0||b<0||![0,1].includes(c)){g.warnings++;break}
        balance(g,b+(c?a:0),s)
        const kindCode=purposes[d]?d:0,purpose=purposes[kindCode]
        const line={...s,kind:c?(kindCode?purpose:'消费'):'余额不足',kindCode,purpose,
          delta:c?-a:0,balance:b,price:a,info:kindCode?purpose+(c?'支付':'余额不足'):'用途未记录'}
        p.ledger.push(line)
        if(c){
          p.spent+=a
          // Only the old log lacks a spending category. An explicit shop,
          // drink or refresh must never become a draw just because prices match.
          if(d===undefined||d===1)g.payment=line
        }
        p.coins=b
        break
      }
      case 9: {
        const mark=['爽点','挫败','成型','配合','想换却没换','发现新组合'][a]
        if(!mark){g.warnings++;break}
        p.notes.push({...s,type:['爽点','挫败','成型','配合','挫败','发现'][a],text:mark,source:'即时',intent:mark})
        if(a===2){p.formed??=s.t;p.formedStatus='已成型'}
        break
      }
      case 10: {
        const x=create('扭蛋')
        x.level=d;x.cost=c;x.dropped=true
        g.inventory.get(a).delete(x)
        drops.set(key,{x,owner:g})
        if(g.payment && g.payment.price===c && ms-g.payment.ms<=5000) {
          const inferred=g.payment.kindCode!==1
          Object.assign(g.payment,{kind:'扭蛋',info:x.name+' · 同价近时匹配',inferred})
          g.payment=null
        }
        break
      }
      case 11: {
        const x=g.inventory.get(a)?.values().next().value||create('丢出记录')
        x.dropped=true;x.drop=s.t
        g.inventory.get(a).delete(x)
        drops.set(key,{x,owner:g})
        break
      }
      case 12:
        if(b!==g.seat || c<0 || d<0){g.warnings++;break}
        p.bossShares.push({...s,index:a,pid:p.id,seat:b,damage:c,seconds:d,matched:false})
        break
      case 13:
        // Explanatory details only. Successful and failed casts are already
        // counted in event 3. Waiting polls are neither casts nor failures.
        if(![0,1].includes(a)||b<1||b>5||e[7]<1){g.warnings++;break}
        p.blockers.push({...s,hand:a?'右手':'左手',status:b,needed:c<0?null:c,mana:d<0?null:d,
          names:f.map(i=>def(g,i).name),count:e[7]})
        break
      default: g.warnings++
    }
  }
  // Shares are sent by individual seats and can precede or follow the host
  // result. Pair only a unique nearby encounter of the same boss.
  for(const {p} of groups){
    const cursors=new Map()
    for(const share of p.bossShares){
      const bosses=challenges.get(share.index)||[]
      let i=cursors.get(share.index)||0
      while(i<bosses.length&&bosses[i].ms<share.ms-15000)i++
      cursors.set(share.index,i)
      const b=bosses[i]
      if(!b || b.ms>share.ms+15000 || bosses[i+1]?.ms<=share.ms+15000 ||
         b.shares.some(x=>x.pid===p.id))continue
      share.matched=true
      b.shares.push(share)
    }
  }
}
function finalize(r,g,now) {
  const {p}=g
  for(const m of p.minutes){
    if(!m.observed)continue
    m.seconds=seconds(m.seconds*1000)
    if(m.incomplete || m.t && m.seconds===0){m.observed=false;continue}
    m.dps=m.fight>0?Math.round(m.damage/m.fight):null
    const boss=r.bosses.find(b=>b.start<m.t && m.t<=b.t)
    if(boss)m.boss=boss.name
  }
  p.steps.push({...p.minutes[0]})
  for(let from=1;from<=r.minutes;from+=5){
    const t=Math.min(from+4,r.minutes),rows=p.minutes.slice(from,t+1).filter(m=>m.observed)
    const step={...(rows.at(-1)||point(t)),t,seconds:sum(rows,'seconds')}
    if(rows.length)for(const k of metrics)step[k]=sum(rows,k)
    step.dps=step.fight>0?Math.round(step.damage/step.fight):null
    step.battleZone=rows.slice().sort((a,b)=>b.fight-a.fight)[0]?.battleZone||'未记录'
    p.steps.push(step)
  }
  if(g.sample && g.offset+g.age-g.sample.ms>12000)g.gap=true
  p.capture={...capture([g],now),seconds:seconds(g.age),join:seconds(g.offset),host:g.host}
}
function fold(h,rows,now=Date.now()){
  if(typeof h==='string'){rows=h.split(/\r?\n/);h=parse(rows.shift())}
  if(!header(h)||!Array.isArray(rows))return null
  const logs=groupLogs(h,rows)
  const {groups,duration,start}=logs
  if(!groups.length || !logs.events.length)return null
  const minutes=Math.max(1,at(duration))
  const r={id:h.id,version:h.version,date:new Date(h.start+8*3600000).toISOString().slice(0,10),
    live:true,seed:0,difficulty:h.asc,minutes,players:[],bosses:[],team:[],waves:[]}
  groups.forEach((g,i)=>{
    g.p=player(i,g.seat,minutes)
    g.hands=[[],[]];g.inventory=new Map();g.choices=new Map();g.offset=g.join-start
    r.players.push(g.p)
  })
  processEvents(r,logs)
  for(const g of groups)finalize(r,g,now)
  const c=r.capture={...capture(groups,now),seconds:seconds(duration)}
  c.warnings+=logs.warnings
  c.partial ||= !!logs.warnings
  const ok=!c.partial
  r.capabilities={chains:false,economy:ok,team:false,bosses:ok&&groups.some(g=>g.host),deaths:ok,
    casts:ok,loot:ok,feedback:ok,waves:false}
  return r
}
async function loadRuns(folder,source) {
  const result={runs:[],total:0,warnings:0}
  if(!['test','live'].includes(source))throw TypeError('Unknown playtest source')
  let entries
  try {entries=await fs.readdir(folder,{withFileTypes:true})}
  catch(e){if(e.code!=='ENOENT')result.warnings++;return result}
  const files=entries.filter(f=>f.isFile()&&/^\d{1,16}\.ndjson$/.test(f.name))
    .sort((a,b)=>parseInt(b.name,10)-parseInt(a.name,10))
  let bytes=0
  const prefix=Buffer.alloc(1024)
  for(const f of files) {
    let handle
    try{
      handle=await fs.open(path.join(folder,f.name),'r')
      const stat=await handle.stat()
      if(!stat.isFile()||stat.size>MAX_FILE){result.warnings++;continue}
      const {bytesRead}=await handle.read(prefix,0,prefix.length,0)
      const first=prefix.toString('utf8',0,bytesRead).split('\n',1)[0]
      const h=parse(first)
      if(!header(h)||h.id+'.ndjson'!==f.name){result.warnings++;continue}
      if(h.test!==(source==='test'))continue
      result.total++
      if(result.runs.length>=32)continue
      if(bytes+stat.size>128*1024*1024){result.warnings++;continue}
      bytes+=stat.size
      const buf=Buffer.alloc(stat.size)
      const read=await handle.read(buf,0,buf.length,0)
      const r=fold(buf.toString('utf8',0,read.bytesRead))
      if(!r){result.warnings++;continue}
      result.warnings+=r.capture.warnings
      result.runs.push(r)
    }catch{result.warnings++}
    finally{if(handle)await handle.close().catch(()=>{})}
  }
  return result
}
module.exports={loadRuns,fold}
