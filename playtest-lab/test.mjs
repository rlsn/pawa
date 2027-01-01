import assert from 'node:assert/strict'
import {all,people,mods,registry,chances,gachaPrice,colors} from './data.js'
import {catalog} from './catalog.js'
import {classify} from './observe.js'
import {versions,assistant} from './insight.js'
import * as ui from './ui.js'

const sum=(rows,field)=>rows.reduce((total,row)=>total+row[field],0)
const names=new Map(mods.map(m=>[m.name,m]))
const byHand={'左手':'left','右手':'right'}
const keys=['damage','fight','kills','engaged','casts','missed','hits','enemies']
const at=(rows,t)=>rows.filter(x=>x.t===t)
const percent=x=>Number.isFinite(x)&&x>=0&&x<=100
const inRun=(run,t)=>Number.isInteger(t)&&t>=0&&t<=run.minutes
const hitIds=new Set(),itemIds=new Set(),attemptIds=new Set()

function checkCatalog(){
  assert.equal(registry.length,catalog.cards.length)
  for(const key of ['name','key'])assert.equal(new Set(registry.map(m=>m[key])).size,registry.length)
  assert.equal(names.size,mods.length)
  for(const m of mods){
    const [, ,type,grade,cost,uses]=catalog.cards.find(x=>x[0]===m.key)
    assert(!m.hidden)
    assert.equal(m.type,type===2?'修饰':'弹体')
    assert.equal(m.grade,grade)
    assert.equal(m.cost,cost)
    assert.equal(m.uses,uses<0?null:uses)
    assert(Array.isArray(m.tags))
  }
  for(let i=0;i<5;i++)assert(mods.some(m=>m.grade===i))
  for(const source of ['gacha','goods']){
    const [base,level,asc]=catalog.odds[source]
    for(let i=1;i<=16;i++){
      const rates=chances(source,i,2)
      assert.equal(rates.length,5)
      assert(rates.every(percent))
      assert(Math.abs(rates.reduce((a,b)=>a+b)-100)<1e-8)
      for(let j=1;j<4;j++)assert.equal(rates[j+1],base[j]+level[j]*Math.min(15,i)+asc[j]*2)
      if(source==='gacha'){
        const ev=rates.reduce((s,v,j)=>s+v*[30,60,120,240,450][j]/100,0)
        assert.equal(gachaPrice(i,2),5*Math.max(1,Math.floor(ev/5)))
      }
    }
  }
}

function checkAccounts(run,p){
  let balance=0,t=0
  for(const e of p.ledger){
    assert(inRun(run,e.t)&&e.t>=t)
    t=e.t
    assert(Number.isInteger(e.delta))
    if(['余额不足','扭蛋'].includes(e.kind))assert.equal(e.price,gachaPrice(p.minutes[t].level,run.difficulty))
    if(e.kind==='余额不足'){
      assert(e.price>balance)
      assert.equal(e.delta,0)
    }else if(e.kind==='战斗'||e.kind==='首领'){
      assert(e.delta>0)
    }else{
      assert(['扭蛋','重选','补给'].includes(e.kind))
      assert(e.price>0&&e.price<=balance)
      assert.equal(e.delta,-e.price)
    }
    balance+=e.delta
    assert.equal(e.balance,balance)
    assert(balance>=0)
  }
  assert.equal(p.coins,balance)
  assert.equal(p.income,sum(p.ledger.filter(e=>e.delta>0),'delta'))
  assert.equal(p.spent,-sum(p.ledger.filter(e=>e.delta<0),'delta'))
  assert.equal(p.coins,p.income-p.spent)
  const purchases=p.ledger.filter(e=>e.kind==='扭蛋')
  assert.deepEqual(purchases.map(e=>[e.t,e.info,e.price]),p.loot.filter(m=>m.source==='扭蛋').map(m=>[m.t,m.name,m.cost]))
  assert.equal(sum(p.loot,'cost'),-sum(purchases,'delta'))
  assert.deepEqual(p.ledger.filter(e=>e.kind==='首领').map(e=>e.t),run.bosses.filter(b=>b.win).map(b=>b.t))
}

function checkLoot(run,p){
  assert.equal(p.choices.length,p.loot.filter(m=>m.source!=='初始').length)
  assert.equal(new Set(p.loot.map(m=>m.uid)).size,p.loot.length)
  for(const m of p.loot){
    assert(names.has(m.name))
    assert.equal(m.rarity,names.get(m.name).rarity)
    assert.equal(m.uses,names.get(m.name).uses)
    assert.equal(m.level,p.minutes[m.t].level)
    assert(inRun(run,m.t))
    assert(m.uid.startsWith('S'+run.id+'-'))
    if(m.source!=='赠送'){
      assert(!itemIds.has(m.uid),'Duplicate physical item '+m.uid)
      itemIds.add(m.uid)
    }
    for(const field of ['equip','active','cast','removed','sent','fixed','hint','empty']){
      const t=m[field]
      if(t==null)continue
      assert(inRun(run,t)&&t>=m.t,m.uid+' '+field)
      if(field!=='sent')assert(m.equip!=null&&t>=m.equip)
    }
    if(m.equip!=null){
      assert(byHand[m.hand])
      assert.equal(m.budget,p.minutes[m.equip][byHand[m.hand]+'Budget'])
      assert.equal(m.mana>m.budget,m.issue==='缺蓝')
    }else assert(m.mana==null&&m.budget==null)
    if(m.cast!=null)assert(m.cast>m.equip&&(m.removed==null||m.cast<=m.removed))
    if(m.active!=null)assert(m.cast!=null&&m.cast<=m.active)
    const firstHit=p.chains.find(x=>x.uids.includes(m.uid))
    assert.equal(m.active,firstHit?.t??null,'First effective hit for '+m.uid)
    if(m.issue){
      if(m.issue==='错位')assert.equal(names.get(m.name).type,'修饰')
      assert(['错位','缺蓝'].includes(m.issue))
      if(m.cast!=null)assert(m.fixed!=null&&m.fixed<m.cast)
      if(m.hint!=null){
        assert.equal(m.issue,'错位')
        assert.equal(run.version,'B')
      }
    }else assert(m.hint==null&&m.fixed==null)
    if(m.source==='Boss'){
      assert.equal(m.offers.length,3)
      assert.equal(new Set(m.offers).size,3)
      assert(m.offers.every(n=>names.has(n))&&m.offers.includes(m.name))
      assert(run.bosses.some(b=>b.win&&b.t===m.t))
    }else assert.equal(m.offers.length,0)
    assert.equal(m.cost,m.source==='扭蛋'?gachaPrice(m.level,run.difficulty):0)
    if(m.source!=='初始'){
      const choice=p.choices.find(x=>x.uid===m.uid)
      assert.equal(choice.t,m.t)
      assert.equal(choice.name,m.name)
      assert.equal(choice.reason,m.reason)
      assert.equal(choice.decision,m.sent!=null?'转赠':m.equip!=null?'装入':'留包')
      assert(choice.options.every(n=>names.has(n)))
      assert(choice.mana>0&&choice.budget>0)
      assert.equal(choice.budget,p.minutes[m.t][byHand[choice.hand]+'Budget'])
      if(m.equip!=null){
        assert.equal(choice.hand,m.hand)
        assert.equal(choice.mana,m.mana)
      }
    }
    if(m.sent!=null||m.source==='赠送'){
      const records=run.team.filter(e=>e.type==='赠物'&&e.uid===m.uid)
      assert.equal(records.length,1)
      if(m.sent!=null)assert.equal(records[0].from,p.id)
      if(m.source==='赠送')assert.equal(records[0].to,p.id)
    }
  }
}

// The loadout at t−1 supplies both attempts at t. Spend counted uses on
// every cast, even misses, and only credit damage through a matched hit.
function checkAttempts(run,p){
  const loot=new Map(p.loot.map(m=>[m.uid,m]))
  const remaining=new Map(p.loot.map(m=>[m.uid,m.uses]))
  const first=new Map(),emptied=new Map()
  const chains=new Map(p.chains.map(h=>[h.id,h]))
  assert.equal(chains.size,p.chains.length)
  assert.equal(p.attempts.length,run.minutes*2)
  const cost=ids=>ids.reduce((sum,id)=>sum+names.get(loot.get(id).name).cost,0)
  for(let t=1;t<=run.minutes;t++){
    const prev=p.minutes[t-1],attempts=at(p.attempts,t)
    assert.equal(attempts.length,2)
    assert.equal(p.minutes[t].casts,sum(attempts,'count'))
    for(const [hand,key] of Object.entries(byHand)){
      const a=attempts.find(row=>row.hand===hand)
      assert(a?.id&&!attemptIds.has(a.id))
      attemptIds.add(a.id)
      const ids=prev[key+'Ids']
      assert.equal(a.budget,prev[key+'Budget'])
      assert.equal(a.mana,cost(ids))
      const core=ids.findIndex(id=>names.get(loot.get(id).name).type==='弹体')
      const spent=remaining.get(ids[core])===0
      const allowed=spent?[]:ids.slice(0,core+1).filter(id=>remaining.get(id)!==0)
      while(cost(allowed)>a.budget)allowed.shift()
      assert.deepEqual(a.uids,allowed,a.id+' usable slots')
      assert.deepEqual(a.skipped,ids.filter(id=>!allowed.includes(id)))
      assert.deepEqual(a.reasons,a.skipped.map(id=>spent||remaining.get(id)===0?'用尽':ids.indexOf(id)>core?'错位':'缺蓝'))
      assert(Number.isInteger(a.opportunities)&&a.opportunities>=0)
      assert.equal(a.spent,a.count*cost(allowed))
      assert.equal(a.count,allowed.length?Math.min(a.opportunities,...allowed.map(id=>remaining.get(id)??Infinity),
        Math.floor((a.budget+p.minutes[t].engaged*p.starters[hand==='左手'?0:1].regen)/Math.max(1,cost(allowed)))):0)
      assert.equal(a.reason,!a.opportunities?'无出手':!a.count?spent?'用尽':'缺蓝':a.skipped.length?'降级':'完整')
      if(a.count)for(const id of allowed){
        if(!first.has(id))first.set(id,t)
        if(remaining.get(id)==null)continue
        remaining.set(id,remaining.get(id)-a.count)
        assert(remaining.get(id)>=0)
        if(!remaining.get(id))emptied.set(id,t)
      }
      const h=chains.get(a.id)
      assert.equal(a.hit,!!h)
      if(h){
        assert(a.count>0)
        assert.deepEqual([h.hand,h.t,h.uids,h.count],[a.hand,a.t,a.uids,a.count])
        chains.delete(a.id)
      }
    }
  }
  assert.equal(chains.size,0)
  for(const m of p.loot){
    assert.equal(m.cast,first.get(m.uid)??null)
    assert.equal(m.leftUses,remaining.get(m.uid))
    assert.equal(m.empty,emptied.get(m.uid)??null)
  }
}

function checkCombat(run,p){
  assert.equal(p.minutes.length,run.minutes+1)
  assert.equal(p.steps.length,Math.ceil(run.minutes/5)+1)
  assert.equal(p.damage,sum(p.chains,'damage'))
  assert.equal(p.damage,sum(p.steps,'damage'))
  assert.equal(p.kills,sum(p.steps,'kills'))
  const loot=new Map(p.loot.map(m=>[m.uid,m]))
  let coins=0
  p.minutes.forEach((m,t)=>{
    const label=run.id+' / '+p.name+' / '+t+'′'
    assert.equal(m.t,t)
    assert(percent(m.hp)&&percent(m.mana))
    if(t>0)assert.equal(m.natural,1+Math.floor(t/12)*.15)
    coins+=sum(at(p.ledger,t),'delta')
    assert.equal(m.coins,coins,label)
    for(const field of keys)assert(Number.isInteger(m[field])&&m[field]>=0,label+' '+field)
    assert(m.fight<=60&&m.idle>=0&&m.engaged+m.idle<=m.fight,label+' action time')
    assert.equal(m.dps,m.fight?Math.round(m.damage/m.fight):0)
    assert.equal(m.battleZone,m.zone)
    for(const [hand,key] of Object.entries(byHand)){
      const ids=m[key+'Ids']
      const starter=p.starters[key==='left'?0:1]
      assert(ids.length<=starter.cap)
      assert.equal(m[key+'Budget'],starter.mana+Math.floor(t/24)*10)
      assert(m[key+'Mana']>=0&&m[key+'Mana']<=m[key+'Budget'])
      const items=p.loot.filter(x=>x.hand===hand&&x.equip!=null&&x.equip<=t&&(x.removed==null||x.removed>t))
      assert.deepEqual([...ids].sort(),items.map(x=>x.uid).sort(),label+' '+hand+' instances')
      assert.deepEqual(m[key],ids.map(id=>loot.get(id).name))
      const shots=ids.filter(id=>names.get(loot.get(id).name).type==='弹体')
      assert.equal(shots.length,1)
      if(key==='left')assert.equal(m.core,loot.get(shots[0]).name)
      for(const mod of items.filter(x=>names.get(x.name).type==='修饰')){
        const reversed=mod.issue==='错位'&&(mod.fixed==null||mod.fixed>t)
        assert.equal(ids.indexOf(mod.uid)>ids.indexOf(shots[0]),reversed,label+' modifier order')
      }
    }
    const chains=at(p.chains,t)
    assert.equal(new Set(chains.map(x=>x.hand)).size,chains.length)
    assert.equal(m.damage,sum(chains,'damage'))
    assert(m.casts>=sum(chains,'count'))
    const received=run.team.filter(e=>e.t===t&&e.to===p.id)
    assert.equal(sum(chains,'bonus'),sum(received,'bonus'),label+' cooperative damage')
    for(const chain of chains){
      // Damage happens before the equipment update at minute t.
      const hand=p.minutes[t-1][byHand[chain.hand]+'Ids']
      assert(chain.count>0&&chain.damage>chain.bonus)
      assert.deepEqual(chain.uids,hand.filter(id=>chain.uids.includes(id)),label+' combat order')
      assert.deepEqual(chain.names,chain.uids.map(id=>loot.get(id).name))
      assert.equal(chain.bonus,sum(received.filter(e=>e.chain===chain.id),'bonus'))
      assert.equal(names.get(chain.names.at(-1)).type,'弹体')
      assert(chain.names.slice(0,-1).every(n=>names.get(n).type==='修饰'))
    }
  })
  p.steps.forEach((s,i)=>{
    const t=Math.min(i*5,run.minutes)
    if(i===0)return assert.deepEqual(s,p.minutes[0])
    const group=p.minutes.slice(p.steps[i-1].t+1,t+1)
    const expected={...p.minutes[t]}
    for(const key of keys)expected[key]=sum(group,key)
    expected.dps=Math.round(expected.damage/expected.fight)
    expected.idle=Math.max(...group.map(m=>m.idle))
    expected.battleZone=group[Math.floor(group.length/2)].zone
    assert.deepEqual(s,expected,'Five-minute aggregation at '+t)
  })
  assert(p.formed==null||inRun(run,p.formed))
  assert(['已成型','未成型','未评价'].includes(p.formedStatus))
  assert.equal(p.formed!=null,p.formedStatus==='已成型')
  if(p.formed!=null)assert(p.notes.some(n=>n.source!=='推断'&&n.t===p.formed))
  assert(p.buildTies.length?p.buildTies.includes(p.build):p.build==='混合试验')
  assert(p.notes.every(n=>!n.intent||n.intent===p.intent))
  assert(p.notes.every(n=>inRun(run,n.t)&&['即时','局后','推断'].includes(n.source)&&n.text))
  assert.deepEqual(p.deaths.map(d=>d.t),p.minutes.filter(m=>m.hp===0).map(m=>m.t))
  for(const d of p.deaths){
    const m=p.minutes[d.t]
    assert.equal(d.zone,m.zone)
    if(m.boss)assert.equal(d.enemy,m.boss)
    assert.deepEqual(d.last.map(x=>x.sec),[-15,-10,-5,0])
    assert.equal(d.last.at(-1).hp,0)
    assert.equal(d.last.at(-1).mana,m.mana)
    d.last.forEach((point,i)=>{
      assert(percent(point.hp)&&percent(point.mana)&&point.hit>=0&&point.action)
      if(i)assert.equal(d.last[i-1].hp-point.hit,point.hp)
    })
  }
}

function checkCoop(r){
  for(const e of r.team){
    const source=r.players[e.from],target=r.players[e.to]
    assert(source&&target&&source!==target&&inRun(r,e.t))
    if(e.type==='救援'){
      assert.equal(e.bonus,0)
      assert(target.deaths.some(d=>d.t===e.t))
      assert(source.minutes[e.t].hp>0)
    }else if(e.type==='赠物'){
      assert.equal(e.bonus,0)
      assert(source.loot.some(m=>m.uid===e.uid&&m.name===e.mod&&m.sent===e.t&&m.giftTo===e.to))
      assert(target.loot.some(m=>m.uid===e.uid&&m.name===e.mod&&m.t===e.t&&m.giftFrom===e.from&&m.source==='赠送'))
    }else{
      assert(['湿电','集火'].includes(e.type))
      assert(e.target&&e.hit&&!hitIds.has(e.hit))
      hitIds.add(e.hit)
      assert(e.base>0&&e.bonus>0)
      assert.equal(e.actual,e.base+e.bonus)
      const first=at(source.chains,e.t),last=at(target.chains,e.t)
      const sourceHit=last.find(x=>x.id===e.chain)
      assert(first.length&&sourceHit?.bonus>=e.bonus)
      if(e.type==='湿电'){
        assert(first.some(x=>x.names.some(n=>['消防栓','回南天'].includes(n))))
        assert(sourceHit.names.some(n=>['电火花','闪电','等离子球'].includes(n)))
      }
    }
  }
}

function checkBosses(r){
  const planned=[4,6,8,11][Math.ceil(r.id/2)%4]
  const wipe=r.bosses.find(b=>b.reason==='团灭')
  assert.equal(r.minutes,wipe?.t??120)
  if(wipe){
    assert.equal(wipe,r.bosses.at(-1))
    assert(r.bosses.length<=planned)
    assert(r.players.every(p=>p.minutes.at(-1).hp===0))
  }else assert.equal(r.bosses.length,planned)
  for(const b of r.bosses){
    assert(inRun(r,b.t)&&b.hp>0&&b.seconds>0&&b.seconds<=180)
    assert.equal(b.alive,r.players.filter(p=>p.minutes[b.t].hp>0).length)
    assert.equal(b.win,b.alive>0&&b.damage>=b.hp)
    assert.equal(b.reason,b.win?'击破':b.alive?'超时':'团灭')
    assert.equal(b.remain,b.win?0:Math.max(1,Math.round(100*(1-b.damage/b.hp))))
    assert.equal(b.seconds,b.win?Math.round(180/(b.damage/b.hp)):180)
    assert.equal(b.start,b.t-2)
    assert(catalog.regions.includes(b.zone)&&catalog.bosses.some(x=>x[1]===b.name))
    let damage=0,bonus=0
    for(const p of r.players){
      const combat=p.minutes.slice(b.start,b.t+1)
      assert.equal(combat.length,3)
      for(const m of combat){
        assert.equal(m.boss,b.name)
        assert.equal(m.zone,b.zone)
        const coop=sum(at(p.chains,m.t),'bonus')
        assert(coop<=m.bossDamage&&m.bossDamage<=m.damage)
        damage+=m.bossDamage
        bonus+=coop
      }
      assert.equal(p.loot.filter(m=>m.source==='Boss'&&m.t===b.t).length,Number(b.win))
    }
    assert.equal(b.damage,damage)
    assert.equal(b.bonusApplied,bonus)
  }
}

function checkGrowth(p){
  const steps=p.steps.filter(x=>x.t%5===0)
  for(const gate of [10,20,30]){
    const events=classify(p,gate)
    assert.equal(events.length,Math.max(0,steps.length-2))
    events.forEach((e,i)=>{
      const [old,cur,next]=steps.slice(i+1,i+4)
      assert.equal(e.t,cur.t)
      assert.equal(e.delta,cur.dps-old.dps)
      assert.equal(e.sustained,e.kind==='持续提升')
      const down=s=>p.deaths.some(d=>d.t>s.t-5&&d.t<=s.t)
      assert.equal(e.tags.includes('前窗倒地'),down(old))
      assert.equal(e.tags.includes('本窗倒地'),down(cur))
      assert.equal(e.tags.includes('标记成型'),p.formed!=null&&p.formed>old.t&&p.formed<=cur.t)
      assert.equal(e.tags.includes('新装生效'),p.loot.some(m=>m.active>old.t&&m.active<=cur.t))
      const changed=t=>['leftIds','rightIds'].some(key=>p.minutes[t][key].join()!==p.minutes[t-1][key].join())
      assert.equal(e.tags.includes('窗末换装'),changed(cur.t))
      assert.equal(e.tags.includes('换装'),p.minutes.slice(old.t,cur.t).some(m=>changed(m.t)))
      if(old.fight&&cur.fight&&old.dps&&down(old)&&!down(cur)&&e.delta>0)assert.equal(e.kind,'倒地恢复')
      if(e.sustained){
        assert(next&&[old,cur,next].every(x=>!down(x)&&x.battleZone===cur.battleZone))
        assert.equal(new Set([old,cur,next].map(s=>p.minutes.slice(s.t-4,s.t+1).find(m=>m.boss)?.boss)).size,1)
        assert([cur,next].every(x=>100*(x.dps-old.dps)>=gate*old.dps))
      }
      if(e.verified){
        const six=steps.slice(i-1,i+5)
        assert.equal(six.length,6)
        assert(six.every(x=>!down(x)&&x.fight>0&&x.battleZone===cur.battleZone))
        assert.equal(new Set(six.map(s=>p.minutes.slice(s.t-4,s.t+1).find(m=>m.boss)?.boss)).size,1)
        const prior=six.slice(0,3).map(x=>x.dps).sort((a,b)=>a-b)
        assert.equal(e.base,prior[1])
        assert.equal(e.top,prior[2])
        assert.equal(e.stable,six.slice(3).every(x=>100*(x.dps-prior[1])>=gate*prior[1]))
      }else assert(!e.stable)
    })
  }
}

// Check the numbers actually sent to the export, independently of the page's
// calculations. A shortened run must not create an artificial five-minute miss.
function checkAnalysis(){
  let csv
  const c={...ui,all,runs:all,people,mods,colors,s:{},isLive:false,sourceKey:'test-simulated',
    noteFilter:'原始',notesAll:(rid,pid)=>all.find(r=>r.id===rid).players[pid].notes,
    exportData:data=>{csv=data},pinBtn:()=>'',growth:classify}
  ui.controls(c)
  versions(c)
  const items=all.flatMap(r=>r.players.flatMap(p=>p.loot.map(l=>({r,p,l}))))
  const installed=items.filter(({l})=>l.equip!=null&&names.get(l.name).type==='修饰')
  const samples=csv.slice(csv.findIndex(row=>row[0]==='实例筛选')+2)
  assert.equal(samples.length,installed.length)
  for(const [i,ver] of ['A','B'].entries()){
    const ps=all.filter(r=>r.version===ver).flatMap(r=>r.players)
    const full=installed.filter(({r,l})=>r.version===ver&&l.equip+5<=r.minutes)
    const hit=full.filter(({l})=>l.active!=null&&l.active-l.equip<=5)
    const judged=ps.filter(p=>p.formedStatus!=='未评价')
    const incomplete=judged.filter(p=>p.formedStatus==='未成型')
    const cell=name=>csv.find(row=>row[0]===name)[i+1]
    assert(cell('自报未成型比例').endsWith('('+incomplete.length+'/'+judged.length+')'))
    assert(cell('5 分内生效率').endsWith('('+hit.length+'/'+full.length+')'))
    const split=csv.find(row=>row[0]===ver)
    assert.equal(split.slice(5,12).reduce((a,b)=>a+b,0),split[1])
  }
  const {r,p,l}=items.find(({l})=>l.equip!=null&&names.get(l.name).type==='弹体'&&names.get(l.name).cost>l.budget)
  c.s={query:'#'+r.id+' '+p.name+' '+l.uid+' 为什么等这么久？'}
  assistant(c)
  assert(csv[1][3].includes(l.uid)&&csv[1][3].includes('裸弹 '+names.get(l.name).cost))
}

checkCatalog()
assert.equal(all.length,32)
assert.equal(new Set(all.map(r=>r.id)).size,32)
const seeds=new Set(all.map(r=>r.seed))
assert.equal(seeds.size,16)
for(const seed of seeds){
  const pair=all.filter(r=>r.seed===seed)
  assert.deepEqual(pair.map(r=>r.version).sort(),['A','B'])
  const end=Math.min(...pair.map(r=>r.minutes))
  const layout=r=>r.bosses.filter(b=>b.t<=end).map(b=>[b.t,b.zone,b.name,b.level,b.hp])
  assert.deepEqual(layout(pair[0]),layout(pair[1]))
  assert.deepEqual(pair[0].players.map(p=>p.starters),pair[1].players.map(p=>p.starters))
  const waves=r=>r.waves.slice(0,end).map(x=>[x.t,x.zone,x.boss,x.spawned])
  assert.deepEqual(waves(pair[0]),waves(pair[1]))
}
for(const r of all){
  assert(r.minutes>0&&r.minutes<=120)
  assert.equal(r.players.length,4)
  assert.equal(r.waves.length,r.minutes)
  for(const w of r.waves){
    const team=r.players.map(p=>p.minutes[w.t])
    assert.equal(w.killed,sum(team,'kills'))
    assert.equal(w.hits,sum(team,'hits'))
    assert(w.spawned>=w.killed&&w.killed>=0)
    assert(team.every(x=>x.zone===w.zone&&x.boss===w.boss))
  }
  for(const [i,p] of r.players.entries()){
    assert.equal(p.id,i)
    assert.equal(p.name,people[i])
    checkAccounts(r,p)
    checkLoot(r,p)
    checkAttempts(r,p)
    checkCombat(r,p)
    checkGrowth(p)
  }
  checkCoop(r)
  checkBosses(r)
}
const players=all.flatMap(r=>r.players)
assert(players.some(p=>p.formed==null)&&players.some(p=>p.formed!=null))
assert(all.some(r=>r.bosses.some(b=>!b.win)))
assert(all.some(r=>r.bosses.some(b=>b.reason==='团灭')))
assert(all.some(r=>r.bosses.some(b=>b.reason==='超时')))
assert(players.some(p=>p.notes.every(n=>n.source==='推断')))
assert(players.some(p=>p.loot.some(x=>x.source==='赠送'&&x.active!=null)))
assert(players.some(p=>p.loot.some(x=>x.issue==='错位'&&x.hint!=null&&x.active!=null)))
assert(players.some(p=>p.ledger.some(x=>x.kind==='余额不足')))
assert(players.some(p=>p.formedStatus==='未评价'))
assert(players.some(p=>p.formedStatus==='未成型'))
assert(players.some(p=>p.loot.some(m=>m.empty!=null)))
assert(players.some(p=>p.loot.some(m=>m.issue==='缺蓝'&&names.get(m.name).cost>m.budget)))
assert(players.some(p=>p.attempts.some(a=>a.count&&!a.hit)))
assert(players.some(p=>p.attempts.some(a=>a.hit&&a.reason==='降级')))
const growth=players.flatMap(p=>classify(p,20))
assert(growth.some(e=>e.stable))
assert(growth.some(e=>e.verified&&!e.stable))
assert(growth.some(e=>e.sustained&&!e.verified))
checkAnalysis()
console.log(all.length+' sessions, '+seeds.size+' A/B pairs, '+players.length+' player runs, '+
  players.flatMap(p=>p.minutes).length+' minute snapshots, '+players.flatMap(p=>p.steps).length+
  ' window snapshots (including partial), '+itemIds.size+' physical items, '+attemptIds.size+' hand attempts and '+hitIds.size+' cooperative hits verified.')
