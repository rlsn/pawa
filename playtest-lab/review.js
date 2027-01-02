const sum=a=>a.reduce((n,x)=>n+x,0)
const median=a=>{const s=a.filter(Number.isFinite).sort((a,b)=>a-b);return !s.length?null:(s[Math.floor((s.length-1)/2)]+s[Math.floor(s.length/2)])/2}
const pad=n=>n>1e11?new Date(n+8*3600000).toISOString().slice(5,19).replace('T',' '):String(n).padStart(2,'0')
const runName=r=>r.live?pad(r.id):'第 '+pad(r.id)+' 场'
const duration=r=>r.capture?r.capture.seconds+' 秒':r.minutes+' 分钟'
const drawlist=r=>r.players.flatMap(p=>p.loot.filter(a=>a.source==='扭蛋'))
const golds=r=>drawlist(r).filter(a=>a.rarity==='传说').length
const downs=r=>sum(r.players.map(p=>p.deaths.length))
const vs=r=>r.version==='B'?'blue':'purple'
const runpick=(c,r)=>c.sel('rid',c.runs.map(v=>[v.id,runName(v)+' · '+v.version]),r.id)
const labels=r=>r.players[0].steps.map(v=>v.t+'′')
const choose=(c,r,k)=>r.players.map((p,i)=>({name:p.name,color:c.colors[i],values:p.steps.map(s=>s[k])}))
const time=t=>t==null?'未标记':t+'′'
const toPins=a=>a.map(x=>[x.rid,x.pid,x.t].join(':')).join(',')
function mini(samples,i,color){
 if(!samples.length)return ''
 const max=Math.max(...samples),min=Math.min(...samples),w=90
 const points=samples.map((v,k)=>[4+82*k/(samples.length-1||1),max===min?17:29-(v-min)/(max-min)*23])
 if(points.length===1)points.push([86,17])
 const d=points.map(([x,y],i)=>i?'L'+x+','+y:'M'+x+','+y).join(' ')
 return `<svg class="mini" viewBox="0 0 90 38" aria-hidden="true"><defs><linearGradient id="s${i}" x1="0%" x2="0%" y1="0%" y2="100%"><stop stop-color="${color}" stop-opacity=".21"/><stop offset="1" stop-color="${color}" stop-opacity="0"/></linearGradient></defs><path d="${d}V38H4Z" fill="url(#s${i})"/><path stroke="${color}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" fill="none" d="${d}"/></svg>`
}
function summary(c){
 const {runs,icon,num}=c
 const players=runs.flatMap(r=>r.players)
 const rows=[
 ['对局总时长','Clock3',sum(runs.map(r=>(r.capture?.seconds??r.minutes*60)))/(c.isLive?60:3600),c.isLive?'分钟':'小时',num(sum(runs.map(r=>r.capture?.observedSeconds??r.minutes*60*r.players.length))/(c.isLive?60:3600))+(c.isLive?' 玩家分钟':' 玩家小时'),'orange',runs.map(r=>(r.capture?.seconds??r.minutes*60)/3600).reverse().map((s,i,a)=>sum(a.slice(0,i+1))),'累计试玩小时'],
 ['成型时间中位数','Target',median(players.map(p=>p.formed)),'分钟',players.filter(p=>p.formed!=null).length+' / '+players.length+' 人局已标记','blue',runs.map(r=>median(r.players.map(p=>p.formed))).filter(Number.isFinite).reverse(),'各场成型时间中位数'],
 ['扭蛋出金','Gem',sum(runs.map(golds)),'次',num(sum(runs.map(r=>drawlist(r).length)))+' 抽 · 出金率 '+c.pct(sum(runs.map(golds)),sum(runs.map(r=>drawlist(r).length))),'purple',runs.map(golds).reverse(),'各场出金数'],
 ['团队协作','Users',sum(runs.map(r=>r.team.length)),'次','含救援 '+sum(runs.map(r=>r.team.filter(x=>x.type==='救援').length))+' 次','green',runs.map(r=>r.team.length).reverse(),'各场协作次数']]
 return `<div class="metrics" style="--count:4">${rows.map(([title,ic,val,unit,foot,tone,series,hint],i)=>`<button class="panel kpi" title="${hint}，查看明细" ${c.on(()=>c.go(['replay','growth','economy','team'][i]))}>
 <div class="statlabel"><span class="ticon ${tone}">${icon(ic,18)}</span>${title}</div>
 <div class="knum">${num(val)} <span>${unit}</span></div><div class="muted tiny">${foot}</div>${mini(series,i,['#f76a32','#4384eb','#9766df','#0ca884'][i])}</button>`).join('')}</div>`
}
function moments(c,r){
 const decisions=r.players.flatMap(p=>p.loot.filter(m=>m.source==='扭蛋').map(item=>({p,item})))
 const draw=decisions.sort((a,b)=>a.item.t-b.item.t)
 const {p,item}=draw.find(o=>o.item.rarity==='传说')||draw.find(o=>o.item.rarity==='史诗')||draw[0]||{}
 const coop=r.team.filter(e=>e.bonus>0).sort((a,b)=>b.bonus-a.bonus)[0]
 const levels=r.players.flatMap(p=>c.growth(p).map(e=>({...e,p}))).sort((a,b)=>b.delta-a.delta)
 const grow=levels.find(e=>e.sustained)||levels[0]
 const last=r.players.flatMap(p=>p.deaths.map(d=>({...d,p}))).sort((a,b)=>b.t-a.t)[0]
 const gift=item?.giftTo==null?null:r.players[item.giftTo]
 const use=gift?gift.loot.find(x=>x.uid===item.uid):item
 const boss=r.bosses.at(-1)
 return [
  ...(r.live?r.players.flatMap(p=>p.notes.map(n=>[n.t,p.id,'note','blue',p.name+' · '+c.esc(n.type),c.esc(n.source)+'标记'])).slice(0,3):[]),
  item&&[item.t,p.id,'Gem','gold',p.name+'抽到'+item.rarity+'模块',item.name+' · '+(gift?'转赠'+gift.name+' · ':'')+(use?.active==null?'无命中记录':(use.active-item.t)+' 分钟后生效')],
  coop&&[coop.t,coop.to,'Zap','blue',coop.type+'联动 +'+coop.bonus+' 伤害',r.players[coop.from].name+' 铺垫 → '+r.players[coop.to].name+' 触发'],
  grow&&[grow.t,grow.p.id,'TrendingUp','green',grow.p.name+' · '+grow.kind+' +'+grow.delta,'相邻 5 分钟窗口 · '+(grow.sustained?'后续同类窗口仍有提升':'需结合战况核对')],
  last?[last.t,last.p.id,'Skull','red',last.p.name+'在'+last.zone+'倒地',last.enemy+' · '+last.reason]:boss&&[boss.t,0,'Swords','blue',boss.name+' · '+boss.reason,'全队无倒地 · '+boss.seconds+' 秒']
 ].filter(Boolean).sort((a,b)=>a[0]-b[0])
}
export function overview(c){
 const {badge,btn,icon,runs,s}=c
 const r=runs.find(v=>v.id===s.rid)||runs[0]
 const metric=['hp','mana','dps'].includes(s.metric)?s.metric:r.live&&!r.players.some(p=>p.damage>0)?'hp':'dps'
 const unit=metric==='dps'?'':'%'
 const keys=moments(c,r)
 if(!keys.length)keys.push([0,0,'clock','blue','开局装配','当前没有更多关键事件'])
 c.report=()=>report(c,r,keys)
 const pool=s.result?runs.filter(v=>v.bosses.at(-1)?.win===(s.result==='ok')):runs
 const pos=Math.min(Math.max(0,Math.ceil(pool.length/5)-1),s.pos||0)
 const controls=`<div class="row">${runpick(c,r)}${c.tabs('metric',[['dps','秒伤'],['hp','血量'],['mana','法力']],metric)}</div>`
 const trajectory=c.card('全队成长轨迹 · '+runName(r),`<div class="between muted tiny" style="margin-bottom:9px">${metric==='dps'?'有效秒伤 · 每 5 分钟战斗均值':metric==='hp'?'剩余生命值（%）':'剩余法力（%）'}<span>点击曲线回看该时刻</span></div>
 ${c.line(choose(c,r,metric),labels(r),{unit,height:224,onPoint:(i,pid)=>c.jump(r.id,pid,r.players[pid].steps[i].t)})}`,controls)
 const insights=c.card('关键时刻 · '+runName(r),`<div class="keylist">${keys.map(([t,pid,ic,tone,title,desc])=>`<button type="button" class="keyrow" ${c.on(()=>c.jump(r.id,pid,t))}><span class="ticon ${tone}">${icon(ic,18)}</span><div class="flex1"><div class="khead">${title}</div><div class="tiny muted">${desc}</div></div><span class="stamp">${t}′</span></button>`).join('')}</div>`,btn(runName(r)+' 复盘 '+icon('arrow',14),()=>c.jump(r.id,keys[0][1],keys[0][0]),'small ghost accent'))
 const roster=p=>`<div class="roster" title="${p.map(q=>q.name).join('、')}">${p.map(q=>c.avatar(q.id)).join('')}</div>`
 const list=pool.slice(pos*5,pos*5+5).map(v=>[
   btn(icon('CirclePlay',16)+' '+runName(v),()=>c.jump(v.id,0,0),'small ghost'),v.date,badge('版本 '+v.version,vs(v)),roster(v.players),
   time(median(v.players.map(p=>p.formed))),`<span class="row">${icon('gem',15)} ${golds(v)}</span>`,v.team.length,downs(v),!v.bosses.length?badge('未记录'):v.bosses.at(-1).win?badge('击败','green'):badge('未击败','red'),
   btn('对比',()=>c.go('compare',{rid:v.id,pid:0}),'small ghost accent')])
 const head=['场次','日期','版本','玩家','成型中位数','出金','协作','倒地','末位首领','']
 c.exportData([head.slice(0,-1),...pool.map(v=>[v.id,v.date,v.version,v.players.length,median(v.players.map(p=>p.formed)),golds(v),v.team.length,downs(v),!v.bosses.length?'未记录':v.bosses.at(-1).win?'击败':'未击败'])])
 const pages=`<div class="between" style="margin-top:12px"><span class="tiny muted">共 ${pool.length} 场</span><div class="row">${Array.from({length:Math.ceil(pool.length/5)},(_,i)=>btn(i+1,()=>c.set({pos:i}),i===pos?'primary small':'small')).join('')}</div></div>`
 const history=c.card('试玩记录',c.table(head,list)+pages,c.sel('result',[['','全部战果'],['ok','击败末位首领'],['no','未击败末位首领']],''))
 if(c.isLive&&s.rid)c.viewState={rid:r.id}
 return summary(c)+highlight(c,r,diagnosis(c,r))+'<div class="widegrid">'+trajectory+insights+'</div>'+alertsSummary(c,r)+history
}
function diagnosis(c,r){
 const paired=!r.live&&c.all.find(x=>x.id!==r.id&&x.seed===r.seed)
 const rate=x=>x.bosses.length?x.bosses.filter(b=>b.win).length/x.bosses.length:null
 const metrics=[['倒地',p=>p.deaths.length,'次'],['购买受阻',p=>p.ledger.filter(e=>e.kind==='余额不足').length,'次'],['耗蓝超限',p=>p.loot.filter(x=>x.issue==='缺蓝').length,'件'],['装反',p=>p.loot.filter(x=>x.issue==='错位').length,'件'],['成型时间',p=>p.formed,'分钟']]
 const out=[]
 const say=(score,title,body,task,pid,t,ref='')=>out.push({score,title,body,task,pid,t,ref})
 if(paired){
  const lost=r.bosses.filter(b=>!b.win),missed=lost.filter(b=>paired.bosses.find(x=>x.name===b.name)?.win)
  const diff=Math.round((rate(paired)-rate(r))*100)
  if(lost.length){
   const b=missed[0]||lost[0]
   const pid=r.players.find(p=>p.deaths.some(d=>d.t>=b.start&&d.t<=b.t))?.id||0
   say(lost.length===r.bosses.length?100:diff/10+2,'首领战失利 '+lost.length+' / '+r.bosses.length+' 次',b.name+' · '+b.reason+'，剩余 '+b.remain+'%。同种子第 '+paired.id+' 场胜率 '+c.pct(paired.bosses.filter(x=>x.win).length,paired.bosses.length)+'，本场 '+c.pct(r.bosses.length-lost.length,r.bosses.length)+'。','复测「'+b.name+'」前的装备、首领有效扣血和同时倒地人数，分开判断超时与团灭。',pid,b.t,missed.length?'对照场击败了 '+missed.map(x=>x.name).join('、'):'同种子也未通过这些首领，需换队验证。')
  }
  for(const p of r.players)for(const [k,f,unit] of metrics){
    const v=f(p),other=f(paired.players[p.id]),history=c.all.filter(x=>x.id<r.id).map(x=>f(x.players[p.id])).filter(Number.isFinite)
    if(!Number.isFinite(v)||!Number.isFinite(other)||v<=other)continue
    const mid=median(history)
    const m=p.loot.find(m=>m.issue===(k==='装反'?'错位':'缺蓝'))
    const t=k==='倒地'?p.deaths[0]?.t:k==='成型时间'?p.formed:k==='购买受阻'?p.ledger.find(e=>e.kind==='余额不足')?.t:m?.equip
    const task=k==='倒地'?'对齐首次倒地与首领时间窗，核对前 15 秒受击和救援。':k==='成型时间'?'核对首次连续命中与自报成型之间的延迟，并记录当时仍缺哪张牌。':k==='购买受阻'?'对照首次购买失败前后的余额、价格和自愿留钱理由。':k==='装反'?'只改装配方向提示，复测提示曝光后的首个合法出手机会。':'在装入前展示左右手预算差，复测裸弹超限和降级施放。'
    say((v-other)/Math.max(1,other,mid||0)+(mid!=null&&v>mid?1:0),p.name+' · '+k+' '+v+' '+unit,'同种子第 '+paired.id+' 场为 '+other+' '+unit+'。'+(mid==null?'没有更早的个人记录。':'此前 '+history.length+' 场有记录的中位数为 '+mid+' '+unit+'。'),task,p.id,t??0,'同一地图仍有起手、抽取与行动差异，不能归因于版本。')
  }
 }
 if(r.live){
   const cap=r.capture
   const blocked=r.players.flatMap(p=>p.attempts.filter(a=>!a.count&&a.opportunities).map(a=>({a,p})))
   if(blocked.length){const {a,p}=blocked[0];say(2,p.name+' · '+a.hand+'施放受阻',a.reason+'，本场共 '+sum(blocked.map(x=>x.a.opportunities))+' 次失败尝试。','保持同一套装配，复测当前法力与次数不足时的表现。',p.id,a.t)}
   const last=r.players.flatMap(p=>p.notes.map(n=>({p,n}))).sort((a,b)=>b.n.t-a.n.t||(b.n.ms||0)-(a.n.ms||0))[0]
   if(last)say(1,last.p.name+' · '+last.n.type,last.n.source+'标记 '+last.n.t+'′，可在复盘中核对当时双手。','结合当事人的局后自评，确认触发标记的具体行动。',last.p.id,last.n.t)
   if(cap.partial)say(5,'记录存在缺口','已接收 '+cap.batches+' 批，缺 '+cap.missing+' 批，客户端丢弃 '+cap.lost+' 条。','优先复核采集完整性，跳过缺失区间。',0,0)
 }
 if(!out.length)say(0,'本场倒地 '+downs(r)+' 次 · '+r.bosses.length+' 次首领结算',r.live?'实机记录暂不跨场识别同一人。':'本场没有高于同种子对照的已记录风险项。','保留本场作为对照，核对首次成型前的双手配置与局后评价。',0,0)
 const x=out.sort((a,b)=>b.score-a.score)[0]
 const missing=r.players.filter(p=>p.formedStatus==='未评价').length
 x.limit=(paired&&paired.minutes!==r.minutes?'两场分别持续 '+r.minutes+' / '+paired.minutes+' 分钟，累计数量受局长影响。':'')+(x.ref||'')+' 成型未评价 '+missing+' / '+r.players.length+' 人。'+(r.live?'缺少可配对种子、跨局身份及逐链有效扣血。':'参考全部模拟历史，不受顶部场次筛选影响。')
 return x
}
function highlight(c,r,x){
 const cap=r.capture
 const scope=cap?`<p class="tiny muted">${cap.active?'记录中':cap.ended?'已结束':'尾段未确认'} · ${cap.seconds} 秒 · ${cap.events} 条事件 · 覆盖 ${c.pct(cap.observedSeconds,cap.expectedSeconds)} 在场人秒 · 缺批 ${cap.missing} · 丢弃 ${cap.lost} · ${cap.catalogMatch?'配置匹配':'配置待核对'}</p>`:''
 return c.card(runName(r)+' · 优先复查',`<div class="focus3"><div><strong>${c.esc(x.title)}</strong><p>${c.esc(x.body)}</p>${scope}</div><div>${c.esc(x.task)}<p class="tiny muted">${c.esc(x.limit)}</p></div></div>`,c.btn('核对 '+x.t+'′ '+c.icon('arrow',14),()=>c.jump(r.id,x.pid,x.t),'small accent'))
}
function report(c,r,keys){
 const x=diagnosis(c,r)
 const gold=drawlist(r).filter(m=>m.rarity==='传说')
 const allLoot=r.players.flatMap(p=>p.loot)
 const modifiers=c.mods.filter(m=>m.type==='修饰').map(m=>m.name)
 const equipped=allLoot.filter(m=>modifiers.includes(m.name)&&m.equip!=null)
 const eligible=equipped.filter(m=>m.equip<r.minutes&&(m.removed==null||m.removed>m.equip))
 const slow=eligible.filter(m=>m.active!=null)
 const gap=slow.map(m=>m.active-m.equip)
 const share=sum(r.players.map(p=>p.damage))
 const markList=r.players.flatMap(p=>p.notes.map(n=>({...n,pid:p.id}))).sort((a,b)=>a.t-b.t)
 const rosters=r.players.map(p=>[p.name,p.build,p.formed==null?p.formedStatus:time(p.formed),c.pct(p.damage,share),p.deaths.length+' 次'])
 const evidence=[x.title+'。'+x.body,x.limit,...(r.live?['当前为实机采集，记录 '+r.capture.events+' 条事件，'+r.players.length+' 个席位。','首领结算 '+r.bosses.length+' 次，倒地 '+downs(r)+' 次，救援 '+r.team.filter(e=>e.type==='救援').length+' 次。']: [
   '扭蛋 '+drawlist(r).length+' 抽，传说 '+gold.length+' 个，其中 '+gold.filter(x=>x.active!=null).length+' 个由抽取者实际用出。',
   '装入 '+equipped.length+' 个修饰器，'+slow.length+' 个观测到命中，'+(eligible.length-slow.length)+' 个有后续分钟但未命中，'+(equipped.length-eligible.length)+' 个观察不足。'+(gap.length?'首次有效命中的中位等待为 '+median(gap)+' 分钟。':''),
   '湿电联动 '+r.team.filter(e=>e.type==='湿电').length+' 次，完成救援 '+r.team.filter(e=>e.type==='救援').length+' 次。全队累计倒地 '+downs(r)+' 次。'
 ])]
 const title=runName(r)+(r.live?' · ':'')+'试玩报告 · '+(r.live?c.sourceKey==='test'?'联机测试房':'普通联机房':'模拟')
 const task=x.task
 const md=['# '+title,r.date+' · 版本 '+r.version+' · 飞升 '+r.difficulty+' · '+duration(r),'## 本场观察',...evidence,'## 团队成员',...rosters.map(([p,b,t,d,f])=>p+' · '+b+' · 成型 '+t+' · 伤害占比 '+d+' · 倒地 '+f),'## 关键时刻',...keys.map(([t,,, ,a,b])=>t+'′ '+a+' · '+b),'## 试玩标记 · '+c.noteFilter,...markList.map(n=>n.t+'′ '+c.people[n.pid]+' · '+n.source+' · '+n.type+' · '+n.text),'## 下次复测',task,'本场仅作为观察线索，详情受标记筛选影响。'].join('\n\n')
 const d=c.modal(title,`<div class="stack">
  <div class="between"><span class="muted">${r.date} · 版本 ${r.version} · ${duration(r)}</span>${c.badge(r.players.length+' 人','blue')}</div>
  <div class="inset">${evidence.join('<br>')}</div>
  ${c.table(['玩家','构筑','成型','伤害占比','倒地'],rosters)}
  <div><h3>关键时刻</h3>${keys.map(([t,pid,ic,tone,a,b])=>`<button class="evtmain" data-moment="${t},${pid}">${c.badge(t+'′',tone)} ${a}　${c.icon('arrow',14)}</button>`).join('')}</div>
  <details><summary>标记 · ${c.noteFilter} · ${markList.length} 条</summary>${markList.map(n=>`<p style="margin:9px 0">${c.badge(n.t+'′ '+c.people[n.pid])} ${c.esc(n.source)} · ${c.esc(n.type)} · ${c.esc(n.text)}</p>`).join('')}</details>
  <div class="inset"><h3>下次复测建议</h3>${task}</div>
  <div class="between"><button id="report-vs" class="btn">多场对比</button><button id="report-save" class="btn">${c.icon('download')} 导出报告</button><button id="report-plan" class="btn primary">转为实验草稿 ${c.icon('arrow')}</button></div></div>`)
 d.querySelectorAll('[data-moment]').forEach(b=>b.onclick=()=>{const [t,pid]=b.dataset.moment.split(',').map(Number);c.jump(r.id,pid,t)})
 d.querySelector('#report-vs').onclick=()=>c.go('compare',{rid:r.id,pid:x.pid,t:x.t})
 d.querySelector('#report-save').onclick=()=>c.download(md,'PAWA-试玩报告-'+r.id+'.md','text/markdown;charset=utf-8')
 d.querySelector('#report-plan').onclick=()=>c.go('versions',{draft:{title:'第 '+r.id+' 场 · '+x.title,hypothesis:x.body,change:x.task,check:task,result:evidence[1],scope:title,status:'待复测'}})
}
function events(r,p){
 const out=[]
 const add=(t,group,title,desc,tone='',item='')=>out.push({t,group,title,desc,tone,item})
 for(const x of p.loot){
   if(x.source!=='初始')add(x.t,'掉落',x.source+' · '+x.name,x.rarity+(x.cost?' · 花费 '+x.cost+' 金币':'')+' · '+x.reason+(x.offers.length?' · 候选 '+x.offers.join(' / '):''),x.rarity==='传说'?'gold':'blue',x.uid)
   if(x.equip!=null&&x.equip>0){
    add(x.equip,'装配',x.hand+'装入 '+x.name,(x.issue||'等待下一次施放')+(x.hint!=null?' · 已曝光提示':''),x.issue?'orange':'blue',x.uid)
    if(x.fixed!=null)add(x.fixed,'装配',x.name+' · '+(x.issue==='错位'?'修正顺序':'法力已足够'),'装入后 '+(x.fixed-x.equip)+' 分钟','green',x.uid)
    if(x.active!=null)add(x.active,'装配',x.name+' 首次生效','首次命中 · 装入后 '+(x.active-x.equip)+' 分钟','green',x.uid)
   }
   if(x.empty!=null)add(x.empty,'装配',x.name+' · 使用次数耗尽',x.hand,'orange',x.uid)
   if(x.removed!=null)add(x.removed,'装配','卸下 '+x.name,x.hand+(x.active==null?r.live?' · 无逐链结算':' · 未生效':''),'',x.uid)
 }
 for(const a of p.attempts||[])if(a.reason!=='完整'&&a.reason!=='无出手'&&(r.live||a.reason!=='降级'||!a.hit))add(a.t,'施法',a.hand+' · '+a.reason,(a.names?.join(' → ')||a.reasons.join(' / '))+' · 施放 '+a.count+' / '+a.opportunities,'blue')
 for(const b of p.blockers||[])add(b.t,'施法',b.hand+' · '+['','等待回蓝','预算超限','跳过后降级','次数用尽','空手或条件未满足'][b.status],b.names.join(' → ')+' · '+b.count+(b.status===1?' 次自动重试，不计入失败':' 次')+(b.needed!=null&&b.needed>=0?' · 需要 '+b.needed+' / 当时可用 '+b.mana:''),'orange')
 for(const d of p.deaths)add(d.t,'战斗',d.enemy+' · 倒地',d.zone+' · '+d.reason,'red')
 for(const b of r.bosses)add(b.t,'战斗',b.name+' · '+b.reason,b.zone+' · '+b.seconds+' 秒 · 剩余 '+b.remain+'%',b.win?'green':'red')
 for(const x of p.ledger)if(x.kind==='余额不足')add(x.t,'经济',x.kind,(x.purpose||'')+' · 余额 '+x.balance+' / 需要 '+x.price,'orange')
 for(const e of r.team.filter(x=>x.from===p.id||x.to===p.id))add(e.t,'配合',e.type+' · '+r.players[e.from].name+' → '+r.players[e.to].name,e.mod|| (e.bonus?e.target+' · '+e.base+' + '+e.bonus+' = '+e.actual:'完成救援'),'blue',e.uid)
 for(const n of p.notes)add(n.t,'标记',n.type+' · '+n.source,n.text,n.type==='挫败'?'red':'purple')
 if(p.formed!=null)add(p.formed,'装配','标记成型',p.minutes[p.formed].core+' · 当时左手弹体','green')
 return out.sort((a,b)=>a.t-b.t)
}
export function replay(c){
 const {s,runs,sel,card,btn,badge,icon,esc}=c
 const r=runs.find(v=>v.id===s.rid)||runs[0]
 const p=r.players[s.pid]||r.players[0],t=Number.isInteger(s.t)&&s.t>=0&&s.t<=r.minutes?s.t:Math.min(r.minutes,60),f=p.minutes[t],k=['dps','paper','mana','hp','coins'].includes(s.kind)?s.kind:'dps'
 const at=minute=>c.set({rid:r.id,pid:p.id,t:Math.max(0,Math.min(r.minutes,minute)),listPage:0})
 const notes=p.notes.filter(n=>n.source===(c.shared?'团队':'本机'))
 const full=events(r,p),filtered=full.filter(e=>!s.filter||e.group===s.filter)
 const near=filtered.filter(e=>e.t===t)
 const next=filtered.find(e=>e.t>t)?.t,prev=filtered.filter(e=>e.t<t).at(-1)?.t
 const roster=r.players.map((q,i)=>`<button class="slot" aria-pressed="${i===p.id}" style="--color:${c.colors[i]}" ${c.on(()=>c.set({pid:i,listPage:0}))}>${c.avatar(i)}<span>${q.name}<small>${s.endBuild?'终局 · '+q.build:q.minutes[t].core}</small></span><strong>${q.minutes[t].observed===false?'—':q.minutes[t][k]??'—'}${['hp','mana'].includes(k)?'%':''}</strong></button>`).join('')
 const input=`<div class="timecontrol">${btn(icon('left'),()=>at(prev??0),'small')}<b>${t}′</b><input id="scrub" type="range" min="0" max="${r.minutes}" step="1" value="${t}" aria-label="复盘分钟" ${c.on(e=>{e.target.previousElementSibling.textContent=e.target.value+'′'},'input')} ${c.on(e=>at(+e.target.value),'change')}><small class="muted">${r.minutes}′</small>${btn(icon('next'),()=>at(next??r.minutes),'small')}</div>`
 const top=card(runpick(c,r)+'<span class="muted tiny">'+r.date+' · 飞升 '+r.difficulty+'</span>',`<div class="between" style="margin-bottom:10px"><span class="muted tiny">当前单分钟 · 秒伤按战斗秒数计算</span>${c.tabs('endBuild',[[false,'当前左手核心'],[true,'终局构筑']],false)}</div><div class="slots">${roster}</div>${c.line(r.players.map(q=>({name:q.name,values:q.minutes.map(x=>x[k])})),p.minutes.map(x=>x.t+'′'),{selected:t,height:190,onPoint:(i,seat)=>c.set({pid:seat,t:i,listPage:0})})}${input}`,c.tabs('kind',[['dps','有效秒伤'],...(r.live?[]:[['paper','理论秒伤']]),['mana','法力'],['hp','血量'],['coins','金币']],'dps'))
 const rows=items=>items.map(e=>`<div class="evt"><button ${c.on(()=>at(e.t))} class="evtmain"><span class="muted">${e.t}′</span>${badge(e.group,e.tone)}<span class="flex1"><b>${esc(e.title)}</b><small>${esc(e.desc)}</small></span></button>${e.item?btn(icon('ArrowUpRight',15),()=>c.go('life',{uid:e.item}),'ghost small'):''}</div>`).join('')||'<div class="empty">这个时间点没有匹配事件</div>'
 const cards=hand=>f[hand].map((item,i)=>btn(c.mod(item),()=>c.go('life',{uid:f[hand+'Ids'][i]}),'small')).join('<span class="muted">→</span>')
 const stuck=p.loot.filter(item=>item.equip!=null&&item.equip<=f.t&&(item.active==null||item.active>f.t)&&(item.removed==null||item.removed>f.t))
 const hands=card(c.who(p.id)+' <small class="muted"> '+f.t+'′ 快照 · '+f.zone+'</small>',`<div class="stack"><div class="row">左手　${cards('left')}</div><div class="row">右手　${cards('right')}</div>
 <div class="row">${stuck.length?stuck.map(x=>badge(x.name+' · '+(x.issue&&(!x.fixed||x.fixed>t)?x.issue:r.live?'缺少逐链结算':'尚无命中'),'orange')).join(''):badge(r.live?'以实机快照为准':'已装模块均生效','green')}${badge(p.formed!=null&&f.t>=p.formed?'已标记成型':'尚未标记成型')}</div>
 <div class="inset between">${[['血量',f.hp+'%'],['法力',f.mana+'%'],['金币',f.coins],['单分钟秒伤',f.dps]].map(([a,b])=>`<div><div class="muted tiny">${a}</div><strong>${f.observed===false?'—':b??'—'}</strong></div>`).join('')}</div>
 <div class="tiny muted">${r.live?'实机批次按分钟汇总，末分钟可能不足 60 秒。':'先结算前一分钟的战斗，再更新手牌。'}点击模块追踪实物，左右箭头切换筛选后的事件。</div>
 <div class="row">${btn('前 5′',()=>at(t-5),'small')}${btn('后 5′',()=>at(t+5),'small')}${c.pinBtn(r.id,p.id,t)}${btn('多场对比',()=>c.go('compare',{rid:r.id,pid:p.id,t}),'small')}${btn('事件前后',()=>c.go('compare',{slots:toPins([slot(r,p.id,Math.max(0,t-1)),slot(r,p.id,Math.min(r.minutes,t+1))]),align:'pin',vsCenter:t}),'small')}${btn('同队对照',()=>c.go('compare',{slots:toPins(r.players.map(q=>({rid:r.id,pid:q.id,t}))),align:'pin'}),'small')}</div></div>`,btn(icon('plus',14)+' 标记',()=>c.mark(r.id,p.id,t),'small'))
 const exact=card(t+'′ · 发生了什么',near.length?rows(near):`<div class="muted">此刻没有匹配事件，附近的记录</div>${rows(filtered.slice().sort((a,b)=>Math.abs(a.t-t)-Math.abs(b.t-t)).slice(0,3))}`)
 const page=Math.max(0,Math.min(s.listPage||0,Math.ceil(filtered.length/8)-1))
 const list=card(p.name+'的事件记录 · '+filtered.length,rows(filtered.slice(page*8,page*8+8))+`<div class="row" style="margin-top:10px">${Array.from({length:Math.ceil(filtered.length/8)},(_,i)=>btn(i+1,()=>c.set({listPage:i}),'small '+(page===i?'primary':''))).join('')}</div>`,c.tabs('filter',['','掉落','装配','战斗','施法','经济','配合','标记'].map(x=>[x,x||'全部']),''))
 const own=notes.length?card(c.shared?'团队标记':'我的标记',notes.map(n=>`<div class="evt"><button class="evtmain" ${c.on(()=>at(n.t))}>${n.t}′ ${badge(esc(n.type),'purple')} ${esc(n.text)} ${esc(n.author||"")}</button>${btn('删除',()=>c.removeMark(n.key),'small ghost')}</div>`).join('')):''
 c.exportData([['场次','版本','玩家','分钟','类别','事件','详情'],...filtered.map(e=>[r.id,r.version,p.name,e.t,e.group,e.title,e.desc])])
 const used=p.chains.filter(x=>x.t===t)
 const ledger=p.ledger.filter(x=>x.t===t)
 const shots=(p.attempts||[]).filter(a=>a.t===t)
 const blocking=(p.blockers||[]).filter(a=>a.t===t)
 const detail=card(t+'′ · 结算明细',`<div class="stack"><div class="between">${badge('战斗 '+(f.fight??'—')+' 秒')}${badge('有效行动 '+(f.engaged??'—')+' 秒','green')}${r.live?'':badge('空窗最长 '+f.idle+' 秒','orange')+badge('目标先亡 '+f.missed+' 次')}${badge('击杀 '+(f.kills??'—')+' 个')}</div>
 ${blocking.length?c.table(['手别','引擎记录','首组门槛','可用蓝量','跳过模块','次数'],blocking.map(a=>[a.hand,['','等待回蓝 · 自动轮询','整手超限','降级施放','用尽','空手或条件未满足'][a.status],a.needed??'—',a.mana??'—',a.names.join(' → ')||'—',a.count])):''}
 ${shots.length?c.table(['手别','施放 / 尝试','状态','整手耗蓝 / 上限',r.live?'轨迹或跳过组':'跳过的实物','命中'],shots.map(a=>[a.hand,a.count+' / '+a.opportunities,a.reason,(a.mana??'—')+' / '+(a.budget??'—'),r.live?a.names.join(' → '):a.skipped.map((id,i)=>btn(p.loot.find(x=>x.uid===id)?.name+' · '+a.reasons[i],()=>c.go('life',{uid:id}),'small')).join(' '),r.live?(a.hits?c.num(a.estimate)+' 估算伤害':'未确认'):a.hit?'是':'否'])):''}
 ${r.live?'<div class="muted">实机按施法轨迹聚合。上报命中估算不计入逐链有效伤害，战斗秒数按施放与受击间隔估计。</div>':used.length?c.table(['手别','实际命中链','施放次数','有效伤害','其中团队加成'],used.map(x=>[x.hand,x.names.join(' → '),x.count,c.num(x.damage),x.bonus])):'<div class="muted">本分钟没有有效命中</div>'}
 <div class="row">${ledger.map(x=>badge(x.kind+' '+(x.delta>0?'+':'')+x.delta+' · 余额 '+x.balance)).join('')}</div></div>`,btn('体验标记',()=>c.go('experience',{rid:r.id,pid:p.id}),'small'))
 c.viewState={rid:r.id,pid:p.id,t}
 return top+'<div class="grid2">'+hands+exact+'</div>'+detail+own+list
}

const between=(n,a,b,d=a)=>Number.isInteger(n)&&n>=a&&n<=b?n:d
const readSlots=s=>typeof s==='string'?s.split(',').filter(x=>/^\d+:\d+:\d+$/.test(x)).map(x=>{const [rid,pid,t]=x.split(':').map(Number);return {rid,pid,t}}):[]
const slot=(r,pid,t=60)=>({rid:r.id,pid,t})
const namesBy=(list)=>list.map(x=>[x,x])
const rel=n=>(n>0?'+':'')+n+'′'
const vsSnapshots=['coins','hp','mana','paper']
const vsSeen=m=>m&&m.observed!==false
function vsMeasure(p,from,to,key){
 if(to<from||!vsSeen(p.minutes[to]))return null
 if(vsSnapshots.includes(key))return p.minutes[to][key]??null
 if(from<1)return null
 const a=p.minutes.slice(from,to+1)
 if(a.length!==to-from+1||!a.every(vsSeen))return null
 const total=k=>a.every(m=>Number.isFinite(m[k]))?sum(a.map(m=>m[k])):null
 if(key==='dps'||key==='engaged'){
   const n=total(key==='dps'?'damage':'engaged'),f=total('fight')
   return f>0&&n!=null?Math.round(n*(key==='dps'?1:100)/f):null
 }
 return total(key)
}
function rolling(p,t,key){
 return vsMeasure(p,Math.max(vsSnapshots.includes(key)?0:1,t-4),t,key)
}
function vsAttempt(p,m,align,n){
 const attempts=(p.attempts||[]).filter(a=>a.hand===m.hand&&a.opportunities>0&&(a.uids.includes(m.uid)||a.skipped.includes(m.uid)))
 const failure=a=>a.skipped.includes(m.uid)||a.count===0||a.hit===false
 const a=align==='attempt'?attempts[n-1]:align==='fail'?attempts.find(failure):attempts.find(a=>a.hit&&a.uids.length>1&&!a.skipped.length)
 if(!a)return null
 const i=a.skipped.indexOf(m.uid)
 const reason=i>=0?a.reasons?.[i]||'跳过':a.count&&a.hit===false?'未命中':a.reason||'未记录'
 return {t:a.t,detail:'第 '+(attempts.indexOf(a)+1)+' 次 · '+reason+' · '+a.count+' / '+a.opportunities+' 发'}
}
function vsWindow(c,views,size,key,label,unit,fmt){
 const rows=[['序号','场次','玩家','实物','手别','界点','窗口长度','开始','结束','战斗秒',label+unit,'变化','干扰及缺失']]
 const parts=views.map(({name,r,p,t,m,color,i})=>{
   const center=Number.isFinite(t)?t:null
   const n=center==null?0:Math.min(size,center,r.minutes-center)
   const head=`<div class="row tiny"><b style="color:${color}">${c.esc(name)}</b>${center==null?'':'界点 '+center+'′'}</div>`
   const base=[i+1,r.id,p.name,m?.uid,m?.hand,center,n]
   if(n<=0){
     const issue=center==null?'没有可用锚点':'开局或结尾缺一侧数据'
     rows.push([...base,null,null,null,null,null,issue])
     return `<div class="vs-field" style="--seat:${color}">${head}<div class="muted tiny">${issue}</div></div>`
   }
   const a=center-n+1,b=center+n
   const span=p.minutes.slice(a,b+1)
   const hit=span.filter(vsSeen)
   const risks=[]
   if(n<size)risks.push('两侧缩短至 '+n+'′')
   if(hit.length!==2*n)risks.push('有漏采分钟')
   if(new Set(hit.map(x=>x.battleZone||x.zone).filter(Boolean)).size>1)risks.push('跨区')
   if(hit.some(x=>x.boss)||r.bosses.some(x=>x.t>=a&&x.t<=b))risks.push('首领战')
   if(p.deaths.some(d=>d.t>=a&&d.t<=b))risks.push('倒地')
   const other=p.loot.filter(x=>x!==m&&[x.equip,x.removed,x.fixed].some(u=>u!=null&&u>=a&&u<b&&u!==center))
   if(other.length)risks.push('其他换装 '+other.length+' 件')
   if(m&&p.loot.some(x=>x!==m&&x.equip===center))risks.push('同时装入其他模块')
   if(m?.removed>center&&m.removed<b)risks.push('目标中途卸下')
   if((c.isLive||r.live)&&['loot','deaths','bosses'].some(k=>!r.capabilities?.[k]))risks.push('部分事件未采集')
   const left=vsMeasure(p,a,center,key),right=vsMeasure(p,center+1,b,key)
   const delta=left==null||right==null?null:right-left
   const risk=risks.join(' · ')||'未发现已记录的干扰'
   const cell=(u,v,val,tag)=>{
     const secs=vsMeasure(p,u,v,'fight')
     rows.push([...base,u,v,secs,val,delta,risk])
     return `<div><span class="muted tiny">${tag} · ${u}–${v}′</span><b>${fmt(val)}</b><span class="muted tiny">战斗 ${secs??'—'} 秒</span></div>`
   }
   return `<div class="vs-field" style="--seat:${color}">${head}<div class="vs-twins">${cell(a,center,left,'前')}${cell(center+1,b,right,'后')}</div>
    <div class="between tiny">${label}变化 ${c.badge(delta==null?'—':(delta>0?'+':'')+fmt(delta),delta==null?'':'blue')}</div>
    <div class="tiny muted">${risk}</div></div>`
 }).join('')
 const tools=`<div class="row">${c.sel('vsWin',[1,3,5,10,15].map(v=>[v,'每侧 '+v+' 分钟']),size)}${c.btn('导出窗口 CSV',()=>c.exportCSV(rows,'前后等长窗口.csv'),'small')}</div>`
 return c.card('前后等长窗口 · '+label,`<div class="vs-list" style="--n:${views.length}">${parts}</div>
   <div class="tiny muted vs-hint">以${views[0]?.paired?'两列之间的事件时刻':views[0]?.cursor?'当前光标':'各列锚点'}为界，前窗包含界点当分钟，后窗从下一分钟起算。${vsSnapshots.includes(key)?'快照采用窗口末值。':'秒伤与参战率按战斗秒加权，其余计总量。'}两边等长，局内时间不足时对称缩短。有漏采的窗口不计算累计值。换装与跨区等变化可能同时影响结果。</div>`,tools)
}
export function compare(c){
 const {runs,s,btn,badge,card,icon,esc}=c
 const all=runs.filter(r=>r.players.length&&r.minutes>0)
 if(!all.length){
   c.exportData([['场次','玩家','分钟']])
   return card('选择对比样本','<div class="empty">还没有可比较的人局。</div>')
 }
 const run=rid=>all.find(r=>r.id===rid)
 const pinned=c.pins||[]
 const valid=x=>run(x.rid)?.players[x.pid]&&between(x.t,0,run(x.rid).minutes,-1)>=0
 const pool=pinned.filter(valid)
 const at=(r,pid,t)=>slot(r,r.players[pid]?pid:0,Math.max(0,Math.min(r.minutes,Number.isInteger(t)?t:Math.ceil(r.minutes/2))))
 let slots=readSlots(s.slots).filter(valid).slice(0,4)
 if(!slots.length)slots=[...(run(s.rid)?[at(run(s.rid),s.pid,s.t)]:[]),...pool.filter(x=>x.rid!==s.rid||x.pid!==s.pid||x.t!==s.t)].slice(0,4)
 if(!slots.length)slots.push(at(all[0],0))
 const x0=slots[0],first=run(x0.rid),p0=first.players[x0.pid]
 const pair=!c.isLive&&!first.live&&first.seed!=null&&all.find(r=>r.seed===first.seed&&r.id!==first.id&&r.version!==first.version&&r.players[x0.pid])
 const next=()=>all.flatMap(r=>r.players.map(p=>at(r,p.id,x0.t))).find(x=>!slots.some(v=>v.rid===x.rid&&v.pid===x.pid))
 if(slots.length===1)slots.push(pair?at(pair,x0.pid,x0.t):next()||at(first,x0.pid,x0.t))
 const same=slots.length===2&&slots.every(x=>x.rid===x0.rid&&x.pid===x0.pid)
 const players=all.flatMap(r=>r.players.map(p=>({r,p})))
 const names=[...new Set([...c.mods.map(m=>m.name),...players.flatMap(({p})=>p.loot.map(m=>m.name))].filter(Boolean))]
 const mod=names.includes(s.mod)?s.mod:p0.loot.find(l=>l.uid===s.vsUid0)?.name||p0.loot.find(l=>l.source==='扭蛋'&&l.equip!=null)?.name||p0.loot[0]?.name||names[0]
 const zones=[...new Set(players.flatMap(({p})=>p.minutes.map(m=>m.zone)).filter(Boolean))]
 const bosses=[...new Set([...all.flatMap(r=>r.bosses.map(b=>b.name)),...players.flatMap(({p})=>p.minutes.map(m=>m.boss))].filter(Boolean))]
 const zone=zones.includes(s.zone)?s.zone:zones[1]||zones[0],boss=bosses.includes(s.boss)?s.boss:first.bosses.at(-1)?.name||bosses[0]
 const anchors=[['start','从开局'],['pin','固定时刻'],['form','标记成型'],['loot','首次获得'],['equip','首次装入'],['attempt','第 N 次尝试'],['hit','首次命中'],['full','首次完整连招'],['fail','首次失败'],['removed','卸下'],['zone','进入区域'],['boss','首领开战']]
 const align=anchors.find(a=>a[0]===s.align)?.[0]||((s.t!=null||pool.length||same)?'pin':'start')
 const isMod=['loot','hit','equip','full','fail','removed','attempt'].includes(align)
 const isAttempt=['attempt','full','fail'].includes(align)
 const nth=between(s.vsTry,1,9999,1)
 const size=[1,3,5,10,15].includes(s.vsWin)?s.vsWin:5
 const options=[['dps','有效秒伤'],['engaged','参战率'],['damage','有效伤害'],['casts','施放'],['missed','目标先亡'],['kills','击杀'],['coins','金币'],['mana','法力'],['hp','血量'],['paper','理论秒伤']]
 const [key,label]=options.find(a=>a[0]===s.metric)||options[0]
 const unit=['engaged','mana','hp'].includes(key)?'%':''
 const fmt=v=>v==null?'—':c.num(v)+unit
 const clear=Object.fromEntries(Array.from({length:4},(_,i)=>[['vsHand'+i,null],['vsUid'+i,null]]).flat())
 const change=(a,props={})=>c.set({slots:toPins(a),align,mod,boss,zone,...props})
 const replace=(a,props={})=>change(a,{...clear,vsCenter:null,dt:0,...props})
 const control=(label,items,v,onchange)=>items.length?`<select aria-label="${esc(label)}" ${c.on(e=>onchange(items[e.target.selectedIndex][0]),'change')}>${items.map(([id,name])=>`<option value="${esc(id)}" ${id===v?'selected':''}>${esc(name)}</option>`).join('')}</select>`:''
 const hands=[['','两手不限'],['左手','左手'],['右手','右手']]
 function lookup(x,p,i){
   if(isMod){
     const hand=hands.find(a=>a[0]===s['vsHand'+i])?.[0]||''
     const items=p.loot.filter(m=>m.name===mod&&(!hand||m.hand===hand)).sort((a,b)=>a.t-b.t)
     const lock=s['vsUid'+i]||''
     const matches=items.filter(m=>!lock||m.uid===lock).map(m=>{
       const found=align==='full'&&(c.isLive||run(x.rid)?.live)&&!run(x.rid)?.capabilities?.chains?null:isAttempt?vsAttempt(p,m,align,nth):{t:m[{loot:'t',hit:'active',equip:'equip',removed:'removed'}[align]]}
       return {m,t:found?.t??null,detail:found?.detail}
     }).sort((a,b)=>(a.t??Infinity)-(b.t??Infinity))
     return {items,lock,hand,t:null,...matches[0]}
   }
   if(align==='pin')return {t:x.t}
   if(align==='form')return {t:p.formed}
   if(align==='zone'||align==='boss'){
     const hit=p.minutes.find(m=>vsSeen(m)&&(align==='zone'?zone&&m.zone===zone:boss&&m.boss===boss))
     return {t:hit?Math.max(0,hit.t-1):null}
   }
   return {t:0}
 }
 const views=slots.map((x,i)=>{
   const r=run(x.rid),p=r.players[x.pid],result=lookup(x,p,i)
   return {...result,r,p,t:between(result.t,0,r.minutes,null),i,color:c.colors[i],name:(i+1)+' · #'+r.id+' '+r.version+' '+p.name}
 })
 const anchorsFound=views.filter(a=>a.t!=null)
 const min=anchorsFound.length?-Math.max(...anchorsFound.map(v=>v.t)):0,max=anchorsFound.length?Math.max(...anchorsFound.map(v=>v.r.minutes-v.t)):0
 const dt=between(s.dt,min,max,align==='start'?Math.min(max,x0.t):0)
 const range=Array.from({length:max-min+1},(_,i)=>min+i)
 c.viewState={slots:toPins(slots),align,dt,...(isMod?{mod}:{})}
 const team=first.players.slice(0,4),peers=all.filter(r=>r!==first&&r.players[x0.pid])
 const center=Math.max(0,Math.min(first.minutes,(views[0].t??x0.t)+dt))
 const solo=()=>replace([at(first,x0.pid,center-1),at(first,x0.pid,center+1)],{align:'pin',vsCenter:center})
 const presets=`<div class="row">${pair?btn('同种子 A/B',()=>replace([first,pair].sort((a,b)=>a.version.localeCompare(b.version)).map(r=>at(r,x0.pid,x0.t)),{align:'start',dt:x0.t}),'small'):''}
 ${btn('单人前后',solo,'small')}
 ${team.length>1?btn(first.players.length===4?'同队四人':first.players.length>4?'同队前四席':'同队对照',()=>replace(team.map(p=>at(first,p.id,x0.t)),{align:'start',dt:x0.t}),'small'):''}
 ${peers.length?btn(c.isLive?'同席跨场':'同人跨场',()=>replace([first,...peers].slice(0,4).map(r=>at(r,x0.pid,x0.t)),{align:'start',dt:x0.t}),'small'):''}
 ${slots.length<4?btn(icon('plus')+' 增加一列',()=>change([...slots,next()||{...x0}],{vsCenter:null}),'small primary'):''}</div>`
 const selected=views.map(({r,p,i,t,color,items,m,hand,lock,detail})=>{
    const uidKey='vsUid'+i,handKey='vsHand'+i
    const reset={[uidKey]:null,[handKey]:null,vsCenter:null}
    const update=(a,props=reset)=>change(slots.map((x,j)=>i===j?a:x),props)
    const fixed=align==='pin'?`<label>定位 <input aria-label="固定分钟${i+1}" type="number" min="0" max="${r.minutes}" value="${t}" ${c.on(e=>update(at(r,p.id,+e.target.value),{vsCenter:null}),'change')}> ′</label>`:badge(t==null?'无可用锚点':'锚点 '+t+'′',t==null?'orange':'')
    const ids=isMod?[['','自动 · 最早符合'],...items.map(x=>[x.uid,x.uid+' · '+(x.hand||'未装')+' · '+x.t+'′获得'])]:[]
    if(lock&&!items.some(x=>x.uid===lock))ids.push([lock,'目标不在当前范围'])
    const locked=isMod?`<div class="vs-lock">${control('目标手'+(i+1),hands,hand,v=>change(slots,{[handKey]:v,[uidKey]:null,dt:0}))}
      ${control('锁定实物'+(i+1),ids,lock,v=>change(slots,{[uidKey]:v,dt:0}))}</div>
      <div class="row tiny muted">${m?btn(esc(m.uid)+' '+esc(m.hand||'未装'),()=>c.go('life',{uid:m.uid,rid:r.id}),'small ghost accent'):'无匹配实物'} ${detail?esc(detail):isAttempt&&!p.attempts?.length?'缺少逐手施放记录':''}</div>`:''
    return `<div class="vs-field" style="--seat:${color}"><div class="between"><div class="row"><b style="color:${color}">${i+1}</b>${control('对比场次'+(i+1),all.map(v=>[v.id,'第 '+v.id+' 场 · '+v.version]),r.id,rid=>update(at(run(rid),p.id,slots[i].t)))}
     ${control('对比玩家'+(i+1),r.players.map(q=>[q.id,q.name]),p.id,pid=>update(at(r,pid,slots[i].t)))}</div>
     ${slots.length>2?btn(icon('close',13),()=>{const carry={};views.filter(v=>v.i!==i).forEach((v,k)=>{carry['vsUid'+k]=v.lock;carry['vsHand'+k]=v.hand});replace(slots.filter((_,j)=>j!==i),carry)},'small ghost'):''}</div>
     <div class="between tiny muted">种子 ${esc(r.seed??'—')} · ${r.minutes}′ ${fixed}</div>${locked}</div>`
 }).join('')
 const hitList=isMod||align==='form'?players.filter(({r,p})=>Number.isFinite(lookup(at(r,p.id),p,-1).t)).map(({r,p})=>at(r,p.id)):[]
 const hint={attempt:'同件物品在指定手有出手机会的记录各算一次，模拟局按分钟汇总。',full:'整手至少两件同时生效且有命中，跳过任一件不计。',fail:'有出手机会时目标被跳过、未能施放或施放后未命中。无出手、缺少记录均不算失败。'}[align]
 const config=`<div class="vs-list" style="--n:${slots.length}">${selected}</div><div class="between"><div class="row"><b>时间对齐</b>${control('对齐方式',anchors,align,k=>change(slots,{align:k,dt:k==='start'?x0.t:0}))}
 ${isMod?control('mod',namesBy(names),mod,v=>replace(slots,{mod:v})):align==='zone'&&zones.length?c.sel('zone',namesBy(zones),zone):align==='boss'&&bosses.length?c.sel('boss',namesBy(bosses),boss):''}
 ${align==='attempt'?`<label>第 <input class="vs-try" aria-label="尝试序号" type="number" min="1" max="9999" value="${nth}" ${c.on(e=>change(slots,{vsTry:between(+e.target.value,1,9999,1),dt:0}),'change')}> 次</label>`:''}
 ${isMod||align==='form'?`<span class="muted tiny">不限手与编号 · ${hitList.length} 人局符合</span>`+(hitList.length>=2?btn('填入符合的人局',()=>replace(hitList.slice(0,slots.length)),'small'):''):''}</div>
 ${c.sel('metric',options,key)}</div>${isMod||c.isLive?`<div class="tiny muted">${isMod?'可在各列锁定手别和同名实物，点编号查看流转。选择自动时取最早符合的实物。':''}${hint||''}${c.isLive?'跨场同席仅代表匿名席位相同。缺少结算链时，实机接触记录无法确认完整连招或有效命中。':''}</div>`:''}`
 const pins=pinned.length?`<div class="row tiny muted">已固定 ${pinned.length} / 4 ${pinned.map(x=>btn('#'+x.rid+' '+esc(c.people[x.pid]||'席位 '+(x.pid+1))+' '+x.t+'′ '+icon('close',12),()=>c.pin(x.rid,x.pid,x.t),'small')).join('')}${btn('载入固定时刻',()=>c.go('compare',{slots:toPins(pinned),align:'pin'}),'small')}${btn('清空',c.clearPins,'small ghost')}</div>`:''
 const go=dt=>change(slots,{dt:Math.min(max,Math.max(min,dt))})
 const text=n=>align==='start'?n+'′':rel(n)
 const series=views.map(({name,p,t})=>({name:esc(name),values:range.map(n=>t==null?null:rolling(p,t+n,key))}))
 const chart=!anchorsFound.length?'<div class="empty">所选人局没有可用事件记录，请换一个对齐条件。</div>':c.line(series,range.map(text),{selected:dt-min,height:220,unit,onPoint:i=>go(range[i])})+`<div class="timecontrol">${btn('−5′',()=>go(dt-5),'small')}<b style="min-width:48px">${text(dt)}</b><input id="scrub" aria-label="对比时间" type="range" min="${min}" max="${max}" value="${dt}" ${c.on(e=>e.target.previousElementSibling.textContent=text(+e.target.value),'input')} ${c.on(e=>go(+e.target.value),'change')}>${btn('+5′',()=>go(dt+5),'small')}${btn('归零',()=>go(0),'small')}</div>`
 const kind=vsSnapshots.includes(key)?'分钟快照':'近 5 分钟'
 const top=card('选择对比样本',`<div class="stack">${pins}${config}${chart}<div class="tiny muted">${label} · ${kind==='分钟快照'?kind:'截至所选时刻的近 5 分钟，开局不足 5 分钟按已有时间计算'}。缺采、缺少事件和对局外时间留空。点击曲线同步查看下方手牌。</div></div>`,presets)
 const evidence=[]
 const details=views.map(({name,r,p,t,i,color,m:item})=>{
   const u=t==null?null:t+dt,m=p.minutes[u],v=series[i].values[dt-min]
   const nearby=m?events(r,p).filter(e=>Math.abs(e.t-u)<=2):[]
   const notes=nearby.filter(e=>e.group==='标记')
   const issue=t==null?'没有对齐事件':u<0?'尚未开局':u>r.minutes?'对局已结束':'本分钟缺少记录'
   const title=`<div class="row">${c.avatar(p.id)}<b>${esc(name)}</b></div>`
   evidence.push(name+' · '+(item?item.uid+' '+(item.hand||'')+' · ':'')+(!vsSeen(m)?issue:u+'′ · '+kind+label+' '+fmt(v)+' · '+(m.core||'')+' '+notes.map(n=>n.desc).join(' / ')))
   if(!vsSeen(m))return `<div class="vs-field" style="--seat:${color}">${title}<div class="empty">${issue}</div></div>`
   const hand=k=>(m[k]||[]).map((n,j)=>{
     const uid=m[k+'Ids']?.[j]
     return uid?`<button title="${esc(uid)}" class="vs-card${uid===item?.uid?' vs-match':''}" ${c.on(()=>c.go('life',{rid:r.id,uid}))}>${c.mod(n)}</button>`:c.mod(n)
   }).join(' → ')||'—'
   const end=Math.min(r.minutes,Math.ceil(u/5)*5),start=Math.floor((u-1)/5)*5+1
   const fixed=u?vsMeasure(p,start,end,key):null
   const check=kind==='分钟快照'?'':`<div class="muted tiny">复盘 · 单分钟 ${fmt(vsMeasure(p,u,u,key))}<br>成长 · 固定 5 分钟 ${fmt(fixed)}${u?'（'+start+'–'+end+'′）':''}</div>`
   return `<div class="vs-field" style="--seat:${color}">${title}
   <div class="between tiny">${badge(u+'′ · '+esc(m.boss||m.zone||'未知区域'))} ${label} · ${kind}<b class="big" style="color:${color}">${fmt(v)}</b></div>${check}
   <div class="row tiny">左　${hand('left')}</div><div class="row tiny">右　${hand('right')}</div>
   <div class="muted tiny">血量 ${m.hp==null?'—':m.hp+'%'} · 法力 ${m.mana==null?'—':m.mana+'%'} · ${m.coins??'—'} 金<br>成型 ${p.formed==null?esc(p.formedStatus||'未标记'):time(p.formed)} · 此前倒地 ${(r.live||c.isLive)&&!r.capabilities?.deaths?'—':p.deaths.filter(d=>d.t<=u).length} 次</div>
   <div class="vs-near">${nearby.map(e=>`<button ${c.on(()=>c.jump(r.id,p.id,e.t))}>${e.t}′ · ${esc(e.title)} ${e.group==='标记'?esc(e.desc):''}</button>`).join('')||'前后 2 分钟无事件记录'}</div>
   <div class="row">${btn('复盘',()=>c.jump(r.id,p.id,u),'small')}${c.pinBtn(r.id,p.id,u)}${btn('标记',()=>c.mark(r.id,p.id,u),'small')}</div></div>`
 }).join('')
 const scope=(align==='attempt'?'第 '+nth+' 次尝试':anchors.find(a=>a[0]===align)[1])+(isMod?' · '+(mod||'未指定'):align==='boss'?boss||'':align==='zone'?zone||'':'')+' '+text(dt)
 const draft=()=>c.go('versions',{draft:{title:scope+' · '+label+'复测',hypothesis:'在相近的局内条件下，观察到的差异是否仍然存在？',scope:evidence.join(' / '),result:evidence.join('\n'),change:'保持地图种子和玩家一致，单独调整一个因素。',check:'复看'+scope+'前后 '+size+' 分钟的'+label+'、有效命中和反馈。',status:'待复测'}})
 c.exportData([['序号','场次','版本','地图种子','玩家','对齐方式','锚点分钟','相对分钟','实际分钟',label+unit+' · '+kind,'区域','左手','右手','反馈来源与内容','手别','实物','尝试','单分钟'+label+unit,'固定5分钟'+label+unit,'记录状态'],...views.flatMap(({i,r,p,t,m:item,hand,detail})=>range.map((d,j)=>{
   const u=t==null?null:t+d,m=p.minutes[u],seen=vsSeen(m)
   const fixed=seen&&u>0?vsMeasure(p,Math.floor((u-1)/5)*5+1,Math.min(r.minutes,Math.ceil(u/5)*5),key):null
   return [i+1,r.id,r.version,r.seed,p.name,scope,t,d,m?.t,series[i].values[j],seen?m.zone:null,seen?m.left?.join(' → '):null,seen?m.right?.join(' → '):null,m?p.notes.filter(n=>n.t===m.t).map(n=>n.source+' '+n.text).join(' / '):'',item?.hand||hand,item?.uid,detail,seen?vsMeasure(p,u,u,key):null,fixed,seen?'已记录':t==null?'锚点缺失':m?'漏采':'局外']
 }))])
 const paired=same&&align==='pin'
 const pairedCenter=between(s.vsCenter,0,first.minutes,Math.floor((slots[0].t+slots[1].t)/2))
 const windows=paired?[{...views[0],t:pairedCenter,paired}]:align==='start'?views.map(v=>({...v,t:dt<=v.r.minutes?dt:null,cursor:true})):views
 return top+card(esc(scope)+' · 分钟快照',`<div class="vs-list" style="--n:${slots.length}">${details}</div>`,btn('带入复测计划 '+icon('arrow'),draft,'primary small'))+vsWindow(c,windows,size,key,label,unit,fmt)
}

const rules=[
 ['wait','生效受阻','WandSparkles','先核对修饰方向、整链耗蓝和等待时间。装得晚的卡单独看。','调整修饰方向或缺蓝提示','对照首次合法施放、首次命中和放弃率'],
 ['gap','成型分化','Target','核对最慢玩家此前可选的模块与换装机会。未标记者分开计算。','让玩家多一次选择适配模块的机会','记录可选搭配与玩家标记成型的先后差'],
 ['gold','传说闲置','Gem','同一件传说转赠后继续追踪。排查剩余试玩时间、耗蓝和已有搭配。','试用传说前展示可接入的手牌','追踪获得后首命中、转赠和未使用原因'],
 ['idle','参与空档','Users','先排除刚倒地或正在复活的情形，再看队友是否提前清场。','对照队友的清场速度与敌群分布','检查最长空档、目标先亡和主观反馈'],
 ['damage','队内差距','Swords','配合、送卡和救援可能解释部分分工。伤害低不等于贡献少。','保持同一阵容，调换队员分工','比较有效参战、增益来源和体验反馈'],
 ['boss','首领失败','Skull','核对最后三分钟谁在场、谁倒地、还缺多少伤害。','复测同一种子下首领时间限制','比较剩余生命、参与人数和最后 3 分钟输出'],
 ['rebound','倒地后回升','HeartPulse','该变化包含倒地后的恢复，不能直接归因于新装模块。','固定装备并重跑同类敌群','比较剔除倒地窗口后的持续提升'],
 ['feel','负面标记','CircleAlert','回到标记前后看抽取、装配、死亡或空档。推断需要当事人确认。','复现对应情境，分别询问队员','核对类似情境下的即时反馈与局后回忆'],
 ['money','购买受阻','Coins','连续想抽卡但余额不足，检查区域涨价与收入是否脱节。','固定奖励和等级，单独微调价格曲线','对照失败尝试次数与两次付费抽取间隔']
]
function flags(c,runs,g){
 const all=[]
 for(const r of runs){
   const push=(k,p,t,title,body,weight,uid='',other=null)=>{
     const rule=rules.find(x=>x[0]===k)
     const id=[r.id,p.id,k,t,uid,k==='feel'||k==='wait'&&!uid?title+'-'+all.filter(v=>v.p===p&&v.t===t&&v.rule===rule).length:''].join('-')
     all.push({r,p,t,title,body,weight,uid,other,rule,id})
   }
   const formed=r.players.filter(p=>p.formed!=null).sort((a,b)=>a.formed-b.formed)
   const early=formed[0],late=formed.at(-1),gap=early?late.formed-early.formed:0
   if(gap>=g.gap)push('gap',late,late.formed,'成型相差 '+gap+' 分钟',early.name+' '+time(early.formed)+' → '+late.name+' '+time(late.formed)+'，共 '+formed.length+' 人已标记。',gap>=g.gap*2?3:2,'',early)
   const sorted=r.players.slice().sort((a,b)=>a.damage-b.damage),low=sorted[0],high=sorted.at(-1),ratio=high.damage/low.damage
   if(low.damage>0&&ratio>=g.ratio){
     const part=r.team.filter(e=>e.from===low.id)
     const point=low.steps.slice(1).sort((a,b)=>(high.steps[Math.ceil(b.t/5)].dps-b.dps)-(high.steps[Math.ceil(a.t/5)].dps-a.dps))[0]
     push('damage',low,point.t,'累计伤害相差 '+c.num(ratio)+' 倍',high.name+' / '+low.name+' · '+low.name+' 发起配合 '+part.length+' 次，含救援 '+part.filter(e=>e.type==='救援').length+' 次。定位到秒伤差最大的 5 分钟。',ratio>=2?3:2,'',high)
   }
   for(const b of r.bosses.filter(b=>!b.win)){
     const data=r.players.map(p=>({p,died:p.deaths.some(d=>d.t>=b.t-2&&d.t<=b.t),out:sum(p.minutes.slice(Math.max(0,b.start??b.t-2),b.t+1).map(m=>m.damage))})).sort((a,b)=>b.died-a.died||a.out-b.out)
     push('boss',data[0].p,b.t,b.name+' · '+b.reason+'，剩余 '+b.remain+'%',b.zone+' · '+(b.alive==null?'':'结算时存活 '+b.alive+' 人，')+'挑战期间 '+data.filter(a=>a.died).length+' 人倒地。优先定位倒地或输出较少的一方。',b.remain>20?3:2)
   }
   for(const p of r.players){
     if(p.formedStatus==='未成型')push('gap',p,r.minutes,'玩家自报未成型','回看最后一次尝试与主动放弃的原因。',1)
     if(r.live){
       const seen=new Map(),previous=new Map()
       for(const b of p.blockers||[])if([2,3,4].includes(b.status)){
         const k=[b.hand,b.status,b.names.join('→'),b.needed].join('/')
         const a=previous.get(k)
         if(!a||b.t>a.end+1){const row={...b,end:b.t};previous.set(k,row);seen.set(k+'/'+b.t,row)}
         else{a.end=b.t;a.count+=b.count}
       }
       for(const b of seen.values()){
         push('wait',p,b.t,b.hand+' · '+['','','整手超限','降级施放','次数用尽'][b.status],(b.names.join(' → ')||'模块未识别')+' · '+b.count+' 次'+(b.needed==null?'':'，首组需要 '+b.needed+'，当时可用 '+b.mana)+'。不含回蓝轮询。',b.status===2?3:2)
         all.at(-1).until=b.end
       }
     }
     for(const x of p.loot){
       if(r.live&&!r.capabilities?.chains)continue
       if(x.source!=='赠送'&&x.source!=='初始'&&x.rarity==='传说'){
         const receiver=x.giftTo==null?p:r.players[x.giftTo],m=receiver.loot.find(l=>l.uid===x.uid)
         if(m.active==null)push('gold',receiver,x.t,x.name+' · 传说未命中',p.name+'从'+x.source+'获得'+(p===receiver?'':'并送给'+receiver.name)+'，'+(m.equip==null?'未装入':'已装入')+'，距离结束 '+(r.minutes-x.t)+' 分钟。',r.minutes-x.t>=10?3:1,x.uid)
       }
       if(x.equip==null)continue
       const wait=(x.active??x.removed??r.minutes)-x.equip
       if(wait>=g.wait)push('wait',p,x.equip,x.name+' · '+(x.active==null?'未生效':'等待 '+wait+' 分钟'),x.hand+' '+(x.issue||(p.attempts.some(a=>a.t>x.equip&&a.t<=(x.active??x.removed??r.minutes)&&a.hand===x.hand&&a.skipped.includes(x.uid))?'后续被跳过':'无初始超限或错位'))+' · '+time(x.equip)+' 装入，'+(x.active!=null?time(x.active)+' 首次命中':x.removed!=null?time(x.removed)+' 卸下':'持续到结束')+'。'+(x.hint!=null?'已显示提示。':''),x.active==null&&wait>=10?3:2,x.uid)
     }
     const idle=p.minutes.filter(m=>m.idle>=g.idle&&!p.deaths.some(d=>d.t===m.t||d.t===m.t-1)).sort((a,b)=>b.idle-a.idle)
     if(idle.length){
       const m=idle[0]
       push('idle',p,m.t,'最长 '+m.idle+' 秒无行动','本局 '+idle.length+' 个分钟达到阈值。该分钟有效行动 '+m.engaged+' / '+m.fight+' 秒，目标先亡 '+m.missed+' 次。',m.idle>=28?2:1)
     }
     const jumps=c.growth(p).filter(e=>e.kind==='倒地恢复'&&e.delta>0).sort((a,b)=>b.delta-a.delta)
     if(jumps.length)push('rebound',p,jumps[0].t,'恢复窗口秒伤 +'+jumps[0].delta,'共 '+jumps.length+' 次回升伴随上一窗口倒地，展示差值最大的一次。',1)
     for(const n of p.notes.filter(n=>['挫败','疑似数值问题'].includes(n.type)))push('feel',p,n.t,n.type+' · '+n.source,n.text,n.source==='推断'?1:3,n.key?'m'+n.key:'')
     let streak=[],best=[]
     for(const e of p.ledger){
       if(e.kind==='扭蛋'||r.live&&(e.delta<0||e.kind==='余额不足'&&streak[0]?.purpose!==e.purpose))streak=[]
       if(e.kind==='余额不足'){streak.push(e);if(streak.length>best.length)best=streak.slice()}
     }
     if(best.length>=g.failed){push('money',p,best[0].t,(best[0].purpose||'扭蛋')+' · 连续 '+best.length+' 次余额不足',time(best[0].t)+' – '+time(best.at(-1).t)+'，首次差 '+(best[0].price-best[0].balance)+' 金币。',best.length>=5?3:2);all.at(-1).until=best.at(-1).t}
   }
 }
 return all.sort((a,b)=>b.weight-a.weight||b.r.id-a.r.id||a.t-b.t)
}
function episodes(raw){
 const map=new Map()
 for(const a of raw){
  let item=a.p.loot.find(x=>x.uid===a.uid)
  if(a.rule[0]==='feel'&&!item){
    const match=a.p.loot.filter(x=>x.equip!=null&&x.equip<=a.t&&a.t<=(x.active??x.removed??a.r.minutes)&&a.body.includes(x.name))
    if(match.length===1)item=match[0]
  }
  const id=item?[a.r.id,a.p.id,item.uid].join('/'):a.id
  const b=map.get(id)||{...a,item,id,members:[],uid:item?.uid||a.uid}
  b.members.push(a)
  b.weight=Math.max(b.weight,a.weight)
  if(a.rule[0]==='wait'){b.rule=a.rule;b.title=a.title;b.body=a.body}
  map.set(id,b)
 }
 return [...map.values()].map(b=>{
  const {item:x,p,r}=b
  const start=x?.equip??b.t,end=x?Math.min(x.active??Infinity,x.removed??Infinity,r.minutes):b.until??start
  const tries=x?p.attempts.filter(a=>a.hand===x.hand&&a.t>start&&a.t<=end&&a.skipped.includes(x.uid)):[]
  const lost=r.live?null:sum(tries.map(a=>a.opportunities))
  const bosses=r.bosses.filter(a=>a.t>=start&&(a.start??a.t-2)<=end)
  const events=[...(x?[time(x.t)+' 获得 '+x.name,x.equip!=null?time(start)+' 装入 '+x.hand+' · '+(x.issue||'未见初始障碍'):'未装入',x.fixed!=null?time(x.fixed)+' 修正':null,x.active!=null?time(x.active)+' 命中':x.removed!=null?time(x.removed)+' 卸下':'尚无命中记录']:[]),...b.members.filter(m=>m.rule[0]==='feel').map(a=>time(a.t)+' '+a.body)].filter(Boolean)
  return {...b,t:start,duration:end-start,lost,detail:events.join(' → '),overlap:bosses.map(a=>a.name).join('、')}
 })
}
function frequency(scope,all){
 const equips=sum(scope.flatMap(r=>r.players.map(p=>p.loot.filter(x=>x.equip!=null).length)))
 const byRule={}
 for(const [k] of rules){
  const list=all.filter(a=>a.rule[0]===k)
  const touched=new Set(list.map(a=>a.r.id+'-'+a.p.id)).size
  byRule[k]={touched,rate:equips?Math.round(list.length*10000/equips)/100:null}
 }
 return byRule
}
const defaults={wait:5,gap:20,ratio:1.5,idle:25,failed:3}
function alertsSummary(c,r){
 const a=episodes(flags(c,[r],defaults))
 const top=a.filter((v,i)=>a.findIndex(w=>w.rule===v.rule)===i).slice(0,3)
 return c.card(runName(r)+' · 值得复查',`<div class="grid3">${top.map(({p,t,title,rule})=>`<button class="inset alert-small" ${c.on(()=>c.jump(r.id,p.id,t))}><span class="between">${c.badge(rule[1],'orange')}<span class="muted tiny">${p.name} · ${t}′</span></span><strong>${c.esc(title)} ${c.icon('arrow',14)}</strong></button>`).join('')||'本场未触发默认规则'}</div>`,c.btn('异常中心 · '+a.length+' 条 '+c.icon('arrow'),()=>c.go('anomalies',{rid:r.id}),'small'))
}
function checked(reviewKey){
 try{return new Set(JSON.parse(localStorage.getItem(reviewKey)||'[]'))}catch{return new Set()}
}
export function anomalies(c){
 const {runs,s,sel,btn,badge,card,icon,esc}=c
 const options=[['wait','生效等待（分）',[2,3,5,10,15]],['gap','成型差（分）',[10,15,20,30,45]],['ratio','伤害倍数',[1.2,1.3,1.5,1.8,2]],['idle','空档（秒）',[10,15,20,25,30]],['failed','连续缺钱（次）',[2,3,4,5]]]
 const g=Object.fromEntries(options.map(([k,,a])=>[k,a.includes(s[k])?s[k]:defaults[k]]))
 const reviewKey='pawa.lab.checked.3.'+c.sourceKey+'.'+(s.merge==='raw'?'raw':'grouped')
 const checkedField=s.merge==='raw'?'checkedRaw':'checked'
 const done=c.shared?new Set(c.shared.docs[checkedField]):checked(reviewKey)
 const scope=runs.filter(r=>!s.rid||r.id===s.rid)
 const raw=flags(c,scope,g)
 const all=s.merge==='raw'?raw:episodes(raw)
 const scores=frequency(scope,all)
 const rank=x=>s.order==='people'?scores[x.rule[0]].touched:s.order==='rate'?scores[x.rule[0]].rate:s.order==='long'?x.duration??0:x.weight
 all.sort((a,b)=>rank(b)-rank(a)||b.weight-a.weight||(b.duration??0)-(a.duration??0))
 const tag=v=>['','留意','复查','优先'][v.weight]
 const matched=all.filter(v=>(!s.rule||s.rule===v.rule[0])&&(s.pid==null||s.pid==='all'||s.pid===v.p.id)&&(!s.weight||s.weight===v.weight)&&(!s.state||(s.state==='done')===done.has(v.id)))
 const filtered=s.order==='long'&&s.merge!=='raw'?matched.filter((v,i)=>matched.findIndex(a=>a.r.id===v.r.id)===i):matched
 const pos=between(s.offset,0,Math.max(0,Math.ceil(filtered.length/8)-1))
 const controls=options.map(([k,label,list])=>`<label class="tiny muted">${label} ${sel(k,list.map(x=>[x,x]),g[k])}</label>`).join('')
 const title=`<div class="row">${sel('rid',[[0,'范围内全部场次'],...runs.map(r=>[r.id,'第 '+r.id+' 场 · '+r.version])],0)}
 ${sel('pid',[['all','全部玩家'],...c.people.map((n,i)=>[i,n])],'all')}${sel('weight',[[0,'全部优先级'],[3,'优先'],[2,'复查'],[1,'留意']],0)}${sel('state',[['','全部状态'],['new','待核对'],['done','已核对']],'')}</div>`
 const bar=`<div class="flag-grid">${[['','所有规则','ListFilter'],...rules].map(([k,name,ic])=>`<button aria-pressed="${(s.rule||'')===k}" ${c.on(()=>c.set({rule:k,offset:0}))}>${icon(ic,15)} ${name} <b>${all.filter(x=>!k||x.rule[0]===k).length}</b></button>`).join('')}</div>`
 const aggregate=rules.map(([key,name])=>{
   const list=all.filter(x=>x.rule[0]===key)
   const coverage=version=>{
     const cohort=scope.filter(r=>!version||r.version===version)
     const seen=new Set(list.filter(x=>cohort.includes(x.r)).map(x=>x.r))
     return cohort.length?seen.size+' / '+cohort.length+' · '+c.pct(seen.size,cohort.length):'—'
   }
   return [btn(name,()=>c.set({rule:key,offset:0,weight:0,pid:'all',state:''}),'small ghost'),coverage(),coverage('A'),coverage('B'),scores[key].touched,scores[key].rate??'—',list.length,list.filter(x=>!done.has(x.id)).length]
 })
 const intro=card('筛选线索',`<div class="stack"><div class="between"><div class="row">${c.tabs('merge',[['group','按原因合并'],['raw','逐条线索']],'group')} ${sel('order',[['weight','优先级'],['people','涉及人局'],['rate','每百次装入'],...(s.merge==='raw'?[]:[['long','每场最长一段']])],'weight')}</div><span class="muted">${raw.length} 条原始线索 · ${episodes(raw).length} 段</span></div>${bar}<details><summary>查看各版本有多少场触发了同一规则</summary>${c.table(['规则','覆盖场次','版本 A','版本 B','涉及人局','每百次装入','线索','未核对'],aggregate)}</details><div class="row">${controls}${btn('重置',()=>c.go('anomalies'),'small ghost')}</div>
 <div class="muted tiny">按同场、同玩家、同件实物合并。仅匹配唯一同名物品的反馈。每百次装入以范围内所有装入为分母，跳过次数是该件未参与的施放机会。实机缺少逐链结算时不判定未命中。优先级用于安排回看顺序，不能据此认定失衡。空档、倒地回升和连续缺钱每人每场仅列最突出的一段。</div></div>`,title)
 const rows=filtered.slice(pos*8,pos*8+8).map(v=>{
   const {p,r,t,weight,rule,uid,id,other}=v
   const ref=runName(r)+' '+r.version+' · '+p.name+' '+t+'′'
   const link=()=>c.go('versions',{draft:{title:rule[1]+' · '+v.title,scope:ref+' · 种子 '+r.seed,hypothesis:rule[3],change:rule[4],check:rule[5],status:'待复测',result:ref+' · '+v.body}})
   const check=async()=>{
     if(done.has(id))done.delete(id);else done.add(id)
     try{
       if(c.shared)await c.shared.save({[checkedField]:[...done]})
       else localStorage.setItem(reviewKey,JSON.stringify([...done]))
       c.set({})
     }catch(err){c.set({});c.toast(c.shared?err.message:'浏览器存储不可用')}
   }
   const compare=()=>c.go('compare',other?{slots:toPins([slot(r,p.id,t),slot(r,other.id,t)]),align:'pin'}:{rid:r.id,pid:p.id,t})
   const before=p.minutes[Math.max(0,t-1)],now=p.minutes[t],after=p.minutes[t+1]
   const detail=[before,now,after].filter((m,i,a)=>m&&a.indexOf(m)===i)
   return `<article class="flag-row"><div class="between"><div class="row">${badge(tag(v),['','','orange','red'][weight])}${badge(rule[1])}<strong>${esc(v.title)}</strong></div><span class="tiny muted">${ref}</span></div>
   <p>${esc(v.body)}</p>
   ${v.item||v.duration?`<div class="row">${badge(v.duration+' 分钟')}${v.item?badge(v.item.hand||'未装入')+badge('跳过 '+(v.lost??'未知')+' 次','orange'):''}${v.overlap?v.overlap.split('、').map(b=>badge('首领 · '+b,'purple')).join(''):''}${badge(v.members.length+' 条证据')}</div><p class="tiny muted">${esc(v.detail)}</p>`:''}
   <div class="between"><div class="row">${btn('复盘 '+t+'′',()=>c.jump(r.id,p.id,t),'small primary')}${btn('并排看',compare,'small')}${uid.startsWith('S')?btn('追踪实物',()=>c.go('life',{uid}),'small'):''}${c.pinBtn(r.id,p.id,t)}${btn('起草复测',link,'small')}${btn(done.has(id)?'✓ 已核对':'标为已核对',check,'small ghost')}</div></div>
   <details><summary>前后 1 分钟与核对建议</summary><div class="inset stack">${rule[3]}${c.table(['分钟','左手核心','秒伤','血量','金币','有效行动'],detail.map(m=>[btn(m.t+'′',()=>c.jump(r.id,p.id,m.t),'small'),m.core,m.dps,m.hp+'%',m.coins,m.engaged+' / '+m.fight+' 秒']))}<div>建议观察　${rule[5]}</div></div></details></article>`
 }).join('')
 const paging=`<div class="row">${pos>0?btn('上一页',()=>c.set({offset:pos-1}),'small'):''}${filtered.length?pos+1+' / '+Math.ceil(filtered.length/8):'—'}${filtered.length>(pos+1)*8?btn('下一页',()=>c.set({offset:pos+1}),'small'):''}</div>`
 c.exportData([['场次','版本','玩家','分钟','规则','优先级','标题','证据','已核对','实物','观察指标','持续分钟','手别','跳过机会','涉及首领','事件链','阈值'],...filtered.map(v=>[v.r.id,v.r.version,v.p.name,v.t,v.rule[1],tag(v),v.title,v.body,done.has(v.id)?'是':'否',v.uid.startsWith('S')?v.uid:'',v.rule[5],v.duration,v.item?.hand,v.lost,v.overlap,v.detail,options.map(([k,label])=>label+g[k]).join(' / ')])])
 return intro+card(filtered.length+' 条线索 · '+new Set(filtered.map(v=>v.r.id)).size+' 场',rows?rows+'<div class="between"><span class="muted tiny">'+(c.shared?'核对状态同步至团队':'核对状态仅保存在本机')+'</span>'+paging+'</div>':'<div class="empty">当前筛选范围内未发现线索</div>',paging)
}
