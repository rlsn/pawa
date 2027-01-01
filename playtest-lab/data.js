// Seeded minute model. Prices and equipment data come from the Godot catalog.
import {catalog} from './catalog.js'
export const people=['阿岚','小满','橘子','北辰']
export const colors=['#f26a32','#377ceb','#0aa889','#9460db','#b9851c','#1686a3']
const grades=['普通','优秀','稀有','史诗','传说']
const selected=["电火花","消防栓","弹力球","冰霜碎片","霰弹","九毫米","燃烧瓶","橄榄油","口袋手雷","火球","脉冲弹","激光笔","圆锯","新月斩","愤怒的蜜蜂","烟花","闪电","火箭弹","等离子球","幽灵猫","龙卷风","陨石","黑洞","轨道打击","战术核弹","长期聘用的巨龙","月亮","回南天","手速","点燃","加班","顺风","冷暴力","橡胶涂层","蛋白粉","螺旋","归巢本能","穿针引线","猛长个子","火眼金睛","趁热打铁","负重训练","反重力","连锁转发","有丝分裂","会议取消","辅助瞄准","肌酸","抢风头","放飞自我","私人教练","主角光环","季终大结局"]
export const registry=catalog.cards.map(([key,name,type,grade,cost,uses,d,xd,n,hidden])=>({key,name:key==='plot'?name+' · plot':name,type:type===2?'修饰':type<2?'弹体':'其他',rarity:grades[grade]||'特殊',grade,cost,uses:uses<0?null:uses,d,xd,n,hidden,tags:[]}))
export const mods=registry.filter(m=>selected.includes(m.name))
const defs=Object.fromEntries(mods.map(m=>[m.name,m]))
const shots=mods.filter(m=>m.type==='弹体')
const isMod=m=>defs[m.name].type==='修饰'
const tags=[['火球','点燃','燃烧瓶','陨石','橄榄油','趁热打铁','烟花','长期聘用的巨龙'],['消防栓','闪电','回南天','电火花','等离子球','连锁转发'],['穿针引线','圆锯','冰霜碎片','激光笔','新月斩','冷暴力','辅助瞄准'],['霰弹','弹力球','橡胶涂层','有丝分裂','九毫米','脉冲弹','螺旋'],['火箭弹','战术核弹','口袋手雷','归巢本能','猛长个子','轨道打击','主角光环'],['黑洞','龙卷风','月亮','反重力','加班']]
const labels=['燃烧扩散','导电连锁','穿透控场','散射弹幕','重炮爆破','引力聚怪']
for(const m of registry)m.tags=labels.filter((_,i)=>tags[i].includes(m.name))
export function chances(source,n,asc=2){
 const [a,b,c]=catalog.odds[source]
 const w=a.map((v,i)=>v+b[i]*Math.min(n,15)+c[i]*asc)
 w[0]=Math.min(w[0],100-sum(w.slice(1)))
 return [Math.max(0,100-sum(w)),...w]
}
export const gachaPrice=(level,asc=2,floor=1)=>Math.floor((asc>=6?1.5:1)*5*Math.max(1,Math.floor(sum(chances('gacha',level,asc).map((v,i)=>v*catalog.prices[i]/100))*(1+.3*(floor-1))/5)))
const matches=(a,b)=>tags.some(t=>t.includes(a)&&t.includes(b))
const sum=(a,f=x=>x)=>a.reduce((n,x)=>n+f(x),0)
const limit=(v,a,b)=>Math.max(a,Math.min(b,v))
const rng=seed=>()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296)
const names=catalog.path.map(i=>catalog.regions[i])
const bosses=catalog.bosses.slice(0,names.length).map(b=>b[1])
const hazards=catalog.path.map(b=>catalog.enemies.filter(e=>e[2].includes(b)&&e[3]>0))
const weighted=(values,u)=>{
 let value=u*sum(values,e=>e[3])
 return (values.find(x=>(value-=x[3])<=0)||values[0])[1]
}
const hands=['左手','右手']
const side=h=>h==='左手'?0:1
const pickCore=a=>a.find(x=>!isMod(x))
const randomPool=grades.map((_,i)=>mods.filter(m=>m.grade===i))
function simulate(id){
 const pair=Math.ceil(id/2)
 const seed=37121+pair*101
 const layout=rng(seed)
 const reaction=rng(16975+id*98871),feedback=rng(83123+id*45437)
 const version=(id%2===pair%2)?'A':'B'
 const roll=rng(347984+id*9031)
 const regional=rng(854014+id*8197)
 const int=n=>Math.floor(roll()*n)
 const pick=a=>a[int(a.length)]
 const date=new Date(Date.UTC(2027,0,1-(32-id))).toISOString().slice(0,10)
 const run={id,seed,date,version,minutes:120,difficulty:2,players:[],team:[],bosses:[],waves:[]}
 const countZones=[4,6,8,11][pair%4]
 const ends=names.slice(0,countZones).map((_,i)=>i===countZones-1?119:Math.round(countZones===4?47+24*i:120*(i+1)/countZones)-2+Math.floor(layout()*4))
 const waves=Array.from({length:121},(_,t)=>{
   const z=limit(ends.findIndex(e=>e>=t),0,10)
   return {z:t===120?countZones-1:z,pressure:.68+layout()*.57,level:t===120?countZones:z+1,boss:t<=119&&t>=ends[z]-2}
 })
 const mapPower=ends.map((t,i)=>Math.round((.84+layout()*.38)*(7700+i*2200+t*225)))
 const bossHits=ends.map(()=>0),applied=ends.map(()=>0)
 const gear=people.map(()=>[[],[]])
 const traits=people.map((_,i)=>({pref:tags[(pair+i*2)%6],try:[.63,.4,.51,.33][i]+roll()*.18,skill:.8+roll()*.21,follow:roll(),aim:roll(),next:3+int(5),down:0,streak:0,formation:2+int(4),base:[i,(i+1+Math.floor(layout()*3))%4].map(j=>catalog.starters[j])}))
 const budget=(i,t,h=0)=>traits[i].base[h].mana+Math.floor(t/24)*10
 let seq=0
 const available=(p,t)=>p.loot.filter(l=>l.leftUses!==0&&l.t<=t&&l.sent==null&&l.removed==null)
 function money(p,t,kind,delta,info,price=0){
  p.coins+=delta
  if(delta>0)p.income+=delta
  if(delta<0)p.spent-=delta
  p.ledger.push({t,kind,delta,balance:p.coins,price,info})
 }
 function note(p,t,type,text,source='即时'){p.notes.push({t,type,text,source})}
 function value(p,name,t){
   const i=p.id, m=defs[name]
   const friends=gear[i].flat().filter(item=>item.name!==name&&matches(item.name,name)).length
   const duplicate=gear[i].flat().some(item=>item.name===name)
   const role=traits[i].pref.includes(name)
   const support=name==='消防栓'||name==='闪电'
   return m.grade*.55+Math.min(friends,2)*.72+(role?.62:0)+(support?.26:0)-(duplicate?1.8:0)-(m.cost>budget(i,t)*.8?.6:0)
 }
 function draw(t,source='扭蛋'){
   const q=chances(source==='扭蛋'?'gacha':'goods',waves[t].level,run.difficulty)
   let g=roll()*100
   const grade=q.findIndex(x=>(g-=x)<0)
   const pool=randomPool[Math.max(source==='Boss'?1:0,grade)]
   const preferred=regional()<catalog.fond?pool.filter(m=>catalog.fav[catalog.path[waves[t].z]].includes(m.key)):[]
   return pick(preferred.length?preferred:pool).name
 }
 function grant(p,t,name,source,offers=[],from=null,uid=null){
   const cost=source==='扭蛋'?gachaPrice(waves[t].level):0
   const el={name,t,source,uses:defs[name].uses,leftUses:defs[name].uses,empty:null,mana:null,budget:null,uid:uid||('S'+id+'-'+String(++seq).padStart(3,'0')),rarity:defs[name].rarity,cost,level:waves[t].level,offers,equip:null,active:null,cast:null,removed:null,hand:'',sent:null,giftTo:null,giftFrom:from,reason:'留作备选',issue:'',fixed:null,hint:null}
   p.loot.push(el)
   if(cost)money(p,t,source,-cost,name,cost)
   if(el.rarity==='传说'&&source==='扭蛋'&&roll()<.67)note(p,t,'爽点',pick(['抽到「'+name+'」了，想换一套试试。','没想到这次出了「'+name+'」！']))
   return el
 }
 function arrange(i,h,t){
   const list=gear[i][h]
   list.sort((a,b)=>{const k=x=>!isMod(x)?1:x.issue==='错位'&&x.fixed==null?2:0;return k(a)-k(b)})
 }
 function put(p,item,h,t,reason){
   const i=p.id, a=gear[i][h], modifier=isMod(item)
   const same=a.filter(m=>isMod(m)===modifier)
   const cap=modifier?2:1
   let old=null
   if(same.length>=cap){
     old=modifier?same.slice().sort((a,b)=>value(p,a.name,t)-value(p,b.name,t)||a.t-b.t)[0]:same[0]
     old.removed=t;a.splice(a.indexOf(old),1)
   }
   item.equip=t;item.hand=hands[h];item.reason=reason
   item.mana=sum(a,x=>defs[x.name].cost)+defs[item.name].cost
   item.budget=budget(i,t,h)
   if(item.mana>item.budget)item.issue='缺蓝'
   if(modifier&&item.issue===''){
     if(roll()<(1-traits[i].skill)*.65+.18){
       item.issue='错位'
       if(version==='B'&&roll()<.84)item.hint=t
     }
   }
   a.unshift(item);arrange(i,h,t)
   if(old&&old.name!==item.name&&t>12&&roll()<.22)note(p,t,'发现','把'+old.name+'换成'+item.name+'，先看看能不能接上。')
 }
 function decide(p,item,t,allowGift=true){
   const i=p.id, hand=gear[i],tr=traits[i]
   const mod=isMod(item),prev=pickCore(hand[0]).name
   const opts=available(p,t).filter(m=>m.uid!==item.uid&&m.name!==item.name&&isMod(m)!==mod)
   const grouped=[...new Set(opts.map(m=>m.name))]
   const pref=hand.map((items,h)=>{
     const active=items.filter(m=>isMod(m)===mod)
     const full=active.length>=(mod?2:1)
     const matching=items.filter(m=>matches(m.name,item.name)).length
     const prior=full?Math.min(...active.map(m=>value(p,m.name,t)+1.8)):0
     return (active.some(x=>x.leftUses===0)?3:0)+matching*.68-prior+(h===0&&!mod&&t>30?-.24:0)+roll()*.85
   })
   const h=pref[0]>pref[1]?0:1, target=hand[h]
   const kept=target.filter(m=>mod||isMod(m))
   if(mod&&kept.length>=3){
     const drop=kept.filter(isMod).sort((a,b)=>value(p,a.name,t)-value(p,b.name,t)||a.t-b.t)[0]
     kept.splice(kept.indexOf(drop),1)
   }
   const mana=sum(kept,m=>defs[m.name].cost)+defs[item.name].cost,max=budget(i,t,h)
   const choice={t,uid:item.uid,name:item.name,options:grouped.filter(n=>matches(n,item.name)||defs[n].cost+defs[item.name].cost<=max),decision:'留包',before:prev,mana,budget:max,hand:hands[h]}
   p.choices.push(choice)
   const duplicate=hand.flat().some(m=>m.name===item.name&&m.leftUses!==0)
   const full=target.filter(m=>isMod(m)===mod).length>=(mod?2:1)
   const desire=value(p,item.name,t)+pref[h]+tr.try+(full?-.52:.65)-(mana>max?.95:0)+(item.source==='赠送'?.54:0)
   const adopt=!duplicate&&(target.some(m=>isMod(m)===mod&&m.leftUses===0)||!full&&roll()<.72 || roll()<(1/(1+Math.exp(-1.6*(desire-.47)))))
   if(adopt){
     choice.decision='装入'
     choice.reason=grouped.some(n=>matches(n,item.name))?'匹配已有模块':full?'试换打法':'填补空位'
     put(p,item,h,t,choice.reason)
   }else{
     const mates=run.players.filter(q=>q.id!==i).sort((a,b)=>value(b,item.name,t)-value(a,item.name,t))
     if(allowGift&&t<117&&roll()<.19+(value(mates[0],item.name,t)>.6?.26:0)){
       const to=roll()<.8?mates[0]:pick(mates)
       choice.decision='转赠';choice.reason='交给队友尝试'
       item.sent=t;item.giftTo=to.id
       run.team.push({t,type:'赠物',from:i,to:to.id,bonus:0,mod:item.name,uid:item.uid})
       const gift=grant(to,t,item.name,'赠送',[],i,item.uid)
       decide(to,gift,t,false)
     }else choice.reason=duplicate?'重复模块':mana>max?'法力预算不足':t>106?'剩余时间短':!grouped.length?'缺少搭配':'保留现有构筑'
     item.reason=choice.reason
   }
 }
 for(let i=0;i<4;i++){
   const p={id:i,name:people[i],build:'',formed:null,damage:0,kills:0,income:0,spent:0,coins:0,steps:[],minutes:[],loot:[],choices:[],ledger:[],deaths:[],notes:[],chains:[],attempts:[],intent:labels[(pair+i*2)%6],starters:traits[i].base}
   run.players.push(p)
   const start=pick(['口袋手雷','电火花','冰霜碎片','弹力球','九毫米','霰弹'])
   put(p,grant(p,0,start,'初始'),0,0,'起手')
   put(p,grant(p,0,pick(['九毫米','电火花','消防栓','燃烧瓶'].filter(n=>n!==start)),'初始'),1,0,'起手')

 }
 const snapshot=(p,t=0,spent=[0,0])=>{
  const [a,b]=gear[p.id]
  const caps=[0,1].map(h=>budget(p.id,t,h))
  return {leftBudget:caps[0],rightBudget:caps[1],leftMana:Math.max(0,caps[0]-spent[0]),rightMana:Math.max(0,caps[1]-spent[1]),left:a.map(m=>m.name),right:b.map(m=>m.name),leftIds:a.map(m=>m.uid),rightIds:b.map(m=>m.uid),core:pickCore(a).name}
 }
 for(const p of run.players){
   const zero={t:0,dps:0,paper:40,mana:100,hp:100,coins:p.coins,zone:names[0],battleZone:names[0],boss:'',level:1,damage:0,kills:0,fight:0,engaged:0,missed:0,casts:0,idle:0,enemies:0,hits:0,...snapshot(p)}
   p.steps.push(zero);p.minutes.push(zero)
 }
 const handData=(i,h,t)=>{
   const hand=gear[i][h],shot=pickCore(hand)
   const legal=shot.leftUses===0?[]:hand.slice(0,hand.indexOf(shot)+1).filter(m=>m.leftUses!==0)
   while(legal.length&&sum(legal,l=>defs[l.name].cost)>budget(i,t,h))legal.shift()
   const syn=legal.filter(m=>isMod(m)&&matches(m.name,shot.name)).length
   return {legal,syn,base:22+defs[shot.name].grade*6+sum(hand,x=>isMod(x)?6+defs[x.name].grade*3:0),value:legal.length?(22+defs[shot.name].grade*6+sum(legal,x=>isMod(x)?6+defs[x.name].grade*3:0)+syn*12):0}
 }
 for(let t=1;t<=120;t++){
   const w=waves[t],z=w.z, zone=names[z], boss=w.boss?bosses[z]:''
   const blast=boss&&ends[z]===t&&bossHits[z]<mapPower[z]*.72&&reaction()<.13*w.pressure
   const battle=run.players.map(p=>{
     const i=p.id,tr=traits[i],prev=p.minutes[t-1]
     const fight=24+int(21)+(boss?13:0)
     const enemies=boss?1+int(5):Math.round((4+int(11))*w.pressure)
     const hits=Math.round((boss?1.46:1)*(2+int(9))*w.pressure)
     const risk=(.003+.0015*z+.003*(hits>7))*(boss?3.1:1)*w.pressure/tr.skill
     const death=roll()<risk||!!(blast&&reaction()>.04+tr.follow*.07)
     const idle=Math.min(fight,Math.max(blast&&death?fight-3:0,1+int(6),death?13+int(16):0,tr.down,roll()<.026?15+int(16):0))
     tr.down=death?10+int(18):0
     const engaged=Math.max(0,Math.round((fight-idle)*Math.min(1,.65+.23*tr.follow+roll()*.16)))
     const missed=Math.round(roll()*Math.min(14,enemies)*(.35+1.1*(1-tr.follow)))
     const natural=1+Math.floor(t/12)*.15,levelBoost=natural*tr.skill
     const chains=[],spent=[0,0]
     let casts=0
     let paper=0,cost=0,connected=0
     for(let h=0;h<2;h++){
       const {legal,syn,base,value}=handData(i,h,t-1)
       paper+=Math.round((base+syn*12)*levelBoost)
       const hand=gear[i][h],shot=pickCore(hand)
       const price=sum(legal,m=>defs[m.name].cost),cap=budget(i,t-1,h)
       const opportunities=engaged>=2&&roll()>=.038?Math.floor(engaged*(.62+roll()*.66)):0
       const count=legal.length?Math.min(opportunities,Math.floor((cap+engaged*tr.base[h].regen)/Math.max(1,price)),...legal.map(m=>m.leftUses??Infinity)):0
       const skipped=hand.filter(x=>!legal.includes(x))
       const attempt={id:[id,i,t,h].join('-'),t,hand:hands[h],budget:cap,mana:sum(hand,m=>defs[m.name].cost),spent:price*count,opportunities,count,uids:legal.map(x=>x.uid),skipped:skipped.map(x=>x.uid),reasons:skipped.map(x=>x.leftUses===0||shot.leftUses===0?'用尽':hand.indexOf(x)>hand.indexOf(shot)?'错位':'缺蓝'),reason:!opportunities?'无出手':!count?shot.leftUses===0?'用尽':'缺蓝':skipped.length?'降级':'完整',hit:false}
       p.attempts.push(attempt)
       if(!count)continue
       casts+=count
       spent[h]=Math.round(price*roll())
       for(const m of legal)if(m.uses!=null){m.leftUses-=count;if(!m.leftUses)m.empty=t}
       for(const m of legal){
         if(m.issue==='缺蓝')m.fixed??=t-1
         m.cast??=t
       }
       if(roll()<(boss?.026:.048))continue
       attempt.hit=true
       for(const m of legal)m.active??=t
       cost=Math.max(cost,sum(legal,m=>defs[m.name].cost))
       const damage=Math.round(value*levelBoost*engaged*count/opportunities*(1+Math.min(3,defs[shot.name].d/130))*(.81+tr.aim*.26+roll()*.3)*(boss?.86:1+Math.min(12,enemies)*.021))
       const row={id:attempt.id,hand:hands[h],t,names:legal.map(m=>m.name),uids:legal.map(m=>m.uid),count,damage,bonus:0}
       chains.push(row);p.chains.push(row)
       connected+=legal.length-1+syn
     }
     tr.streak=connected>=2&&chains.length===2?tr.streak+1:0
     if(tr.follow>.052&&!p.formed&&tr.streak>=tr.formation&&roll()<.31){
       p.formed=t
       note(p,t,'发现',pick(['这手终于转起来了。','两只手都能打了，感觉这套成型了。','这套可以继续往下玩了。']),roll()<.68?'即时':'局后')
     }
     const hp=death?0:limit(Math.round((prev.hp||77)+(tr.heal||0)+11+int(16)-hits*2.65),9,100)
     tr.heal=0
     const mana=Math.round(limit(94-cost/budget(i,t)*68+int(25)-hits,0,100))
     if(death){
       const enemy=boss||weighted(hazards[z],roll()),reason=blast?'全场冲击':pick(['连续受击','走位失误','被包围','技能冷却'])
       let life=60+int(41)
       const last=[-15,-10,-5,0].map(sec=>{
         const hit=sec===0?life:Math.min(life-4,int(22))
         life-=hit
         return {sec,hp:life,mana:limit(mana-sec,0,100),hit,action:sec===0?'倒地':pick(['翻滚','撤退','施放','换位'])}
       })
       p.deaths.push({id:[id,i,t,p.deaths.length].join('-'),t,enemy,zone,reason,last})
       if(roll()<.4)note(p,t,'挫败',pick(['还没来得及躲就倒了。',enemy+'的这波攻击没看清。','想救人，自己先倒了。']),roll()<.7?'即时':'局后')
     }
     return {chains,dead:death,spent,s:{t,natural,fight,idle,engaged,missed,enemies,hits,hp,mana,paper,casts,zone,battleZone:zone,boss,level:w.level}}
   })
   let hitNo=0
   function award(type,from,to,chain){
     const base=Math.max(1,Math.round(chain.damage/chain.count))
     const bonus=Math.max(1,Math.round(base*(type==='湿电'?.5:.18)))
     chain.damage+=bonus;chain.bonus+=bonus
     run.team.push({t,type,from,to,chain:chain.id,base,bonus,actual:base+bonus,hit:'S'+id+'·'+t+'·'+(++hitNo),target:boss||weighted(hazards[z],roll())})
     if(type==='湿电'&&roll()<.17)note(run.players[to],t,'配合',people[from]+'铺水，我这边的电接上了。')
   }
   const live=run.players.filter(p=>!battle[p.id].dead&&battle[p.id].chains.length).map(p=>p.id)
   const wet=live.filter(i=>battle[i].chains.some(c=>c.names.some(n=>['消防栓','回南天'].includes(n))))
   for(const i of live){
     const chain=battle[i].chains.find(c=>c.names.some(n=>['电火花','闪电','等离子球'].includes(n)))
     const team=wet.filter(j=>j!==i)
     if(chain&&team.length&&roll()<.25)award('湿电',pick(team),i,chain)
   }
   if(live.length>1&&boss&&roll()<.7){
     const to=pick(live)
     award('集火',pick(live.filter(i=>i!==to)),to,pick(battle[to].chains))
   }
   for(const p of run.players){
     const i=p.id, tr=traits[i],{s,chains,dead}=battle[i]
     if(dead&&live.length&&roll()<.68){
       const from=pick(live);tr.down=4+int(7)
       run.team.push({type:'救援',from,to:i,t,bonus:0})
       if(roll()<.24)note(p,t,'配合',people[from]+'把我救起来了。','局后')
     }
     s.damage=sum(chains,c=>c.damage);s.dps=Math.round(s.damage/s.fight)
     s.kills=Math.round(s.damage/(168+t*6)*(.76+roll()*.55)*(boss?.2:1))
   }
   // Minute encounters are finite packs. The layout determines the same mob supply for each pair.
   const spawned=Math.round((46+.31*t)*w.pressure*(boss?.29:1))
   const demand=sum(battle,b=>b.s.kills)
   if(demand>spawned){
     const shares=battle.map(({s})=>({s,n:s.kills*spawned/demand}))
     for(const {s,n} of shares)s.kills=Math.floor(n)
     const extra=spawned-sum(battle,b=>b.s.kills)
     shares.sort((a,b)=>(b.n-b.s.kills)-(a.n-a.s.kills)).slice(0,extra).forEach(x=>x.s.kills++)
   }
   run.waves.push({t,zone,boss,spawned,killed:sum(battle,b=>b.s.kills),hits:sum(battle,b=>b.s.hits)})
   for(const p of run.players){
     const s=battle[p.id].s
     p.damage+=s.damage;p.kills+=s.kills
     if(boss){
       const share=.4+traits[p.id].aim*.24+roll()*.14
       const bonus=sum(battle[p.id].chains,x=>x.bonus)
       s.bossDamage=Math.round((s.damage-bonus)*share)+bonus
       bossHits[z]+=s.bossDamage
       applied[z]+=bonus
     }
     money(p,t,'战斗',2+int(5)+Math.min(9,Math.floor(s.kills*.36)),zone+' · 击杀 '+s.kills)
   }
   let victory=false
   if(ends[z]===t){
     const ratio=bossHits[z]/mapPower[z],alive=battle.filter(b=>!b.dead).length
     victory=ratio>=1&&alive>0
     run.bosses.push({t,start:t-2,bonusApplied:applied[z],zone,name:boss,level:w.level,seconds:victory?Math.round(180/ratio):180,win:victory,remain:victory?0:Math.max(1,Math.round(100*(1-ratio))),reason:victory?'击破':alive?'超时':'团灭',alive,hp:Math.round(mapPower[z]),damage:bossHits[z]})
   }
   const wiped=battle.every(x=>x.dead)
   if(wiped){run.minutes=t;run.endReason='团灭'}
   for(const p of run.players){
     const i=p.id,tr=traits[i]
     if(t===120||wiped)continue
     if(victory){
       money(p,t,'首领',20+z*5,boss)
       const offer=()=>{const list=new Set();while(list.size<3)list.add(draw(t,'Boss'));return [...list]}
       let offers=offer()
       if(p.coins>=36&&Math.max(...offers.map(n=>value(p,n,t)))<1.5&&roll()<.45){
         money(p,t,'重选',-36,offers.join(' / '),36);offers=offer()
       }
       const chosen=offers.map(n=>[n,value(p,n,t)+roll()*1.3]).sort((a,b)=>b[1]-a[1])[0][0]
       decide(p,grant(p,t,chosen,'Boss',offers),t)
     }else if(tr.next<=t){
       const price=gachaPrice(w.level)
       if(p.coins>=price){
         decide(p,grant(p,t,draw(t),'扭蛋'),t)
         tr.next=t+3+int(6)
       }else{
         money(p,t,'余额不足',0,'扭蛋机',price);tr.next=t+1+int(4)
         if(roll()<.055)note(p,t,'挫败',pick(['跑过来才发现还差一点钱。','又涨价了，攒下一抽有点久。']))
       }
     }
     if(!boss&&roll()<.044)decide(p,grant(p,t,draw(t,'野外'),'野外'),t)
     if(battle[i].s.hp<40&&p.coins>=24&&roll()<.19){money(p,t,'补给',-24,'恢复药水',24);tr.heal=32}
   }
   for(const p of run.players){
     const i=p.id,s=battle[i].s
     for(let h=0;h<2;h++){
       for(const m of gear[i][h]){
         if(m.issue==='错位'&&m.fixed==null&&m.equip<t){
           if(roll()<(m.hint!=null?.35:.079)){
             m.fixed=t
             if(roll()<.3)note(p,t,'发现','把'+m.name+'挪到弹体前面，试试这次。')
           }else if(t-m.equip===4){
             note(p,t,'挫败',m.name+' 装入 4 分钟仍错位。','推断')
             if(roll()<.44)note(p,t,'挫败','装了'+m.name+'，好像没效果。',roll()<.6?'即时':'局后')
           }
         }
       }
       arrange(i,h,t)
     }
     if(s.idle>=23&&!battle[i].dead)note(p,t,'发现','连续 '+s.idle+' 秒没有有效行动。','推断')
     if(t>5&&p.minutes[t-1].dps>0&&s.dps>p.minutes[t-1].dps*1.4&&roll()<.055)note(p,t,'爽点','这一波清得好快！')
     p.minutes.push({...s,...snapshot(p,t,battle[i].spent),coins:p.coins})
     if(t%5===0||wiped){
       const a=p.minutes.slice(-(t%5||5)),row={...p.minutes[t]}
       for(const key of ['damage','fight','kills','engaged','casts','missed','hits','enemies'])row[key]=sum(a,x=>x[key])
       row.dps=Math.round(row.damage/row.fight)
       row.idle=Math.max(...a.map(x=>x.idle));row.battleZone=a[Math.floor(a.length/2)].zone
       p.steps.push(row)
     }
   }
   if(wiped)break
 }
 for(const p of run.players){
   const quiet=feedback()<.06
   const share=.46+feedback()*.54
   if(quiet)p.formed=null
   p.notes=p.notes.filter(n=>n.source==='推断'||(!quiet&&(n.t===p.formed||feedback()<share)))
   if(!quiet){
     const attempts=p.choices.filter(x=>x.decision==='留包'&&x.options.length&&x.reason!=='重复模块')
     const alt=attempts[Math.floor(feedback()*attempts.length)]
     if(alt&&feedback()<.55){
       const msg={'法力预算不足':'想换上'+alt.name+'，但手里的组合已经很吃蓝了。','剩余时间短':'拿到'+alt.name+'时已经快结束，来不及试。'}
       note(p,alt.t,msg[alt.reason]?'挫败':'发现',msg[alt.reason]||'考虑过换成'+alt.name+'，还是更喜欢手上的搭配。','局后')
     }
     const donated=p.loot.find(x=>x.giftFrom!=null&&x.active!=null)
     if(donated&&feedback()<.37)note(p,donated.active,'配合',people[donated.giftFrom]+'给的'+donated.name+'正好能用上。','局后')
   }
   p.notes.sort((a,b)=>a.t-b.t)
   p.formedStatus=quiet?'未评价':p.formed!=null?'已成型':feedback()<.72?'未成型':'未评价'
   const end=p.minutes.at(-1)
   const scores=tags.map((list,k)=>[labels[k],sum([...end.left,...end.right],n=>list.includes(n)?n===end.core?2:1:0)])
   scores.sort((a,b)=>b[1]-a[1])
   p.build=scores[0][1]>=2?scores[0][0]:'混合试验'
   p.buildTies=scores.filter(x=>x[1]===scores[0][1]&&x[1]>=2).map(x=>x[0])
   p.selfBuild=quiet||feedback()<.18?'':feedback()<.35?p.intent:p.build
   if(quiet)p.intent=''
   for(const n of p.notes)if(n.source!=='推断'&&feedback()<.32)n.intent=p.intent
 }
 return run
}
export const all=Array.from({length:32},(_,i)=>simulate(32-i))
