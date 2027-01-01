// Analysis views read the same runs as replay. Every time link uses a run, seat and minute.
const sum = a => a.reduce((v, n) => v + (Number.isFinite(n)?n:0), 0)
const valid = Number.isFinite
const within = (x,begin,end) => valid(x)&&x>=begin&&x<=end
const count = (a,f) => a.filter(f).length
const format = (c,n,unit='') => valid(n)?c.num(n)+unit:'—'
const point = (p,t) => p.minutes[t]?.t===t?p.minutes[t]:p.minutes.find(m=>m.t===t)
const person = (r,id) => r.players.find(p=>p.id===id)
const seatIds = runs => unique(runs.flatMap(r=>r.players.map(p=>p.id))).sort((a,b)=>a-b)
const playerOptions = (c,runs) => seatIds(runs).map(i=>[i,c.people[i]||'玩家 '+(i+1)])
const unique = a => [...new Set(a)]
const median = a => {
  a=a.filter(valid)
  if (!a.length) return null
  const v = [...a].sort((x,y) => x-y)
  return (v[Math.floor(v.length/2)] + v[Math.floor((v.length-1)/2)]) / 2
}
const round = n => valid(n)?Number(n.toFixed(1)):null
const duration = n => n == null ? '—' : round(n) + ' 分'
const session = r => '第 ' + String(r.id).padStart(2, '0') + ' 场'
const label = r => session(r) + ' · ' + r.version
const note = s => '<div class="muted tiny">' + s + '</div>'
const vstack = (...rows) => '<div style="display:grid;gap:12px;min-width:0">' + rows.join('') + '</div>'
const horizontal = (...rows) => '<div class="row">' + rows.join('') + '</div>'
const wrap = text => '<span style="display:block;min-width:140px;max-width:min(350px,100%);white-space:normal;overflow-wrap:anywhere">' + text + '</span>'
const play = (c,r,id,t) => c.btn(c.icon('play') + ' ' + t + '′', () => c.jump(r.id,id,t), 'small')
const who = (c,id,runs) => c.btn(c.who(id), () => c.go('players',{pid:id,...(runs?.length===1?{rid:runs[0].id}:{})}), 'small ghost')
const frac = (c,a,b) => b ? c.pct(a,b) : '—'
const clips = runs => runs.flatMap(r => r.players.map(p => ({r,p})))
const blank = text => '<div class="inset muted">' + text + '</div>'
const rare = ['普通','优秀','稀有','史诗','传说']
const palette = ['var(--muted)','var(--green)','var(--blue)','var(--purple)','var(--gold)']
const frames = p => p.steps.filter(s => s.t>0&&s.t%5===0)
const signed = (c,n) => (n>0?'+':'')+c.num(n)
const pinPlay = (c,r,id,t) => horizontal(play(c,r,id,t),c.pinBtn(r.id,id,t))
const item = (c,x) => c.btn(c.mod(x.name),()=>c.go('life',{uid:x.uid}),'small ghost')
const total = (arr,key) => sum(arr.map(x=>x[key]))
const cap=(r,key)=>!r.live||r.capabilities?.[key]===true
const coverage=(c,runs,keys)=>{
  if(!c.isLive&&!runs.some(r=>r.live))return ''
  const labels={chains:'命中链',economy:'流水',team:'协作',bosses:'首领',deaths:'倒地',casts:'施放',loot:'获得',feedback:'体验',waves:'刷新'}
  const missing=keys.filter(k=>runs.some(r=>!cap(r,k))).map(k=>labels[k]+' '+count(runs,r=>cap(r,k))+'/'+runs.length+' 场')
  return '<div class="inset">'+note('实机样本以席位汇总，同一席位跨场可能是不同玩家。'+(missing.length?'以下证据覆盖不全，缺失记录不能解读为零次。'+missing.join(' · '):'仅按已上报事件统计。'))+'</div>'
}
const exportButton=(c,rows,name)=>c.exportCSV&&rows.length>1?c.btn(c.icon('download',14)+' 导出本表 '+(rows.length-1)+' 行',()=>c.exportCSV(rows,name),'small'):''
const statusOf=p=>p.formed!=null?'已成型':p.formedStatus==='未成型'?'未成型':'未评价'
const annotated=p=>statusOf(p)!=='未评价'
const observed=(p,start,end)=>{
  if(end<=start||!p)return false
  for(let t=start+1;t<=end;t++){const m=point(p,t);if(!m||m.observed===false)return false}
  return true
}
const stamp=t=>valid(t)?t+'′':'—'
const handList=p=>[p?.left,p?.right].map(a=>a?.join(' → ')||'空').join(' ｜ ')
const tmName=(c,i)=>c.esc(c.people[i]??('玩家 '+(i+1)))
const stages = [0,30,60,90]
const stageLabel = t => t===90?'90′ 至结束':t+'′ 至 '+(t+30)+'′ 前'
const inStage = (time,t) => t===-1 || (time>=t && (time<t+30 || t===90))
const stagePicker = (c,key,t,reset={}) => picker(c,key,[[-1,'全程'],...stages.map(t=>[t,stageLabel(t)])],t,reset)
function showDetail(c,patch){
  c.set(patch)
  if(typeof document!=='undefined') document.querySelector('#obs-detail')?.scrollIntoView({block:'start'})
}
const detailTitle = title => '<span id="obs-detail" style="scroll-margin-top:95px">'+title+'</span>'

// Contexts can be narrowed by the app header after a local selection.
function picker(c,key,options,selected,reset={}) {
  const change = c.on(e => c.set({...reset,[key]:options[e.currentTarget.selectedIndex][0]}), 'change')
  return '<select aria-label="'+c.esc(options[0][1])+'" '+change+'>'+options.map(([v,l]) =>
    '<option value="'+c.esc(String(v))+'"'+(v===selected?' selected':'')+'>'+c.esc(l)+'</option>').join('')+'</select>'
}
function scope(c, withPlayers=false) {
  const id = c.runs.find(r=>r.id===c.s.rid)?.id ?? -1
  const runs = id===-1 ? c.runs : c.runs.filter(r=>r.id===id)
  const pid = withPlayers && Number.isInteger(c.s.pid) && c.people[c.s.pid] ? c.s.pid : -1
  const entries = clips(runs).filter(x => pid===-1 || x.p.id===pid)
  const reset = {page:0,focus:null,pair:null,mEvent:null,tmPage:0,cvPage:0,cvEvent:null,ecBlockPage:0}
  const pickRun = picker(c,'rid',[[-1,'全部 '+c.runs.length+' 场'],...c.runs.map(r=>[r.id,label(r)])],id,reset)
  const pickPlayer = withPlayers ? picker(c,'pid',[[-1,'全体玩家'],...playerOptions(c,c.runs)],pid,reset) : ''
  return {runs,entries,tools:horizontal(pickRun,pickPlayer)}
}
function pager(c,data,render,size=9,key='page') {
  if (!data.length) return blank('这个范围内暂无匹配记录，试试其他筛选条件。')
  const pages = Math.ceil(data.length/size)
  const page = Math.min(pages-1, Math.max(0,Number.isInteger(c.s[key])?c.s[key]:0))
  const rows = render(data.slice(page*size,(page+1)*size))
  if (pages===1) return rows
  const pageButton = (i,txt) => i>=0 && i<pages ?
    c.btn(txt,()=>c.set({[key]:i,mEvent:null,...(key==='cvPage'?{cvEvent:null}:{})}),'small') : '<button class="btn small" disabled>'+txt+'</button>'
  return vstack(rows,'<div class="between">'+note('共 '+data.length+' 条记录')+
    horizontal(pageButton(page-1,'上一页'),note((page+1)+' / '+pages),pageButton(page+1,'下一页'))+'</div>')
}

// A snapshot at minute t accumulates combat in (t-5, t]. Equipment changes
// at t are visible in the snapshot, but first affect combat in minute t+1.
const equipment = s => [s?.leftIds||s?.left||[],s?.rightIds||s?.right||[]].map(a=>a.join('|')).join('/')
const area = s => s?.battleZone||s?.zone||'未知区域'
function windows(p){
  return frames(p).map(s=>{
    const t=s.t
    const within=m=>valid(m)&&m>t-5&&m<=t
    const minutes=p.minutes.slice(Math.max(0,t-4),t+1).filter(m=>m&&within(m.t))
    const changes=m=>m?.t>0&&equipment(m)!==equipment(point(p,m.t-1))
    const deaths=p.deaths.filter(d=>within(d.t))
    const bosses=unique(minutes.map(m=>m.boss).filter(Boolean))
    const active=p.loot.filter(x=>within(x.active))
    const changed=p.minutes.slice(t-5,t).some(changes)
    const switchAtEnd=changes(minutes.at(-1))
    const incomplete=minutes.length!==5||minutes.some(m=>m.observed===false||valid(m.seconds)&&m.seconds<59)
    const segment=area(s)+' · '+(bosses.join('、')||'普通敌群')
    return {...s,deaths,bosses,active,changed,switchAtEnd,segment,incomplete,minutes,formed:within(p.formed)}
  })
}
function describe(arr,gate){
  return arr.slice(1).map((cur,i)=>{
    const old=arr[i],next=arr[i+2],prior=arr[i-1]
    const delta=cur.dps-old.dps
    const up=!cur.incomplete&&!old.incomplete&&old.dps>0&&delta*100>=old.dps*gate
    const tags=[]
    if(old.deaths.length) tags.push('前窗倒地')
    if(cur.deaths.length) tags.push('本窗倒地')
    if(area(old)!==area(cur)) tags.push('跨区')
    if(old.bosses.join()!==cur.bosses.join()) tags.push(cur.bosses.length?'进入首领战':'离开首领战')
    if(cur.changed) tags.push('换装')
    if(cur.switchAtEnd) tags.push('窗末换装')
    if(cur.active.length) tags.push('新装生效')
    if(cur.formed) tags.push('标记成型')
    let kind
    if(cur.incomplete||old.incomplete||!old.fight||!cur.fight||!old.dps) kind='无可比战斗'
    else if(delta>0&&old.deaths.length&&!cur.deaths.length) kind='倒地恢复'
    else if(cur.deaths.length||old.deaths.length) kind='倒地干扰'
    else if(!up) kind=delta>0?'小幅上升':delta<0?'回落':'持平'
    else if(!next?.fight||next.incomplete||next.deaths.length||old.segment!==cur.segment||cur.segment!==next.segment){
      kind='待验证'
      if(!next?.fight) tags.push('缺少后窗')
      else if(next.deaths.length) tags.push('后窗倒地')
      else if(cur.segment!==next.segment) tags.push('后窗换场')
    }else kind=(next.dps-old.dps)*100>=old.dps*gate?'持续提升':'短暂爆发'
    const earlier=arr.slice(Math.max(0,i-2),i+1)
    const later=arr.slice(i+2,i+4)
    const comparable=w=>!w.incomplete&&w.fight>0&&!w.deaths.length&&w.segment===cur.segment&&valid(w.dps)
    const ref=earlier.filter(comparable),post=later.filter(comparable)
    const base=median(ref.map(w=>w.dps))
    const top=ref.length?Math.max(...ref.map(w=>w.dps)):null
    const verified=ref.length===3&&post.length===2&&comparable(cur)&&base>0
    const stable=verified&&[cur,...post].every(w=>100*(w.dps-base)>=base*gate)
    // Keep the adjacent definition available for old links. The longer check never treats a missing window as zero.
    const rebound=up&&comparable(cur)&&ref.some(w=>w!==old&&w.dps>cur.dps)&&next&&comparable(next)&&next.dps<=top
    const audit=stable?'多窗确认':rebound?'未恢复到前峰':verified?'多窗未达标':'可比窗口不足'
    if(up)tags.push(audit)
    return {t:cur.t,delta,kind,tags,sustained:kind==='持续提升',old,cur,next,prior,up,earlier,later,ref,post,base,top,verified,stable,audit}
  })
}
export function classify(p,gate=20){
  return describe(windows(p),gate).map(({t,delta,kind,tags,sustained,audit,stable,verified,base,top})=>({t,delta,kind,tags,sustained,audit,stable,verified,base,top}))
}
const tone=kind=>({'持续提升':'green','倒地恢复':'blue','短暂爆发':'gold','待验证':'purple','倒地干扰':'red'}[kind]||'')
const eventText = (c,e)=>horizontal(c.badge(e.kind,tone(e.kind)),...e.tags.map(t=>c.badge(t)))
const matchZone=(w,zone)=>zone==='全部'||zone==='普通敌群'&&!w.bosses.length||zone==='首领窗口'&&w.bosses.length||area(w)===zone

// Growth intervals and adjacent-window comparisons answer different questions.
// A skipped window breaks the interval; otherwise the timer would include the
// very interruptions the reader asked to exclude.
function growthAudit(c,hits){
  const visible=hits.filter(e=>e.verified)
  const totals=hits.filter(e=>e.sustained)
  const low=totals.filter(e=>e.audit==='未恢复到前峰')
  const checks=hits.filter(e=>e.stable)
  const setting=k=>()=>c.set({gKind:k,page:0})
  const row=(k,n)=>c.btn(k+' · '+n,setting(k),'small')
  return '<div class="inset">'+vstack(
    horizontal('<strong>六窗复核</strong>',row('多窗确认',checks.length),row('未恢复到前峰',hits.filter(x=>x.audit==='未恢复到前峰').length),row('可比窗口不足',hits.length-visible.length)),
    note('以达到门槛的 '+hits.length+' 次上涨为分母。取前三个同况窗口的中位数，要求本窗和后两个窗口都达标。六个窗口须连续、同区、同首领状态、无倒地且战斗数据完整。可复核 '+visible.length+' 次，短窗判为持续的 '+totals.length+' 次中有 '+low.length+' 次尚未恢复到前峰。')
  )+'</div>'
}
// A two-window accounting bridge, never a counterfactual damage simulation.
// Team bonuses are removed once. Remaining damage is first normalized by
// known growth. Then split the change in damage per combat-second into an
// exposure term and changes of productivity by actual hand and shot.
function bridge(c,r,p,e){
  const {old,cur}=e
  if(!old.fight||!cur.fight||old.incomplete||cur.incomplete)return null
  const defs=new Map(c.mods.map(x=>[x.name,x]))
  const samples=[old,cur]
  const allMinutes=samples.flatMap(w=>w.minutes)
  const natural=allMinutes.length===10&&allMinutes.every(m=>m.natural>0)
  const chainOK=cap(r,'chains')
  const hasTeams=cap(r,'team')
  function take(w){
    const totals={base:0,team:0,known:0}
    const chains=[],load=new Map()
    const seen=new Set()
    let reconciled=chainOK
    for(const m of w.minutes){
      const mult=natural?m.natural:1
      const group=(p.chains||[]).filter(y=>y.t===m.t)
      const bonus=hasTeams?total(r.team.filter(s=>s.to===p.id&&s.t===m.t),'bonus'):0
      const safe=bonus>=0&&bonus<=m.damage
      if(!safe||!valid(m.damage))return null
      totals.team+=bonus
      totals.base+=(m.damage-bonus)/mult
      if(!chainOK||total(group,'damage')!==m.damage||total(group,'bonus')!==bonus)reconciled=false
      for(const x of group){
        const k=x.names?.findIndex(n=>defs.get(n)?.type==='弹体')
        const shot=x.uids?.[k]||x.names?.[k]
        if(k==null||k<0||!shot||!valid(x.damage)){reconciled=false;continue}
        const uid=x.hand+'|'+shot
        const full=uid+'|'+(x.uids?.length?x.uids:x.names).join('/')
        const value=(x.damage-(x.bonus??0))/mult
        chains.push({uid,full,value})
        seen.add(full)
        load.set(uid,true)
      }
    }
    const real=w.damage/w.fight
    if(!valid(real)||Math.abs(w.damage-total(w.minutes,'damage'))>0.01)return null
    const team=totals.team/w.fight
    const base=totals.base/w.fight
    const rate=valid(w.engaged)&&w.engaged>0&&w.engaged<=w.fight?w.engaged/w.fight:null
    return {real,team,base,natural:real-team-base,rate,reconciled,chains,seen,load}
  }
  const a=take(old),b=take(cur)
  if(!a||!b)return null
  const both=a.reconciled&&b.reconciled
  const factor=a.rate&&b.rate?b.rate/a.rate:1
  const exposure=(factor-1)*a.base
  let shot=0,mods=0
  if(both){
    for(const [now,other,w,scale] of [[a,b,old,-factor],[b,a,cur,1]]){
      for(const x of now.chains){
        if(other.seen.has(x.full))continue
        if(!other.load.has(x.uid))shot+=scale*x.value/w.fight
        else mods+=scale*x.value/w.fight
      }
    }
  }
  const residual=b.base-a.base-exposure-shot-mods
  const diff=b.real-a.real
  const columns=[
    ['团队直接增量',hasTeams?b.team-a.team:null,'命中者的直接加成'],
    ['自然成长项',natural?b.natural-a.natural:null,'由实际记录的自然倍率剥离'],
    ['参战时间占比',a.rate&&b.rate?exposure:null,'固定前窗行动效率，换用本窗有效行动占比'],
    ['弹体出入',both?shot:null,'同一手仅在一窗命中的弹体实例'],
    ['修饰与手序',both?mods:null,'两窗都有该弹体，只有一窗出现该手序'],
    ['其余变化',residual,'同链发挥、走位、敌群与未拆分的影响']
  ]
  return {diff,columns}
}
function bridgeCard(c,r,p,e){
  const estimate=bridge(c,r,p,e)
  if(!estimate)return note('两窗战斗或伤害记录不完整，暂不拆分。')
  const {diff,columns}=estimate
  const ordered=columns.filter(x=>valid(x[1])).sort((a,b)=>Math.abs(b[1])-Math.abs(a[1]))
  const rest=columns.filter(x=>!valid(x[1]))
  const csv=[['场次','玩家','前窗结束','本窗结束','变化项','秒伤差值','计算口径'],...columns.map(([k,n,txt])=>[r.id,p.name,e.old.t,e.t,k,n,txt])]
  return vstack('<div class="between"><strong>秒伤变化拆分　'+signed(c,diff)+'</strong>'+exportButton(c,csv,'成长拆分')+'</div>',
    c.bars(ordered.map(([k,n])=>[k,Math.abs(n),n>0?'var(--green)':'var(--accent)',signed(c,n)])),
    rest.length?note('缺少依据，暂不能分离 · '+rest.map(x=>x[0]).join('、')):'',
    '<details><summary>如何计算各项</summary>'+c.table(['变化项','秒伤差值','计算依据'],columns.map(([k,n,txt])=>[k,n==null?'—':signed(c,n),wrap(txt)]))+'</details>',
    note('按原始伤害除以战斗秒数重算，和曲线取整差值略有出入。依序扣除联动、自然倍率，再按前窗行动效率计算参战变化。弹体和手序只在逐链伤害能对账时拆出，按实际命中归组。顺序会影响分配，不能由此推断单卡的净收益。'))
}
function progress(arr,gate,clean=false){
  let base=null,longest=0,start=null
  for(const pt of arr){
    if(pt.incomplete||!pt.fight||clean&&pt.deaths.length){base=null;continue}
    if(!base){base=pt;continue}
    if(pt.t-base.t>longest){longest=pt.t-base.t;start=base.t}
    if(pt.dps>0&&(pt.dps-base.dps)*100>=base.dps*gate)base=pt
  }
  const peak=arr.filter(x=>x.fight&&!x.incomplete).reduce((a,b)=>a.dps>b.dps?a:b,{dps:-1,t:0})
  return {longest,start,peak}
}
function growthDetail(c,r,p,events,t){
  const e=events.find(x=>x.t===t)
  if(!e)return note('从第 10 分钟起才有两个完整的五分钟窗口可比较。')
  const {old,cur,prior,next}=e
  const context=[...e.earlier,cur,...e.later]
  const marks=p.notes.filter(m=>m.t>t-10&&m.t<=t)
  const actions=horizontal(pinPlay(c,r,p.id,t),
    c.btn('多场对比',()=>c.go('compare',{rid:r.id,pid:p.id,t}),'small'),
    c.btn('添加标记',()=>c.mark(r.id,p.id,t),'small'))
  const evidence=[
    ...old.deaths.concat(cur.deaths).map(d=>horizontal(play(c,r,p.id,d.t),c.badge('倒地','red'),d.enemy+' · '+d.reason)),
    ...cur.active.map(x=>horizontal(play(c,r,p.id,x.active),c.badge('首次命中','green'),item(c,x))),
    ...marks.map(n=>horizontal(play(c,r,p.id,n.t),c.badge(c.esc(n.source)+' · '+c.esc(n.type)),wrap(c.esc(n.text))))
  ]
  let verdict='前一窗 '+c.num(old.dps)+' → 本窗 '+c.num(cur.dps)+'，差值 '+signed(c,e.delta)+'。'
  if(e.kind==='倒地恢复'){
    verdict+=prior&&!prior.deaths.length&&prior.fight?'与倒地前的 '+prior.t+'′ 窗口比较，差值为 '+signed(c,cur.dps-prior.dps)+'。':'缺少连续且未倒地的更早窗口。'
  }else if(e.kind==='持续提升'||e.kind==='短暂爆发'){
    verdict+='下一窗 '+c.num(next.dps)+(e.sustained?' 仍达到':' 低于')+'相同基线的提升门槛。'
  }
  if(cur.switchAtEnd)verdict+='第 '+t+' 分钟末的换装从下一分钟开始影响输出。'
  return vstack(
    '<div class="between">'+horizontal(c.who(p.id),'<strong>'+t+'′</strong>',eventText(c,e))+actions+'</div>',
    '<div class="inset">'+vstack(verdict,horizontal(c.badge(e.audit,e.stable?'green':e.verified?'orange':''),
      '同况前窗 '+e.ref.length+' / 3 · 中位 '+format(c,e.base)+' · 前峰 '+format(c,e.top)+' · 同况后窗 '+e.post.length+' / 2'))+'</div>',
    c.table(['战斗窗口','敌群','有效秒伤','战斗秒','有效施放','每战斗分击杀','受击','倒地','窗口末双手'],context.map(w=>[
      (w.t-5)+'–'+w.t+'′ '+(w===cur?c.badge('本窗','orange'):''),w.segment,c.num(w.dps),w.fight,w.casts,
      w.fight?round(w.kills*60/w.fight):'—',w.hits,w.deaths.length,wrap(c.esc(handList(w)))
    ])),
    bridgeCard(c,r,p,e),
    evidence.length?horizontal(...evidence):note('前后两窗无倒地或所选来源标记，本窗无装备首次命中。')
  )
}
function growthEvents(c,r,all,gate){
  const kinds=['多窗确认','未恢复到前峰','多窗未达标','可比窗口不足','所有变化','达到门槛','持续提升','短暂爆发','倒地恢复','待验证','新装生效','标记成型','换装','回落','倒地干扰']
  const selected=kinds.includes(c.s.gKind)?c.s.gKind:'达到门槛'
  const zones=['全部','普通敌群','首领窗口',...unique(all.flatMap(x=>x.arr.map(area)))]
  const zone=zones.includes(c.s.gZone)?c.s.gZone:'全部'
  const clean=c.s.gClean===true,local=c.s.gRuns==='本场'
  const pid=c.people[c.s.gPid]?c.s.gPid:-1
  const pool=all.filter(x=>(!local||r===x.r)&&(pid===-1||x.p.id===pid))
  const rows=pool.flatMap(x=>x.events.filter(e=>matchZone(e.cur,zone)&&
    (!clean||!e.old.deaths.length&&!e.cur.deaths.length)).map(e=>({...e,r:x.r,p:x.p})))
  const hits=rows.filter(e=>e.up)
  const list=rows.filter(e=>selected==='所有变化'||selected==='达到门槛'&&e.up||e.kind===selected||e.tags.includes(selected))
    .sort((a,b)=>Math.abs(b.delta)-Math.abs(a.delta)||b.r.id-a.r.id)
  const reset={page:0}
  const controls=horizontal(
    picker(c,'gRuns',[['全部','全局筛选场次'],['本场',session(r)]],local?'本场':'全部',reset),
    picker(c,'gPid',[[-1,'全体玩家'],...playerOptions(c,c.runs)],pid,reset),
    picker(c,'gZone',zones.map(z=>[z,z==='全部'?'全部敌群':z]),zone,reset),
    picker(c,'gClean',[[false,'含倒地窗口'],[true,'排除前 / 本窗倒地']],clean,reset),
    picker(c,'gKind',kinds.map(k=>[k,k]),selected,reset)
  )
  const count=k=>hits.filter(e=>e.kind===k).length
  const table=pager(c,list,items=>c.table(['场次 / 玩家','定位曲线','前窗 → 本窗','差值','归类','同窗线索','本窗敌群','复盘'],items.map(e=>[
    label(e.r)+' · '+e.p.name,c.btn(e.t+'′ '+c.icon('link',13),()=>c.go('growth',{...c.s,rid:e.r.id,pid:e.p.id,t:e.t}),'small'),
    c.num(e.old.dps)+' → '+c.num(e.cur.dps),signed(c,e.delta),horizontal(c.badge(e.kind,tone(e.kind)),e.up?c.badge(e.audit,e.stable?'green':e.audit==='未恢复到前峰'?'orange':''):''),
    wrap(e.tags.join(' · ')||'—'),e.cur.segment,pinPlay(c,e.r,e.p.id,e.t)
  ])),6)
  c.exportData([['场次','版本','玩家','分钟','门槛%','前窗秒伤','本窗秒伤','差值','后窗秒伤','归类','线索','前窗敌群','本窗敌群','后窗敌群','生效实例','前窗倒地分钟','本窗倒地分钟','战斗秒','施放','击杀','受击','窗末理论秒伤','法力%','生命%','金币','窗末左手','窗末右手','标记成型分钟','三窗复核','同况前窗数','前窗中位','先前峰值','同况后窗数','后两窗秒伤','变动链路说明'],
    ...list.map(e=>[e.r.id,e.r.version,e.p.name,e.t,gate,e.old.dps,e.cur.dps,e.delta,e.next?.dps,e.kind,e.tags.join(' / '),
      e.old.segment,e.cur.segment,e.next?.segment,e.cur.active.map(x=>x.uid).join(' / '),e.old.deaths.map(d=>d.t).join(' / '),
      e.cur.deaths.map(d=>d.t).join(' / '),e.cur.fight,e.cur.casts,e.cur.kills,e.cur.hits,e.cur.paper,e.cur.mana,e.cur.hp,e.cur.coins,
      e.cur.left.join(' → '),e.cur.right.join(' → '),e.p.formed,e.audit,e.ref.length,e.base,e.top,e.post.length,e.later.map(w=>w.dps).join(' / '),e.cur.changed?'前一窗口末或本窗换装':'无换装'])])
  return c.card('涨幅归因 · '+pool.length+' 人局',vstack(
    controls,
    horizontal(note(rows.length+' 对相邻窗口中，'+hits.length+' 对提升 ≥ '+gate+'%'),
      ...['倒地恢复','持续提升','短暂爆发','待验证','倒地干扰'].map(k=>c.badge(k+' '+count(k),tone(k)))),
    note('按本窗敌群筛选。前窗倒地后回升优先归入恢复。前、本、后三窗同区、首领状态相同且无倒地，后窗相对前窗仍达门槛才算持续提升，跌回门槛以下算短暂爆发。交战环境变化或缺少后窗时待验证。标签可重叠，无法单独证明装备收益。'),
    growthAudit(c,hits),
    '<div class="between"><strong>'+selected+' · '+list.length+' 条</strong>'+note('按差值绝对值排序 · CSV 导出此表')+'</div>',table
  ))
}

export function growth(c) {
  if(!c.runs.length)return blank('当前筛选没有对局。')
  const r=c.runs.find(x=>x.id===c.s.rid)||c.runs[0]
  const gate=[10,20,30].includes(c.s.gate)?c.s.gate:20
  const all=clips(c.runs).map(x=>{
    const arr=windows(x.p)
    return {...x,arr,events:describe(arr,gate),...progress(arr,gate)}
  })
  const own=all.filter(x=>x.r===r)
  if(!own.length)return blank('尚未记录玩家。')
  const formed=own.map(x=>x.p.formed).filter(v=>v!=null)
  const high=own.reduce((a,b)=>a.peak.dps>b.peak.dps?a:b)
  const waiting=own.reduce((a,b)=>a.longest>b.longest?a:b)
  const selected=own.find(x=>x.p.id===c.s.pid)||own[0]
  const best=selected.events.find(e=>e.stable)||selected.events.find(e=>e.sustained)||[...selected.events].sort((a,b)=>b.delta-a.delta)[0]
  const t=Math.min(r.minutes,Math.max(0,5*Math.ceil((Number.isFinite(c.s.t)?c.s.t:best?.t??r.minutes)/5)))
  const choices=[['dps','有效秒伤'],['trend','同区中位'],['paper','理论秒伤'],['mana','法力'],['hp','生命'],['coins','金币'],['casts','有效施放']]
  const key=choices.some(([k])=>k===c.s.metric)?c.s.metric:'dps'
  const unit=['hp','mana'].includes(key)?'%':''
  const values=own.map(({arr,p})=>({name:p.name,color:c.colors[p.id],values:p.steps.map((pt,i)=>{
    if(key!=='trend')return pt[key]
    if(!i||!pt.fight||!arr[i-1]||arr[i-1].deaths.length)return null
    return median(arr.slice(Math.max(0,i-3),i).filter(x=>x.fight&&!x.deaths.length&&x.segment===arr[i-1].segment).map(x=>x.dps))
  })}))
  const summary=c.stats([
    ['成型时间中位数',duration(median(formed)),formed.length+' 人已标记 · '+count(own,x=>statusOf(x.p)==='未成型')+' 未成型 · '+count(own,x=>!annotated(x.p))+' 未评价'],
    ['成型时间差',formed.length>=2?duration(Math.max(...formed)-Math.min(...formed)):'—','仅比较已标记者'],
    ['最高有效秒伤',high.peak.t?c.num(high.peak.dps):'—',high.peak.t?c.esc(high.p.name)+' · '+high.peak.t+'′':'等待完整五分钟窗'],
    ['最长提升间隔',waiting.start==null?'—':duration(waiting.longest),waiting.p.name+' · 按 '+gate+'% 门槛']
  ])
  const points=selected.p.steps.map(e=>e.t)
  const chart=c.card(label(r)+' · '+own.length+' 人同步曲线',vstack(
    c.line(values,points.map(v=>v+'′'),{height:225,unit,selected:points.indexOf(t),onPoint:i=>c.set({t:points[i]})}),
    note(key==='trend'?'显示最近三个窗口中，同区且首领状态相同的有效秒伤中位数。排除倒地和无战斗的窗口，断点代表当前窗口不可用。':'点击曲线查看对应窗口。有效秒伤按近 5 分钟的战斗秒数计算，理论秒伤取最后一分钟的预测，装配和资源取窗口末状态。'),
    '<div class="between"><strong>窗口证据</strong>'+horizontal(
      picker(c,'pid',r.players.map(p=>[p.id,p.name]),selected.p.id),
      picker(c,'t',points.map(v=>[v,v+' 分钟']),t))+'</div>',
    growthDetail(c,r,selected.p,selected.events,t)
  ),c.tabs('metric',choices,'dps'))
  const intervals=c.card('成长节奏 · '+session(r),vstack(
    c.table(['玩家','标记成型','最长间隔','定位区间','峰值秒伤','峰值回看','参照时刻 '+t+'′','理论 / 实际秒伤'],own.map(({p,start,longest,peak},i)=>{
      const j=p.steps.findIndex(x=>x.t===t),a=p.steps[j],v=values[i].values[j]
      return [who(c,p.id,[r]),duration(p.formed),peak.t?duration(longest):'—',start==null?'—':c.btn(start+'′ → '+(start+longest)+'′',()=>c.go('growth',{...c.s,pid:p.id,t:start+longest}),'small'),
        peak.t?c.num(peak.dps):'—',peak.t?play(c,r,p.id,peak.t):'—',v==null?'—':c.num(v)+unit,format(c,a?.paper)+' / '+format(c,a?.dps)]
    })),note('从第 5 分钟起，较上次基线增加至少 '+gate+'% 才重设基线。最长间隔含最后一次提升至结束，可能受峰值影响。它只反映数值节奏。')
  ))
  const compare=c.card('门槛敏感性 · '+all.length+' 人局',vstack(
    c.table(['门槛','间隔 ≥ 45 分','其中曾倒地','剔除倒地后 ≥ 45 分'],[10,20,30].map(g=>{
      const blocked=all.map(x=>({...x,...progress(x.arr,g)})).filter(x=>x.longest>=45)
      const interrupted=blocked.filter(x=>x.p.deaths.some(d=>d.t>x.start-5&&d.t<=x.start+x.longest))
      return [c.btn(g+'%',()=>c.set({gate:g,page:0}),g===gate?'small primary':'small'),blocked.length+' / '+all.length,interrupted.length,all.filter(x=>progress(x.arr,g,true).longest>=45).length]
    })),note('以最长间隔为准，含起始基线窗。剔除倒地后从下一个完整窗口重新计时，观察时间也会随之缩短。')
  ))
  const long=[...all].filter(x=>x.start!=null).sort((a,b)=>b.longest-a.longest)
  const slow=c.card('最长提升间隔 · '+gate+'% 门槛',pager(c,long,rows=>c.table(['场次','玩家','间隔','起点'],rows.map(x=>[
    label(x.r),x.p.name,duration(x.longest),pinPlay(c,x.r,x.p.id,x.start)
  ])),4,'gSlow'))
  return '<div class="between">'+horizontal(picker(c,'rid',c.runs.map(x=>[x.id,label(x)]),r.id),note(r.date+' · 单场'))+
    horizontal(note('提升门槛'),c.tabs('gate',[[10,'10%'],[20,'20%'],[30,'30%']],20))+'</div>'+
    coverage(c,c.runs,['casts','chains','team','deaths'])+summary+chart+growthEvents(c,r,all,gate)+intervals+'<div class="grid2">'+compare+slow+'</div>'
}
const pullOutcomes=['自己生效','队友生效','装入未生效','已卸下','赠后未装','留包未装','观察不足','命中未采集']
function drawRecord({r,p}) {
  const draws=p.loot.filter(x=>x.source==='扭蛋').sort((a,b)=>a.t-b.t)
  let streak=0,dry=0
  const events=draws.map((x,i)=>{
    streak=x.rarity==='传说'?0:streak+1
    dry=Math.max(dry,streak)
    // Count one physical item even after a transfer. Selection of the payer
    // never removes the recipient's data from the observation window.
    const owners=r.players.flatMap(owner=>owner.loot.filter(m=>m===x||x.uid&&m.uid===x.uid).map(m=>({owner,m})))
      .sort((a,b)=>a.m.t-b.m.t||Number(a.m.giftFrom!=null)-Number(b.m.giftFrom!=null))
    const firstUse=owners.filter(o=>o.m.active!=null).sort((a,b)=>a.m.active-b.m.active)[0]
    const equipped=owners.some(o=>o.m.equip!=null)
    const firstEquip=owners.filter(o=>o.m.equip!=null).sort((a,b)=>a.m.equip-b.m.equip)[0]
    const {owner,m}=owners.at(-1)
    const choice=owner.choices?.find(q=>q.uid===m.uid&&q.t===m.t)
    const reason=choice?.reason||m.reason||'未记录'
    const held=x.t+5<=r.minutes&&owners.every((o,j)=>{
      const a=Math.max(x.t,o.m.t),b=Math.min(x.t+5,owners[j+1]?.m.t??r.minutes)
      return b<=a||observed(o.owner,a,b)
    })
    const enough=held&&cap(r,'chains')&&cap(r,'loot')&&m.sent==null
    const quick=enough&&!!firstUse&&firstUse.m.active<=x.t+5
    const status=firstUse?(firstUse.owner.id===p.id?'自己生效':'队友生效'):
      !cap(r,'chains')||!cap(r,'loot')?'命中未采集':!enough?'观察不足':equipped?
      owners.some(o=>o.m.removed!=null)?'已卸下':'装入未生效':x.sent!=null?'赠后未装':'留包未装'
    const left=sum(p.minutes.slice(x.t+1).map(m=>m.fight))
    const branch=!enough?'时间或证据不足':quick?'五分内命中':firstEquip&&firstEquip.m.equip<=x.t+5?'已装未及时命中':'未及时装入'
    return {x,r,p,n:i+1,streak,firstUse,equipped,status,left,owner,firstEquip,reason,enough,quick,choice,branch}
  })
  return {r,p,events,dry,first:events.find(e=>e.x.rarity==='传说')}
}
function blockedEpisodes(entries){
  const result=[]
  for(const {p,r} of entries){
    const pending=new Map()
    for(const x of p.ledger){
      if(x.kind==='余额不足'){
        const purpose=x.purpose||(r.live?'未知':'扭蛋')
        let episode=pending.get(purpose)
        if(!episode){
          episode={r,p,t:x.t,last:x.t,first:x,attempts:0,end:null,purpose}
          pending.set(purpose,episode)
          result.push(episode)
        }
        episode.attempts++
        episode.last=x.t
      }
      const episode=pending.get(x.kind)
      if(episode&&x.delta<0&&!x.inferred){
        episode.end=x.t
        pending.delete(x.kind)
      }
    }
  }
  return result.sort((a,b)=>b.r.id-a.r.id||b.t-a.t)
}
const pullCost=a=>a.length&&a.every(x=>valid(x.x.cost))?sum(a.map(e=>e.x.cost)):null
function opportunityTable(c,pulls,blocks){
  const groups=stages.map(t=>{
    const a=pulls.filter(k=>inStage(k.x.t,t))
    const cohort=a.filter(k=>k.enough)
    const used=cohort.filter(k=>k.firstEquip?.m.equip<=k.x.t+5)
    const hits=cohort.filter(k=>k.quick)
    const tooLate=count(a,k=>k.x.t+5>k.r.minutes)
    const missing=a.length-cohort.length-tooLate
    const spend=pullCost(cohort)
    const single=hits.length&&spend!=null?round(spend/hits.length):null
    const denied=blocks.filter(k=>k.purpose==='扭蛋'&&inStage(k.t,t))
    const closed=denied.filter(e=>e.end!=null)
    return {t,a,cohort,tooLate,missing,used,hits,spend,single,denied,closed}
  })
  const inspect=t=>showDetail(c,{ecStage:t,ecView:'pulls',ecStatus:'全部',ecBranch:'可观察',rarity:'全部',page:0})
  const reasonGroups=ranked(pulls.filter(e=>e.enough&&!e.equipped),'reason')
  const stageRows=[['阶段','实抽','时间不足','数据不足','可观察','五分内装入','五分内命中','可观察支出','每件及时命中花费','余额不足段','随后购买段','闭合等待中位分钟'],
    ...groups.map(g=>[stageLabel(g.t),g.a.length,g.tooLate,g.missing,g.cohort.length,g.used.length,g.hits.length,g.spend,g.single,
      g.denied.length,g.closed.length,median(g.closed.map(x=>x.end-x.t))])]
  const inspectReason=title=>showDetail(c,{ecView:'pulls',ecStage:-1,ecStatus:'全部',ecBranch:'未装原因',ecReason:title,rarity:'全部',page:0})
  const rows=groups.map(g=>[
    c.btn(stageLabel(g.t),()=>inspect(g.t),'small'),g.a.length,g.tooLate+' / '+g.missing,g.cohort.length,
    g.used.length+' · '+frac(c,g.used.length,g.cohort.length),g.hits.length+' · '+frac(c,g.hits.length,g.cohort.length),
    frac(c,g.hits.length,g.used.length),format(c,g.single),g.closed.length+' / '+g.denied.length
  ])
  const costed=groups.filter(g=>g.single!=null)
  return c.card('从抽到打出 · 同样观察 5 分钟',vstack(
    c.table(['抽取时段','实抽','时间短 / 缺记录','可观察','装入 / 可观察','命中 / 可观察','命中 / 装入','每件及时命中成本','缺钱后成交 / 段数'],rows),
    note('点时段查看可观察的实物。以抽取者为分母，转赠后沿同一编号追踪。装入和命中均限抽取后 5 分钟。每件成本 = 可观察抽取消费总额 ÷ 及时命中的实物数。追踪时间不足与命中记录缺失单列。'),
    '<div class="grid2">'+vstack('<strong>最终未装入的选择理由</strong>',
      reasonGroups.length?c.bars(reasonGroups.map(g=>[c.btn(c.esc(g.title),()=>inspectReason(g.title),'small ghost'),g.values.length,'var(--blue)'])):blank('可观察样本里尚无未装入记录。'),
      note('统计最终持有人的决定。主动保留成熟构筑不等于想换却换不了，原因未知时不作推断。'))+
      vstack('<strong>平均花费 · 每件及时命中</strong>',
        costed.length?c.bars(costed.map(g=>[stageLabel(g.t),g.single,'var(--gold)',c.num(g.single)+' 金'])):blank('等待花费已知且有及时命中的样本。'),
        note('单抽更贵或换装率更低都会提高平均成本。先核对可选替代、重复与手牌，再单独测试价格。'))+'</div>'
  ),exportButton(c,stageRows,'抽取机会'))
}
function episodesPanel(c,blocks){
  const closed=blocks.filter(e=>e.end!=null)
  const delay=median(closed.map(e=>e.end-e.t))
  const gapRate=frac(c,closed.length,blocks.length)
  const attempts=sum(blocks.map(e=>e.attempts))
  const tags=horizontal(c.badge(attempts+' 次不足'),c.badge(blocks.length+' 段等待','blue'),
    c.badge('随后成交 '+closed.length+' 段 · '+gapRate,'green'),c.badge('仍未见成交 '+(blocks.length-closed.length)+' 段','orange'))
  return c.card('余额不足 · 重复尝试按段合并',vstack(tags,
    note('同一人局内按消费用途分段，从第一次余额不足到下一次同用途支付。用途未知的记录不推定成交。已成交者等待中位 '+duration(delay)+'。未见成交可能来自离开、结束或缺记录，不能推断放弃。'),
    horizontal(c.btn('看等待明细',()=>showDetail(c,{ecView:'blocks',ecStage:-1,ecClosed:'全部',page:0}),'small'),
      c.btn('只看未闭合',()=>showDetail(c,{ecView:'blocks',ecStage:-1,ecClosed:'未见成交',page:0}),'small'))))
}
function blockDetails(c,blocks,stage){
  const k=['已成交','未见成交'].includes(c.s.ecClosed)?c.s.ecClosed:'全部'
  const list=blocks.filter(e=>inStage(e.t,stage)&&(k==='全部'||(e.end!=null)===(k==='已成交')))
  const deficit=x=>valid(x.price)&&valid(x.balance)?Math.max(0,x.price-x.balance):null
  const time=m=>m.end==null?null:m.end-m.t
  const nearby=e=>e.p.notes.filter(n=>n.t>=e.t-1&&n.t<=Math.min(e.end??e.last,e.last+1))
  const csv=[['场次','版本','玩家','用途','首次不足','末次不足','尝试次数','首次缺口','下次购买','闭合等待分钟','附近标记'],
    ...list.map(e=>[e.r.id,e.r.version,e.p.name,e.purpose,e.t,e.last,e.attempts,deficit(e.first),e.end,time(e),nearby(e).map(n=>n.type+' '+n.text).join(' / ')])]
  const html=vstack(horizontal(picker(c,'ecClosed',['全部','已成交','未见成交'].map(n=>[n,n]),k,{page:0}),note(list.length+' 段 · 从首次不足算起')),
    pager(c,list,group=>c.table(['场次 / 玩家','用途','首次不足','首次缺口','末次不足','尝试','下一次购买','等待','前后体验','定位'],group.map(e=>[
      label(e.r)+' · '+c.esc(e.p.name),c.esc(e.purpose),play(c,e.r,e.p.id,e.t),format(c,deficit(e.first)),stamp(e.last),e.attempts,
      e.end==null?c.badge('未见成交','orange'):play(c,e.r,e.p.id,e.end),duration(time(e)),
      wrap(nearby(e).map(n=>c.esc(n.text)).join(' · ')||'—'),horizontal(c.pinBtn(e.r.id,e.p.id,e.t),c.btn('缺钱标记',()=>c.go('experience',{rid:e.r.id,pid:e.p.id,context:'缺钱'}),'small'))
    ]))),note('体验取首次不足前 1 分钟到末次不足后 1 分钟，最多截至下次购买。临近的反馈不一定由余额不足引起。'))
  return {html,csv}
}
function drawCurve(c,records) {
  const draw=c.s.ecAxis==='n',key=draw?'n':'t'
  const last=draw?Math.max(...records.map(x=>x.events.length),1):Math.max(...records.map(x=>x.r.minutes))
  const points=Array.from({length:last+1},(_,i)=>i).filter(i=>draw||i%5===0||i===last)
  const selected=points.includes(c.s.ecPoint)?c.s.ecPoint:draw?Math.min(10,last):points.at(-1)
  const unit=draw?' 抽':'′'
  const counts=points.map(v=>{
    const gold=records.filter(x=>x.first&&(draw?x.first.n:x.first.x.t)<=v).length
    const censored=records.filter(x=>(draw?x.events.length:x.r.minutes)<v&&!x.first).length
    return {gold,censored,unknown:records.length-censored-gold}
  })
  const i=points.indexOf(selected),{gold,censored,unknown}=counts[i]
  const reached=counts.findIndex(x=>x.gold*2>=records.length)
  return c.card('累计见金 · '+records.length+' 人局',vstack(
    c.line([{name:'全体已见金',values:counts.map(x=>round(x.gold*100/records.length)),color:'var(--gold)'}],
      points.map(x=>x+unit),{height:172,unit:'%',selected:i,onPoint:i=>c.set({ecPoint:points[i]})}),
    horizontal(picker(c,'ecPoint',points.map(x=>[x,x+unit]),selected),
      c.badge('已见金 '+gold,'gold'),c.badge('到达仍未见金 '+unknown),c.badge('提前结束且无金 '+censored,'blue')),
    note('分母固定为全部人局。未到达该节点且没出金的人局单列。'+(reached<0?'到最后仍未达全体一半。':'第 '+points[reached]+unit+' 首次覆盖至少一半人局。'))
  ),picker(c,'ecAxis',[['t','按分钟'],['n','按抽数']],key,{ecPoint:null}))
}
function economyDetails(c,pulls,ledger,blocks) {
  const byCash=c.s.ecView==='cash',byBlock=c.s.ecView==='blocks'
  const kinds=['全部',...unique([...ledger.map(x=>x.kind),'余额不足'])]
  const kind=kinds.includes(c.s.ecKind)?c.s.ecKind:'全部'
  const rarity=rare.includes(c.s.rarity)?c.s.rarity:'全部'
  const statuses=['全部',...pullOutcomes]
  const branches=['全部','可观察','时间或证据不足','五分内命中','已装未及时命中','未及时装入','未装原因']
  const branch=branches.includes(c.s.ecBranch)?c.s.ecBranch:'全部'
  const reasons=['全部',...unique(pulls.filter(e=>e.enough&&!e.equipped).map(e=>e.reason))]
  const reason=reasons.includes(c.s.ecReason)?c.s.ecReason:'全部'
  const match=e=>branch==='可观察'?e.enough:branch==='未装原因'?e.enough&&!e.equipped&&(reason==='全部'||reason===e.reason):branch==='全部'||branch===e.branch
  const status=statuses.includes(c.s.ecStatus)?c.s.ecStatus:'全部'
  const stage=stages.includes(c.s.ecStage)?c.s.ecStage:-1
  const list=pulls.filter(d=>match(d)&&inStage(d.x.t,stage)&&(rarity==='全部'||d.x.rarity===rarity)&&(status==='全部'||d.status===status))
  const rows=ledger.filter(e=>inStage(e.t,stage)&&(kind==='全部'||e.kind===kind))
  const reset={page:0}
  const detail=byBlock?blockDetails(c,blocks,stage):null
  const view=picker(c,'ecView',[['pulls','扭蛋明细'],['cash','金币流水'],['blocks','缺钱分段']],byCash?'cash':byBlock?'blocks':'pulls',reset)
  if(byBlock){
    c.exportData(detail.csv)
    return c.card(detailTitle('逐笔记录'),vstack(horizontal(stagePicker(c,'ecStage',stage,reset),note('CSV 导出等待明细')),detail.html),view)
  }
  const controls=horizontal(stagePicker(c,'ecStage',stage,reset),
    byCash?picker(c,'ecKind',kinds.map(k=>[k,k==='全部'?'全部流水':k]),kind,reset):
      picker(c,'rarity',['全部',...rare].map(k=>[k,k==='全部'?'全部稀有度':k]),rarity,reset),
    byCash?'':picker(c,'ecStatus',statuses.map(k=>[k,k==='全部'?'所有去向':k]),status,reset),
    byCash?'':picker(c,'ecBranch',branches.map(k=>[k,k==='全部'?'全部观察窗':k]),branch,reset),
    !byCash&&branch==='未装原因'?picker(c,'ecReason',reasons.map(k=>[k,k==='全部'?'全部原因':k]),reason,reset):'',
    note((byCash?rows.length:list.length)+' 条 · CSV 按此表导出'))
  const cashTable=()=>pager(c,rows,data=>c.table(
    ['场次','玩家','分钟','类别','说明','金额','此前余额','之后余额','所需 / 缺口','复盘'],
    data.map(e=>[label(e.r),e.p.name,e.t+'′',c.badge(e.kind,e.kind==='余额不足'?'red':e.delta>0?'green':'orange'),
      wrap(c.esc(e.info)),signed(c,e.delta),c.num(e.balance-e.delta),c.num(e.balance),e.price?e.price+' / '+Math.max(0,e.price-e.balance+e.delta):'—',
      pinPlay(c,e.r,e.p.id,e.t)])))
  const pullTable=()=>pager(c,list,data=>c.table(
    ['场次 / 玩家','抽数','实例档案','稀有度 / 等级','花费','结果','首次生效者','5 分钟观察','剩余战斗','抽取者 → 最终持有人','备选 / 整手耗蓝 / 上限','回看'],
    data.map(({x,p,r,n,status,left,firstUse,choice,reason,owner,branch})=>[label(r)+' · '+c.esc(p.name),'第 '+n+' 抽',item(c,x),
      c.badge(x.rarity,['','green','blue','purple','gold'][rare.indexOf(x.rarity)])+' · '+(x.level??'—'),format(c,x.cost),status,
      firstUse?horizontal(c.esc(firstUse.owner.name),play(c,r,firstUse.owner.id,firstUse.m.active)):'—',branch,duration(left/60),
      wrap(c.esc((x.reason||'未记录')+(owner===p?'':' → '+owner.name+' · '+reason))),wrap(c.esc(choice?.options?.join('、')||'—')+' / '+format(c,choice?.mana)+' / '+format(c,choice?.budget)),
      pinPlay(c,r,p.id,x.t)])))
  c.exportData(byCash?
    [['场次','版本','玩家','分钟','序号','类别','说明','收支','此前余额','之后余额','标价','缺口'],...rows.map(e=>[
      e.r.id,e.r.version,e.p.name,e.t,e.n,e.kind,e.info,e.delta,e.balance-e.delta,e.balance,e.price,Math.max(0,e.price-e.balance+e.delta)])]:
    [['场次','版本','玩家','分钟','抽数','实例编号','模块','稀有度','等级','金币','连抽未出金','本人装入','本人生效','本人卸下','本人送出','最终持有','去向','首次生效者','生效分钟','抽取者余下战斗秒','决策原因','最终持有人决策','5 分钟观察','备选','预计整手耗蓝','预算'],
      ...list.map(({r,p,x,n,streak,owner,status,left,firstUse,branch,reason,choice})=>[r.id,r.version,p.name,x.t,n,x.uid,x.name,x.rarity,x.level,x.cost,streak,
        x.equip,x.active,x.removed,x.sent,owner.name,status,firstUse?.owner.name,firstUse?.m.active,left,x.reason,reason,branch,choice?.options?.join(' / '),choice?.mana,choice?.budget])])
  return c.card(detailTitle('逐笔记录'),vstack(controls,byCash?cashTable():pullTable(),
    note(byCash?'每位玩家按最近时间倒序，同一分钟内按发生顺序。余额不足的机会未扣款。':'点模块名查看同一实例的完整去向。剩余战斗为抽取者获得该卡后的实战总时长。')
  ),view)
}
export function economy(c) {
  const {tools,entries,runs}=scope(c,true)
  if(!entries.length)return tools+blank('当前筛选没有玩家记录。')
  const records=entries.map(drawRecord)
  const blocks=blockedEpisodes(entries)
  const traced=records.filter(o=>cap(o.r,'loot'))
  const enough=records.every(o=>cap(o.r,'loot')&&cap(o.r,'chains'))
  const money=records.every(o=>cap(o.r,'economy'))
  const complete=records.every(o=>cap(o.r,'loot'))
  const pulls=records.flatMap(x=>x.events).sort((a,b)=>b.r.id-a.r.id||b.x.t-a.x.t)
  const graded=pulls.filter(e=>rare.includes(e.x.rarity))
  const ledger=entries.flatMap(({r,p})=>p.ledger.map((e,i)=>({...e,r,p,n:i+1})))
    .sort((a,b)=>b.r.id-a.r.id||b.t-a.t||a.p.id-b.p.id||a.n-b.n)
  const golds=pulls.filter(a=>a.x.rarity==='传说'),luck=records.filter(x=>x.first)
  const denied=ledger.filter(e=>e.kind==='余额不足')
  const cost=a=>a.length?pullCost(a):0
  const idle=a=>a.filter(e=>!e.equipped)
  const spend=sum(entries.map(x=>x.p.spent))
  const delays=golds.filter(e=>e.firstUse).map(e=>e.firstUse.m.active-e.x.t)
  const summary=c.stats([
    ['实抽传说比例',frac(c,golds.length,graded.length),golds.length+' 件 / '+c.num(graded.length)+' 抽'+(graded.length===pulls.length?'':' · 排除 '+(pulls.length-graded.length)+' 件未知稀有度')],
    ['未抽中传说',frac(c,traced.filter(o=>!o.first).length,traced.length),traced.filter(o=>!o.first).length+' / '+traced.length+' 人局 · 含未抽，需有获取记录能力'],
    ['首次爆金中位数',duration(median(luck.map(x=>x.first.x.t))),'只计见金的 '+luck.length+' 人局'],
    ['传说首次生效',duration(median(delays)),enough?delays.length+' / '+golds.length+' 件曾命中 · 含转赠后':'命中追踪不足']
  ])
  const destiny=c.card('传说去向 · '+golds.length+' 件',golds.length?vstack(
    c.bars(pullOutcomes.map((status,i)=>{
      const n=golds.filter(e=>e.status===status).length
      return [status,n,['var(--green)','var(--blue)','var(--red)','var(--purple)','var(--muted)'][i]||'var(--muted)',n+' 件']
    })),
    note('按唯一扭蛋实例计数，生效归于首位命中的玩家。'+golds.filter(e=>e.x.sent!=null).length+' 件被赠出，'+
      unique(golds.map(e=>e.x.name)).length+' 种不同模块。')
  ):blank('当前没有抽到传说的记录。'),golds.length?c.btn('筛选传说',()=>showDetail(c,{rarity:'传说',ecStatus:'全部',ecStage:-1,ecView:'pulls',ecBranch:'全部',page:0}),'small'):'')
  const stagesTable=c.card('抽取时机与剩余机会',vstack(c.table(
    ['获得时间','抽数','抽中传说','曾装入','曾生效','总花费','未装支出','剩余实战中位','扭蛋余额不足'],
    stages.map(t=>{
      const group=pulls.filter(e=>inStage(e.x.t,t))
      return [c.btn(stageLabel(t),()=>showDetail(c,{ecStage:t,ecView:'pulls',ecStatus:'全部',ecBranch:'全部',rarity:'全部',page:0}),c.s.ecStage===t?'small primary':'small'),
        group.length,group.filter(e=>e.x.rarity==='传说').length,complete?frac(c,group.length-idle(group).length,group.length):'—',
        enough?frac(c,group.filter(e=>e.firstUse).length,group.length):'—',format(c,cost(group)),complete?format(c,cost(idle(group))):'—',
        duration(median(group.map(e=>e.left/60))),denied.filter(e=>inStage(e.t,t)&&(!e.r.live||e.purpose==='扭蛋')).length]
    })),note(!complete?'物品记录不足，无法判断未装入支出。':'点击阶段筛选下方逐笔记录。按终局回查所有持有人，始终未装入的支出 '+format(c,cost(idle(pulls)))+' 金币，占扭蛋支出 '+frac(c,cost(idle(pulls)),cost(pulls))+'。剩余实战只计抽取者。备用与尝试也可能有价值。')))
  const balances=c.card('金币收支 · '+entries.length+' 人局',vstack(
    c.bars(unique(ledger.filter(e=>e.kind!=='余额不足').map(e=>e.kind)).map(kind=>{
      const n=total(ledger.filter(e=>e.kind===kind),'delta')
      return [c.esc(kind),Math.abs(n),n>=0?'var(--green)':'var(--accent)',signed(c,n)]
    })),
    note('收入 '+c.num(sum(entries.map(x=>x.p.income)))+' · 支出 '+c.num(spend)+' · 余额 '+c.num(sum(entries.map(x=>x.p.coins)))+
      '。购买时余额不足 '+denied.length+' 次，涉及 '+entries.filter(({p})=>p.ledger.some(e=>e.kind==='余额不足')).length+' 人局。')
  ),c.btn('查看缺钱机会',()=>showDetail(c,{ecView:'cash',ecKind:'余额不足',ecStage:-1,page:0}),'small'))
  const rarities=c.card('扭蛋稀有度 · '+c.num(pulls.length)+' 抽',vstack(
    c.bars([...rare].reverse().map((name,i)=>{
      const n=pulls.filter(x=>x.x.rarity===name).length
      return [name,n,palette[4-i],n+' · '+frac(c,n,graded.length)]
    })),note('每次扭蛋获得一个模块。仅以稀有度已知的抽取计算比例。抽取分布受区域等级和抽取时机影响，无法据此反推配置概率。')
  ))
  const table=c.card('玩家运气与消费',vstack(c.table(
    ['玩家','抽数','最长连续未出金','未出金人局','见金者首金中位','传说装入','扭蛋支出','总支出','余额','钱不够'],
    unique(entries.map(x=>x.p.id)).map(id=>{
      const group=records.filter(x=>x.p.id===id)
      const unlucky=group.reduce((a,b)=>a.dry>b.dry?a:b)
      const until=unlucky.events.find(x=>x.streak===unlucky.dry)
      const draws=group.flatMap(x=>x.events),g=draws.filter(x=>x.x.rarity==='传说')
      const hit=group.filter(x=>x.first)
      return [who(c,id,runs),draws.length,unlucky.dry?c.btn(unlucky.dry+' 抽 · '+session(unlucky.r),()=>c.jump(unlucky.r.id,id,until.x.t),'small'):'0 抽',
        (group.length-hit.length)+' / '+group.length,hit.length?median(hit.map(x=>x.first.n))+' 抽':'—',
        g.filter(e=>e.equipped).length+' / '+g.length,c.num(cost(draws)),c.num(sum(group.map(x=>x.p.spent))),c.num(sum(group.map(x=>x.p.coins))),
        denied.filter(e=>e.p.id===id).length]
    })),note('最长连续未出金在每场重新计数，计入开头和结尾。点次数跳到该段最后一抽。装入含转赠后队友使用。')))
  return '<div class="between"><strong>消费与抽取 · '+entries.length+' 人局</strong>'+tools+'</div>'+summary+
    coverage(c,runs,['loot','economy','chains'])+
    '<div class="grid2">'+(traced.length?drawCurve(c,traced):blank('未记录抽取来源。'))+destiny+rarities+
      (money||ledger.length?balances:blank('未记录金币流水。'))+'</div>'+
    (pulls.length?opportunityTable(c,pulls,blocks)+stagesTable:blank('未观察到扭蛋实物记录。'))+
    (money||blocks.length?episodesPanel(c,blocks):'')+economyDetails(c,pulls,ledger,blocks)+(complete?table:'')
}
const teamKinds = ['湿电','集火','救援','赠物']
const teamColors = ['blue','orange','green','purple']
const teamHelp = {
  全部:'行是发起者，列是受益者或后续命中者。选择格子查看该方向的互动。',
  湿电:'行玩家打湿敌人，列玩家电击该目标。按联动结算计数，明细可追溯到命中编号。',
  集火:'行玩家先命中，列玩家跟进命中同一目标。每次结算记录基础伤害和增伤后结果。',
  救援:'行玩家完成救援，列玩家获救。每次完成的救援记一次。',
  赠物:'行玩家交出模块，列玩家拾取。赠物仅统计已接收的事件。'
}
function relationMap(c,runs,arr,pair) {
  const ids=seatIds(runs),n=ids.length
  const counts=ids.map(i=>ids.map(j=>arr.filter(e=>e.from===i&&e.to===j).length))
  const max=Math.max(...counts.flat(),1)
  let cells = ['<span class="muted tiny">发起 ↘</span>',...ids.map(i=>'<strong class="tiny">'+tmName(c,i)+'</strong>')]
  for(let i=0;i<n;i++){
    cells.push('<strong class="tiny">'+tmName(c,ids[i])+'</strong>')
    for(let j=0;j<n;j++){
      if(i===j){cells.push('<span class="muted">—</span>');continue}
      const cnt = counts[i][j]
      const key = ids[i]+','+ids[j]
      const chosen = pair===key
      const title = tmName(c,ids[i])+' → '+tmName(c,ids[j])+' · '+cnt+' 次'
      const color = cnt?'color-mix(in srgb,var(--accent) '+Math.round(7+cnt/max*38)+'%,var(--panel))':'var(--soft)'
      const click = c.on(()=>c.set({pair:chosen?null:key,page:0}))
      cells.push('<button class="btn small" style="height:42px;background:'+color+
        ';border:2px solid '+(chosen?'var(--accent)':'transparent')+
        ';color:var(--ink);font-weight:650;padding:0;min-width:0" title="'+title+'" aria-label="'+title+'" aria-pressed="'+chosen+'" '+click+'>'+cnt+'</button>')
    }
  }
  return '<div style="display:grid;grid-template-columns:repeat('+(n+1)+',minmax(0,1fr));gap:5px;text-align:center;align-items:center;overflow-wrap:anywhere">'+cells.join('')+'</div>'
}
function participation(c,runs,entries){
  const samples=entries.map(({r,p})=>{
    const points=p.minutes.slice(1).filter(m=>m.observed!==false)
    const peak=points.filter(m=>valid(m.idle)).reduce((a,b)=>a.idle>=b.idle?a:b,{t:0,idle:null})
    const fight=total(points,'fight'),engaged=total(points,'engaged')
    return {r,p,peak,fight,engaged,idle:fight-engaged,missed:total(points,'missed'),casts:total(points,'casts'),
      quality:points.length>0&&points.every(m=>valid(m.engaged)),damage:total(points,'damage'),rate:fight&&points.every(m=>valid(m.engaged))?engaged/fight:null}
  })
  const gaps=runs.map(r=>{
    const members=samples.filter(x=>x.r===r)
    const formed=members.map(x=>x.p.formed).filter(t=>t!=null)
    const fastest=Math.min(...formed),last=Math.max(...formed)
    const spread=formed.length>=2?last-fastest:null
    const amounts=members.map(x=>x.damage)
    const min=Math.min(...amounts),max=Math.max(...amounts)
    const ratio=min?max/min:null
    const lowest=members.filter(x=>x.rate!=null).sort((a,b)=>a.rate-b.rate)[0]
    const active=members.filter(x=>x.rate!=null)
    const gap=active.length>1?Math.max(...active.map(x=>x.rate))-lowest.rate:null
    return {r,formed,spread,ratio,lowest,gap,late:spread>=20,split:ratio>=1.5,unbalanced:gap>=.1,
      missing:members.some(x=>statusOf(x.p)==='未成型'),unknown:members.some(x=>!annotated(x.p))}
  })
  const members=c.card('每个人有多少出手机会 · '+samples.length+' 人局',vstack(
    c.table(['玩家','有效参战率','实战分钟','有效行动分','无行动分','最长连续空档','目标先亡','有效施放','已成型 / 未成型 / 未评价','体验记录'],seatIds(runs).map(i=>{
      const group=samples.filter(x=>x.p.id===i)
      const peak=group.reduce((a,b)=>a.peak.idle>b.peak.idle?a:b)
      const marks=sum(group.map(x=>x.p.notes.length))
      const complete=group.every(x=>x.quality)
      const measured=group.every(x=>cap(x.r,'casts'))
      return [who(c,i,runs),'<b>'+(complete?frac(c,total(group,'engaged'),total(group,'fight')):'—')+'</b>',c.num(round(total(group,'fight')/60)),complete?c.num(round(total(group,'engaged')/60)):'—',
        complete?c.num(round(total(group,'idle')/60)):'—',peak.peak.t?c.btn(peak.peak.idle+' 秒 · '+session(peak.r),()=>c.jump(peak.r.id,i,peak.peak.t),'small'):'—',
        !c.isLive?c.num(total(group,'missed')):'—',measured?c.num(total(group,'casts')):'—',
        ['已成型','未成型','未评价'].map(k=>count(group,x=>statusOf(x.p)===k)).join(' / '),
        c.btn(marks+' 条',()=>c.go('experience',{pid:i,...(runs.length===1?{rid:runs[0].id}:{})}),'small ghost')]
    })),
    note('有效参战率 = 有效行动秒数 ÷ 战斗秒数。最长空档取同一分钟内连续无有效行动秒数的最大值，点击可直接复盘。目标先亡按出手前目标已被击败的次数统计。倒地与走位也会影响行动时间，需结合当事人的标记判断。')
  ))
  const gapFilters=[['all','全部场次'],['late','成型差 ≥ 20 分'],['split','伤害比 ≥ 1.5'],['both','同时满足'],['missing','明确未成型'],['unknown','有人未评价'],['unbalanced','参战差 ≥ 10 个百分点']]
  const filter=gapFilters.some(([k])=>k===c.s.tmGap)?c.s.tmGap:'all'
  const both=gaps.filter(x=>x.late&&x.split)
  const selected=filter==='both'?both:gaps.filter(x=>filter==='all'||x[filter])
  const table=c.card('局内差距 · '+selected.length+' / '+runs.length+' 场',vstack(
    horizontal(c.badge('成型差 ≥ 20 分 · '+gaps.filter(x=>x.late).length+' 场','purple'),
      c.badge('伤害比 ≥ 1.5 · '+gaps.filter(x=>x.split).length+' 场','blue'),c.badge('同时满足 · '+both.length+' 场','orange'),c.badge('参战差 ≥ 10 个百分点 · '+count(gaps,x=>x.unbalanced)+' 场')),
    pager(c,selected,rows=>c.table(['查看单场','成型人数','首尾差','最高 / 最低伤害','参战率极差','参战率最低','空档峰值','定位分钟'],rows.map(x=>[
      c.btn(label(x.r),()=>c.go('team',{rid:x.r.id}),'small'),x.formed.length+' / '+x.r.players.length,
      x.late?c.badge(duration(x.spread),'purple'):duration(x.spread),x.ratio==null?'—':c.badge(c.num(x.ratio)+' 倍',x.split?'blue':''),
      x.gap==null?'—':c.num(x.gap*100)+' 个百分点',x.lowest?c.esc(x.lowest.p.name)+' · '+frac(c,x.lowest.engaged,x.lowest.fight):'—',x.lowest?.peak.t?x.lowest.peak.idle+' 秒':'—',
      x.lowest?.peak.t?pinPlay(c,x.r,x.lowest.p.id,x.lowest.peak.t):'—'
    ])),5,'tmPage'),
    note('首尾差仅比较标记成型的队员。定位指向该局参战率最低者的最长空档所在分钟。阈值用于筛选回看片段，单看输出可能低估支援的贡献。')
  ),picker(c,'tmGap',gapFilters,filter,{tmPage:0}))
  const fields=[['场次','版本','玩家','标记成型分钟','实战秒','有效行动秒','无有效行动秒','最长空档秒','空档所在分钟','目标先亡','有效施放','伤害','队内成型差分钟','最高最低伤害比','成型答复','参战极差百分点'],
    ...selected.flatMap(x=>samples.filter(s=>s.r===x.r).map(s=>[s.r.id,s.r.version,s.p.name,s.p.formed,s.fight,s.engaged,s.idle,s.peak.idle,s.peak.t,s.missed,s.casts,s.damage,x.spread,x.ratio,statusOf(s.p),x.gap==null?null:x.gap*100]))]
  return {members,table,fields}
}
export function team(c) {
  const {runs,tools,entries}=scope(c)
  if(!entries.length)return tools+blank('当前筛选没有协作记录。')
  const events=runs.flatMap(r=>r.team.map(e=>{
    const gift=e.type==='赠物'?person(r,e.to)?.loot.find(x=>x.uid===e.uid):null
    return {...e,r,gift}
  })).sort((a,b)=>b.r.id-a.r.id||b.t-a.t)
  const type=teamKinds.includes(c.s.kind)?c.s.kind:'全部'
  const arr=type==='全部'?events:events.filter(e=>e.type===type)
  const pair=/^\d+,\d+$/.test(c.s.pair)&&c.s.pair.split(',').every(n=>seatIds(runs).includes(+n))?c.s.pair:null
  const list=pair?arr.filter(e=>e.from+','+e.to===pair):arr
  const count=(key,a=events)=>a.filter(e=>e.type===key).length
  const complete=runs.every(r=>cap(r,'team'))
  const amount=a=>sum(a.map(e=>e.bonus||0))
  const damage=sum(entries.map(x=>x.p.damage))
  const gifts=events.filter(e=>e.type==='赠物')
  const part=participation(c,runs,entries)
  const summary=c.stats([
    ['团队事件',!complete&&!events.length?'—':c.num(events.length),runs.length+' 场 · 每场平均 '+round(events.length/runs.length)+' 次'],
    ['联动增伤',!complete&&!events.some(e=>e.hit)?'—':c.num(amount(events)), '占团队有效伤害 '+(damage&&complete?(amount(events)/damage*100).toFixed(2)+'%':'—')],
    ['完成救援',complete||count('救援')?count('救援')+' 次':'—',runs.every(r=>cap(r,'deaths'))?'累计倒地 '+sum(entries.map(x=>x.p.deaths.length))+' 次':'倒地记录不完整'],
    ['受赠后生效',gifts.length&&runs.every(r=>cap(r,'chains'))?gifts.filter(e=>e.gift?.active!=null).length+' / '+gifts.length:'—','收到 '+gifts.length+' 件 · 装入 '+gifts.filter(e=>e.gift?.equip!=null).length+' 件']
  ])
  const title=pair?pair.split(',').map(n=>tmName(c,+n)).join(' → '):'全队'
  const reset=()=>c.set({pair:null,page:0})
  const matrix=c.card('协作方向 · '+type,vstack(
    relationMap(c,runs,arr,pair),note(teamHelp[type]),
    '<div class="between"><strong>'+title+' · '+list.length+' 次</strong>'+ (pair?c.btn('取消选中',reset,'small'):note('可点选任一方向'))+'</div>'
  ),picker(c,'kind',['全部',...teamKinds].map(k=>[k,k==='全部'?'所有事件':k]),type,{page:0}))
  const hits=list.filter(e=>e.hit)
  const recipients=list.filter(e=>e.type==='赠物')
  const profile=c.card('互动组成 · '+title,vstack(
    c.bars(teamKinds.map((k,i)=>[k,count(k,list),['var(--blue)','var(--accent)','var(--green)','var(--purple)'][i],count(k,list)+' 次'])),
    '<div class="inset">'+vstack(
      '<div class="between"><strong>计入命中者伤害的增量</strong><span class="big">'+(complete||hits.length?'+'+c.num(amount(list)):'—')+'</span></div>',
      hits.length?note(hits.length+' 次结算 · 基础 '+c.num(total(hits,'base'))+' → 实际 '+c.num(total(hits,'actual'))+'。铺垫者单列协助。'):'',
      recipients.length?note('赠出 '+recipients.length+' 件 · 接收者装入 '+recipients.filter(e=>e.gift?.equip!=null).length+' 件 · '+(recipients.every(e=>cap(e.r,'chains'))?'生效 '+recipients.filter(e=>e.gift?.active!=null).length+' 件。':'缺少有效命中归属。')):'',
      !hits.length&&!recipients.length?note('救援不折算为额外伤害。'):''
    )+'</div>'
  ))
  const members=c.card('全队贡献 · '+runs.length+' 场',vstack(c.table(
    ['玩家','有效伤害','伤害占比','湿电铺垫 / 命中','集火先手 / 跟进','救援 / 获救','赠出 / 接收','帮助队友增伤','自身获得增伤'],
    seatIds(runs).map(i=>{
      const sent=events.filter(e=>e.from===i),got=events.filter(e=>e.to===i)
      const dmg=sum(runs.map(r=>person(r,i)?.damage))
      const known=runs.some(r=>valid(person(r,i)?.damage))
      return [who(c,i,runs),known?c.num(dmg):'—',known?frac(c,dmg,damage):'—',...teamKinds.map(k=>!complete&&['湿电','集火'].includes(k)?'—':count(k,sent)+' / '+count(k,got)),complete?c.num(amount(sent)):'—',complete?c.num(amount(got)):'—']
    })),note('增伤从先手和命中者两端展示同一笔结算，已经计入命中者有效伤害，不能重复相加。全队贡献不受上方方向和类型筛选影响。')))
  const effect=e=>{
    if(e.type==='赠物'){
      if(!e.gift)return '缺少接收记录'
      return horizontal(item(c,e.gift),e.gift.equip==null?'未装入':e.gift.equip+'′ 装入',
        e.gift.active==null?(cap(e.r,'chains')?'暂无命中记录':'缺命中追踪'):c.btn(e.gift.active+'′ 生效',()=>c.jump(e.r.id,e.to,e.gift.active),'small'))
    }
    if(e.type==='救援'){
      const d=person(e.r,e.to)?.deaths.find(d=>d.t===e.t)
      return d?horizontal('倒地 · '+d.enemy,play(c,e.r,e.to,d.t)):'队友获救'
    }
    return vstack('<span>'+c.esc(e.target)+' · '+c.num(e.base)+' → '+c.num(e.actual)+'</span>',note('结算 '+c.esc(e.hit)))
  }
  const history=c.card('互动明细 · '+title+' · '+type,pager(c,list,rows=>c.table(
    ['场次','时间','类型','发起者','受益者','目标与结算 / 赠物去向','增伤','回看双方','固定受益者'],rows.map(e=>[
      label(e.r),e.t+'′',c.badge(e.type,teamColors[teamKinds.indexOf(e.type)]),c.who(e.from),c.who(e.to),
      effect(e),e.bonus?'+'+c.num(e.bonus):'—',horizontal(...[e.from,e.to].map(id=>c.btn(c.icon('play',13)+c.people[id],()=>c.jump(e.r.id,id,e.t),'small'))),
      c.pinBtn(e.r.id,e.to,e.t)
    ])),7),pair?c.btn('查看全部方向',reset,'small'):'')
  const exportMode=c.s.tmExport==='players'?'players':'events'
  c.exportData(exportMode==='players'?part.fields:
    [['场次','版本','分钟','类型','发起者','受益方','目标','结算编号','基础','联动增伤','实际','赠物','实例编号','受赠装入','受赠生效'],...list.map(e=>[
      e.r.id,e.r.version,e.t,e.type,c.people[e.from],c.people[e.to],e.target,e.hit,e.base,e.bonus,e.actual,e.mod,e.uid,e.gift?.equip,e.gift?.active])])
  return '<div class="between"><strong>协作记录 · '+runs.length+' 场</strong>'+horizontal(tools,
    picker(c,'tmExport',[['events','CSV · 互动明细'],['players','CSV · 局内差距与参战']],exportMode))+'</div>'+
    coverage(c,runs,['team','chains','deaths','casts'])+summary+part.members+
    '<div class="between"><strong>协作记录与双方去向</strong>'+c.btn('团队关键贡献 '+c.icon('arrow',14),()=>c.go('contributions',{rid:runs.length===1?runs[0].id:null}),'small primary')+'</div>'+
    (events.length||complete?'<div class="grid2">'+matrix+profile+'</div>'+history+members:blank('尚未采集可追踪的协作事件。'))+part.table
}

// Individual events and whole encounters need separate keys and denominators.
// Ranking only orders the evidence cards, never the players.
function bossRange(r,b){
  if(valid(b.start))return Math.max(0,Math.min(b.t,b.start))
  const at=t=>r.players.some(p=>point(p,t)?.boss===b.name)
  let t=b.t
  while(t>1&&at(t-1))t--
  return t
}
function bossRecord(r,b,i){
  const start=bossRange(r,b)
  const links=r.team.filter(e=>within(e.t,start,b.t)&&(e.type==='湿电'||e.type==='集火')&&e.target===b.name)
  const known=valid(b.damage)&&valid(b.hp)&&b.hp>0
  const over=known?b.damage-b.hp:null
  const bonus=!r.live&&valid(b.bonusApplied)&&b.bonusApplied>=0?b.bonusApplied:null
  const alt=known&&valid(bonus)?over-bonus:null
  const key=b.key??('b-'+r.id+'-'+b.t+'-'+i)
  const pivotal=b.win===true&&valid(alt)&&over>=0&&alt<0
  const desc=r.live?(b.shares?.length?'有席位结算':'未匹配席位结算'):pivotal?'跨过击破线':b.win!==true?'挑战未击破':alt==null?'缺少重算依据':bonus>0?'去掉仍击破':'未记录直接加成'
  return {...b,r,key,start,links,over,bonus,alt,pivotal,desc}
}
function bossShares(c,b) {
  if(!b.r.live)return ''
  const shares=b.shares||[],damage=total(shares,'damage')
  const head=horizontal(c.badge('首领结算','blue'),'<strong>'+shares.length+' / '+b.r.players.length+' 席有记录</strong>',
    shares.length?'合计扣血 '+c.num(damage):'未匹配到席位结算')
  const rows=b.r.players.map(p=>{
    const x=shares.find(s=>s.pid===p.id)
    return [c.who(p.id),format(c,x?.damage),x?frac(c,x.damage,damage):'—',format(c,x?.seconds),
      x?.seconds>0?format(c,round(x.damage/x.seconds)):'—',pinPlay(c,b.r,p.id,b.t)]
  })
  return vstack(head,shares.length?c.table(['席位','实际扣血','已记录占比','参与秒','每参与秒扣血','末段'],rows):'',
    note('各席独立上报，仅匹配同一首领结算前后 15 秒内的唯一挑战。占比分母为已记录扣血，总席位含中途加入者。缺席位留空，未使用投射物伤害估值。'))
}
function bossBridge(c,b){
  if(b.r.live)return vstack(
    '<div class="between">'+horizontal(c.badge(c.esc(b.reason),b.win?'green':'orange'),'<strong>'+c.esc(b.name)+'</strong>',
      stamp(b.start)+' – '+stamp(b.t),'首领生命 '+format(c,b.hp),'剩余 '+format(c,b.remain,'%'))+
    c.btn('看首领末段',()=>c.go('monsters',{rid:b.r.id,mode:'boss',mEvent:b.key}),'small')+'</div>',bossShares(c,b))
  const positive=b.over>=0
  const amount=n=>valid(n)?signed(c,n):'—'
  const stats=[['首领生命',format(c,b.hp)],['记录伤害',format(c,b.damage)],
    [positive?'多出伤害':'仍缺伤害',valid(b.over)?c.num(Math.abs(b.over)):'—'],['去掉联动后的余量',amount(b.alt)]]
  return vstack('<div class="between">'+horizontal(c.badge(b.desc,b.pivotal?'gold':b.win?'green':'orange'),'<strong>'+c.esc(b.name)+'</strong>',stamp(b.start)+' – '+stamp(b.t))+
      c.btn('看首领末段',()=>c.go('monsters',{rid:b.r.id,mode:'boss',mEvent:b.key}),'small')+'</div>',
    '<div class="between">'+stats.map(([k,n])=>'<div>'+note(k)+'<strong class="big">'+n+'</strong></div>').join('')+'</div>',
    b.alt==null?note('缺少同一结算的直接增量，无法重算胜负。不把全队增伤直接从首领生命中扣除。'):
      note('只扣除计入本次首领结算的直接增量 '+c.num(b.bonus)+'，固定其余行动和存活状态。结果仅作静态敏感性检查。'+
        (b.links.length>1?'同窗有多次协作，不能把结果单独归给某一击。':'命中增量与首领结算增量的口径可能不同。')),
    b.links.length?c.table(['记录编号','时刻','发起','跟进','类型','基础','增量','实际'],b.links.map(e=>[
      c.esc(e.hit||'—'),play(c,b.r,e.to,e.t),c.who(e.from),c.who(e.to),c.esc(e.type),format(c,e.base),format(c,e.bonus),format(c,e.actual)
    ])):note('此战没有能匹配目标的湿电或集火记录。'))
}
function eventRecord(r,e,i){
  const recipient=person(r,e.to),source=person(r,e.from)
  const key='e-'+r.id+'-'+i
  const base={...e,r,key,recipient,source,names:[e.from,e.to],focus:e.t}
  if(e.type==='赠物'){
    const m=recipient?.loot.find(x=>x.uid===e.uid)
    const chain=m&&recipient.chains?.find(x=>x.t>=e.t&&x.uids?.includes(m.uid))
    const start=chain?.t??m?.active
    const known=!!m&&cap(r,'chains')
    const prev=chain&&recipient.chains.some(x=>x.t<e.t&&x.names.join('→')===chain.names.join('→'))
    const first=!!chain&&known&&observed(recipient,0,e.t)&&!prev
    const delay=valid(start)?start-e.t:null
    const title=m?.name||e.mod||'赠出实物'
    const outcome=!m?'接收记录缺失':valid(start)?first?'首次记录该链':'受赠后命中':!known?'命中未采集':
      e.t+5>r.minutes||!observed(recipient,e.t,e.t+5)?'观察不足':m.equip==null?'尚未装入':'暂无命中'
    const formed=recipient?.formed
    const near=valid(start)&&within(formed,start,start+5)
    return {...base,m,chain,first,delay,near,outcome,title,focus:start??e.t,
      remark:valid(delay)?'交付后 '+delay+' 分钟命中'+(near?'，随后 5 分钟内标记成型':''):outcome,
      proof:chain?chain.names.join(' → '):m?.reason||'记录不足',tier:near?0:first?1:valid(start)?2:3}
  }
  if(e.type==='救援'){
    const window=recipient?.minutes.slice(e.t+1,e.t+6).filter(m=>m?.observed!==false)||[]
    const next=window.find(m=>m.engaged>0||m.casts>0||m.damage>0)
    const another=recipient?.deaths.find(d=>d.t>e.t&&d.t<=e.t+5)
    const engagement=window.length&&window.every(x=>valid(x.engaged))?total(window,'engaged'):null
    const result=window.length<5?'观察不足':next?'恢复行动':!cap(r,'casts')?'行动记录不足':'未见行动'
    const outcome=another?'再次倒地':result
    const proof='有效行动 '+(engagement==null?'—':engagement+' 秒')+' · 伤害 '+total(window,'damage')+(another?' · '+stamp(another.t)+' 再次倒地':'')
    return {...base,window,next,another,engagement,outcome,title:'救援后 '+window.length+' 分钟',
      remark:next?stamp(next.t)+' 再次行动':result,proof,tier:result==='恢复行动'&&!another?1:2,focus:next?.t??e.t}
  }
  const value=valid(e.base)&&valid(e.actual)&&valid(e.bonus)
  const outcome=value?'有直接结算':'仅事件记录'
  return {...base,title:e.target||'目标未记录',outcome,remark:value?'+'+e.bonus+' · '+e.base+' → '+e.actual:outcome,
    proof:e.hit||'无命中编号',tier:value?1:3}
}
function highlightEvidence(c,x){
  const {r,t,source,recipient}=x
  const inspect=[source,recipient].filter(Boolean)
  const compare=()=>c.go('compare',{align:'pin',slots:inspect.map(p=>[r.id,p.id,t].join(':')).join(',')})
  let evidence
  if(x.type==='救援')evidence=vstack(x.window.length?c.table(['救援后','战斗秒','行动秒','施放','伤害','生命'],x.window.map(m=>[
    play(c,r,x.to,m.t),m.fight,format(c,m.engaged),cap(r,'casts')?format(c,m.casts):'—',format(c,m.damage),format(c,m.hp,'%')
  ])):note('救援之后没有观测到完整分钟。'),note('按救援后五分钟内可观察的受助者统计。队友可能再次倒地，不能把这些输出全部归功于救援者。'))
  else if(x.type==='赠物')evidence=vstack(horizontal(x.m?item(c,x.m):'',stamp(t)+' 送达',c.icon('arrow',14),stamp(x.m?.equip)+' 装入',c.icon('arrow',14),
    x.m?.active!=null?c.btn(stamp(x.m.active)+' 命中',()=>c.jump(r.id,x.to,x.m.active),'small'):'首次命中待确认'),
    '<strong>'+c.esc(x.proof)+'</strong>',note('用接收者此前的命中手序判断是否首次出现，跨手按有序模块名匹配。首条命中和附近成型标记只能证明先后顺序。'))
  else evidence=vstack(c.table(['结算编号','目标','基础','加成','计入伤害','单次增幅'],[[
      c.esc(x.hit||'—'),c.esc(x.target||'—'),format(c,x.base),format(c,x.bonus),format(c,x.actual),valid(x.bonus)?frac(c,x.bonus,x.base):'—']]),
    note('同一击只在命中方伤害里计算一次。'+(x.targetId&&x.statusId?'目标 '+c.esc(x.targetId)+' · 状态 '+c.esc(x.statusId):'缺少目标唯一编号或完整状态时间线，无法还原逐次施加和消耗。')))
  const marks=inspect.flatMap(p=>p.notes.filter(n=>Math.abs(n.t-t)<=2||Math.abs(n.t-x.focus)<=2).map(n=>({p,n})))
  const msg=marks.length?marks.map(({p,n})=>horizontal(c.who(p.id),play(c,r,p.id,n.t),c.badge(c.esc(n.source)+' · '+c.esc(n.type)),wrap(c.esc(n.text)))).join(''):
    note('当前来源下，双方在发生或后续生效前后两分钟没有标记。')
  return vstack('<div class="between">'+horizontal(c.badge(c.esc(x.type),'blue'),'<strong>'+c.esc(x.title)+'</strong>',stamp(t)+' · '+label(r))+
    horizontal(inspect.length===2?c.btn('两人对照',compare,'small'):'',recipient?c.pinBtn(r.id,recipient.id,x.focus):'')+'</div>',
    horizontal(...inspect.map((p,i)=>c.btn(c.who(p.id)+(i?' · 受益者':' · 发起者')+' '+stamp(t),()=>c.jump(r.id,p.id,t),'small'))),
    evidence,'<div class="between"><strong>双方体验</strong>'+horizontal(...inspect.map(p=>c.btn('补写 '+c.esc(p.name),()=>c.mark(r.id,p.id,t),'small')) )+'</div>'+msg)
}
export function contributions(c){
  const {runs,tools,entries}=scope(c,true)
  if(!entries.length)return tools+blank('当前范围没有玩家记录。')
  const pid=entries.length&&entries.every(x=>x.p.id===c.s.pid)?c.s.pid:-1
  const options=[['both','双方参与'],['from','我发起'],['to','我受益']]
  const direction=options.some(x=>x[0]===c.s.cvRole)?c.s.cvRole:'both'
  const all=runs.flatMap(r=>r.team.map((e,i)=>eventRecord(r,e,i)))
  const selected=all.filter(e=>pid===-1||(direction==='both'?e.names.includes(pid):e[direction]===pid))
  const allBosses=runs.flatMap(r=>r.bosses.map((b,i)=>bossRecord(r,b,i)))
  const live=runs.some(r=>r.live)
  const bosses=pid===-1?allBosses:allBosses.filter(b=>b.shares?.some(x=>x.pid===pid)||b.links.some(e=>direction==='both'?e.from===pid||e.to===pid:e[direction]===pid))
  const shares=bosses.flatMap(b=>b.shares||[]).filter(x=>pid===-1||x.pid===pid)
  const deals=selected.filter(e=>e.type==='湿电'||e.type==='集火')
  const counted=deals.filter(e=>valid(e.base)&&valid(e.actual)&&valid(e.bonus))
  const critical=bosses.filter(b=>b.pivotal)
  const tested=count(bosses,b=>b.win&&b.alt!=null)
  const gifts=selected.filter(e=>e.type==='赠物')
  const saves=selected.filter(e=>e.type==='救援')
  const full=saves.filter(e=>e.window.length===5&&cap(e.r,'casts'))
  const views=[['boss','首领胜负'],['hit','联动命中'],['gift','赠卡成链'],['rescue','救援后续']]
  const mode=views.some(x=>x[0]===c.s.cvMode)?c.s.cvMode:critical.length||shares.length?'boss':counted.length?'hit':gifts.length?'gift':saves.length?'rescue':'boss'
  const change=(cvMode,id=null)=>showDetail(c,{cvMode,cvEvent:id,cvFilter:'全部',cvPage:0})
  const title='<div class="between"><strong>团队关键贡献 · '+runs.length+' 场</strong>'+horizontal(tools,pid===-1?'':picker(c,'cvRole',options,direction,{cvPage:0,cvFilter:'全部',cvEvent:null}))+'</div>'
  const formed=Number(gifts.filter(e=>e.near).length)
  const stats=c.stats([
    live?['首领实际扣血',shares.length?c.num(total(shares,'damage')):'—',shares.length+' 条已匹配席位结算']:['直接加成跨过击破线',tested?critical.length+' / '+tested:'—','有重算依据的胜局 · 仅模拟'],
    live?['已匹配席位的挑战',count(bosses,b=>b.shares?.length)+' / '+bosses.length,'席位占比按各挑战已记录伤害计算']:['有加成命中的增幅',frac(c,total(counted,'bonus'),total(counted,'base')),counted.length+' / '+deals.length+' 笔有基础与结算'],
    live?['赠卡后装入',gifts.length?count(gifts,e=>e.m?.equip!=null)+' / '+gifts.length:'—','接收席位出现同一模块，未确认命中']:['赠物后首次出现该链',gifts.some(e=>cap(e.r,'chains'))?count(gifts,e=>e.first)+' 次':'—',gifts.length+' 次赠物 · 首击后 5 分钟内标成型 '+formed+' 次'],
    ['救援后恢复行动',full.length?count(full,e=>e.next)+' / '+full.length:'—',full.length+' 次有完整 5 分钟记录，共 '+saves.length+' 次救援']
  ])
  const allRows=mode==='boss'?bosses.slice().sort((a,b)=>Number(b.pivotal)-Number(a.pivotal)||Math.abs(a.over??Infinity)-Math.abs(b.over??Infinity)):
    (mode==='hit'?deals:mode==='gift'?gifts:saves).slice().sort((a,b)=>a.tier-b.tier||(b.bonus||0)-(a.bonus||0)||b.r.id-a.r.id)
  const labelFor=e=>mode==='boss'?e.desc:e.outcome
  const outcomes=['全部',...unique(allRows.map(labelFor))]
  const filter=outcomes.includes(c.s.cvFilter)?c.s.cvFilter:'全部'
  const list=allRows.filter(e=>filter==='全部'||labelFor(e)===filter)
  const page=Math.max(0,Math.min(Math.ceil(list.length/7)-1,Number.isInteger(c.s.cvPage)?c.s.cvPage:0))
  const chosen=list.find(e=>e.key===c.s.cvEvent)||list[page*7]
  const selectedRow=e=>c.btn(chosen===e?'已展开':'查看',()=>showDetail(c,{cvEvent:e.key,cvPage:Math.floor(list.indexOf(e)/7)}),chosen===e?'small primary':'small')
  const table=mode==='boss'&&live?rows=>c.table(['展开','场次','首领','结果','剩余生命','耗时','有记录席位','已记录扣血','回看'],rows.map(b=>[
    selectedRow(b),label(b.r),c.esc(b.name),c.esc(b.reason),format(c,b.remain,'%'),format(c,b.seconds,' 秒'),
    (b.shares?.length||0)+' / '+b.r.players.length,b.shares?.length?c.num(total(b.shares,'damage')):'—',play(c,b.r,pid===-1?0:pid,b.t)
  ])):mode==='boss'?rows=>c.table(['展开','场次','首领','结果','胜负余量','直接增量','去掉后余量','判断','回看'],rows.map(b=>[
    selectedRow(b),label(b.r),c.esc(b.name),c.esc(b.reason||'未知'),format(c,b.over),format(c,b.bonus),format(c,b.alt),
    c.badge(b.desc,b.pivotal?'gold':b.win?'green':''),play(c,b.r,pid===-1?0:pid,b.t)
  ])):rows=>c.table(['展开','场次','发起 → 受益','类型','目标 / 结果','证据','回看'],rows.map(e=>[
    selectedRow(e),label(e.r),horizontal(c.who(e.from),c.icon('arrow',14),c.who(e.to)),c.esc(e.type),
    wrap(c.esc(e.title)+' · '+c.esc(e.remark)),wrap(c.esc(e.proof)),play(c,e.r,e.to,e.t)
  ]))
  const detail=chosen?'<div class="inset">'+(mode==='boss'?bossBridge(c,chosen):highlightEvidence(c,chosen))+'</div>':blank('当前条件暂无可追溯的互动。')
  const bossNotes=live?'按席位筛选时仅列出有该席位扣血记录的挑战。展开可看全队贡献，互动方向仅影响其余三个标签。':'按击破所需伤害差额排序，正数表示有富余。筛选队员时只列出能匹配该队员和目标的联动，反算仍针对整场首领战。'
  const summary=c.card(detailTitle('贡献证据 · '+list.length+' 条'),vstack(
    horizontal(...views.map(([k,name])=>c.btn(name,()=>change(k),k===mode?'small primary':'small')),
      picker(c,'cvFilter',outcomes.map(k=>[k,k==='全部'?'全部结果':k]),filter,{cvPage:0,cvEvent:null})),
    note((mode==='boss'?bossNotes:'联动优先展示有结算的记录，赠卡优先展示新手序或成型邻近事件，救援优先展示完整观察期。')+' CSV 导出当前明细。'),
    detail,list.length?pager(c,list,table,7,'cvPage'):''
  ))
  const players=seatIds(runs)
  const profiles=players.map(id=>{
    const rows=selected.filter(e=>e.from===id)
    const gifted=rows.filter(e=>e.type==='赠物')
    const rescued=rows.filter(e=>e.type==='救援')
    const hits=rows.filter(e=>e.type==='湿电'||e.type==='集火')
    const assisted=hits.filter(e=>valid(e.bonus))
    const b=count(bosses,b=>b.pivotal&&b.links.some(e=>e.from===id))
    const newChains=count(gifted,e=>e.first)
    return [tmName(c,id),rows.length,hits.length,assisted.length?total(assisted,'bonus'):null,gifted.length,newChains,rescued.length,
      count(rescued,e=>e.next),tested?b:null]
  })
  const heads=['发起人','互动','联动','帮助队友增伤','赠卡','新手序','救援','后续行动','参与跨线']
  const profilesCard=c.card('支援从哪里来',vstack(
    c.table(heads,profiles.map(([n,...values],i)=>[who(c,players[i],runs),...values.map(x=>format(c,x))])),
    note('以发起人为单位汇总当前筛选。参与跨线统计触发关联加成的胜场，单次挑战可能有多名参与者。赠物、救援和直接增量分别记录，不换算统一分数。')
  ),exportButton(c,[heads,...profiles],'支援贡献'))
  const route=(e,title,desc,k)=>e?'<button class="inset" style="text-align:left;width:100%" '+c.on(()=>change(k,e.key))+'>'+
    vstack('<div class="between"><strong>'+title+'</strong>'+c.icon('arrow',16)+'</div>',c.esc(desc),note(label(e.r)+' · '+stamp(e.t)))+'</button>':''
  const peak=counted.slice().sort((a,b)=>b.bonus-a.bonus)[0]
  const handoff=gifts.find(e=>e.first&&e.near)||gifts.find(e=>e.first)||gifts.find(e=>valid(e.delay))
  const save=full.filter(e=>e.next&&!e.another).sort((a,b)=>b.engagement-a.engagement)[0]
  const example=critical[0]||bosses.find(b=>b.bonus>0&&b.alt>=0)
  const stories=[
    example&&route(example,example.pivotal?'刚好跨过击破线':'联动后仍有余量',example.name+' · 去掉增量后余量 '+signed(c,example.alt),'boss'),
    handoff&&route(handoff,'从送出到打出',c.people[handoff.from]+' → '+c.people[handoff.to]+' · '+handoff.title+' · '+handoff.remark,'gift'),
    save&&route(save,'重新加入战斗',c.people[save.from]+' 救起 '+c.people[save.to]+' · '+save.proof,'rescue'),
    peak&&route(peak,'单次联动增量最高',c.people[peak.from]+' → '+c.people[peak.to]+' · '+peak.type+' +'+peak.bonus,'hit')
  ].filter(Boolean)
  const strip=stories.length?'<div class="grid3">'+stories.slice(0,3).join('')+'</div>':''
  c.exportData(mode==='boss'&&live?
    [['场次','版本','首领','结束分钟','结果','生命','剩余百分比','总秒','席位','实际扣血','参与秒','已记录扣血总和'],
      ...list.flatMap(b=>b.r.players.map(p=>{
        const x=b.shares?.find(s=>s.pid===p.id)
        return [b.r.id,b.r.version,b.name,b.t,b.reason,b.hp,b.remain,b.seconds,p.name,x?.damage,x?.seconds,b.shares?.length?total(b.shares,'damage'):null]
      }))]:mode==='boss'?
    [['场次','版本','首领','结束分钟','结果','生命','结算伤害','余量','直接结算增量','移除后余量','判断','同目标记录','限制'],
      ...list.map(b=>[b.r.id,b.r.version,b.name,b.t,b.reason,b.hp,b.damage,b.over,b.bonus,b.alt,b.desc,b.links.map(e=>e.hit).join(' / '),'固定其他行动和存活状态，仅限有重算依据的模拟数据'])]:
    [['场次','版本','分钟','类型','发起人','受益人','结果','目标','命中编号','基础','加成','实际','赠物编号','首次命中','首次记录该链','救后观察分钟','再次行动分钟','有效行动秒','证据'],
      ...list.map(e=>[e.r.id,e.r.version,e.t,e.type,c.people[e.from],c.people[e.to],e.outcome,e.target,e.hit,e.base,e.bonus,e.actual,e.uid,e.m?.active,
        e.chain?e.first?'是':'否':null,e.window?.length,e.next?.t,e.engagement,e.proof])])
  return title+coverage(c,runs,['team','chains','bosses','casts'])+stats+strip+summary+
    (selected.length?profilesCard:'')
}
function ranked(items,key) {
  return unique(items.map(e=>e[key])).map(title=>({title,values:items.filter(d=>d[key]===title)}))
    .sort((a,b)=>b.values.length-a.values.length)
}
const perTen=(rows,key,time)=>time?round(total(rows,key)*600/time):'—'
function pressureTable(c,entries,downs){
  const type=['regular','boss'].includes(c.s.mEnemy)?c.s.mEnemy:'all'
  const zones=unique(entries.flatMap(x=>x.p.minutes.slice(1).map(area)))
  const match=m=>m&&m.observed!==false&&(type==='all'||(type==='boss'?!!m.boss:!m.boss))
  const minutes=entries.flatMap(x=>x.p.minutes.slice(1).filter(match))
  const waves=unique(entries.map(x=>x.r)).flatMap(r=>(r.waves||[]).filter(match))
  const rows=zones.map(z=>{
    const a=minutes.filter(m=>area(m)===z)
    const d=downs.filter(x=>x.zone===z&&match(x.p.minutes[x.t]))
    const sec=total(a,'fight')
    const per=sec?d.length*600/sec:null
    return {z,a,d,sec,per}
  }).sort((a,b)=>(b.per??-1)-(a.per??-1))
  return c.card('区域压力 · 每 10 分钟实战',vstack(
    waves.length?c.table(['区域','小怪刷新总数','全队击杀','清除比例','每分钟刷新','全队受击'],zones.map(z=>{
      const a=waves.filter(w=>w.zone===z)
      const n=total(a,'spawned'),k=total(a,'killed')
      return [c.esc(z),c.num(n),c.num(k),frac(c,k,n),a.length?round(n/a.length):'—',c.num(total(a,'hits'))]
    })):note('未采集该范围的刷新记录。'),
    waves.length?note('上表按全队统计，首领本体另算。下表按选定玩家的实战时间折算。'):'',
    c.table(['区域','玩家实战分','倒地','倒地率','接敌样本','受击次数','击杀次数','无有效行动占比','回查'],
      rows.map(({z,a,d,sec,per})=>[
        c.esc(z),c.num(round(sec/60)),d.length,per==null?'—':'<strong>'+per.toFixed(2)+'</strong>',
        perTen(a,'enemies',sec),perTen(a,'hits',sec),perTen(a,'kills',sec),frac(c,sec-total(a,'engaged'),sec),
        d.length?c.btn('倒地明细',()=>showDetail(c,{mode:'deaths',mZone:z,mCause:'全部',mPeriod:-1,focus:'全部',page:0,mEvent:null,mType:type}),'small'):'—'
      ])),
    note('实战分为所选玩家逐分钟战斗秒数的合计。倒地率、接敌、受击和击杀按每 10 分钟玩家实战折算。接敌按玩家接触目标计样本，同一敌人可重复出现。')
  ),c.tabs('mEnemy',[['all','全部敌群'],['regular','普通敌群'],['boss','首领战']],'all'))
}
const deathMinute=d=>point(d.p,d.t)||{}
const lastSamples=d=>Array.isArray(d.last)?d.last:[]
const rescueFor=d=>d.r.team.find(e=>e.type==='救援'&&e.to===d.p.id&&
  (e.deathId!=null&&d.id!=null?e.deathId===d.id:e.t===d.t))
const eventStamp=d=>stamp(d.t)+(d.duplicate?' · 第 '+d.occurrence+' 次':'')
const perDeathKey=(r,p,d,i)=>['d',r.id,p.id,d.t,i].join('-')
function collectDeaths(entries){
  return entries.flatMap(({r,p})=>{
    const counts=new Map()
    for(const d of p.deaths)counts.set(d.t,(counts.get(d.t)||0)+1)
    const index=new Map()
    return p.deaths.map((d,i)=>{
      index.set(d.t,(index.get(d.t)||0)+1)
      return {...d,r,p,key:perDeathKey(r,p,d,i),duplicate:counts.get(d.t)>1,occurrence:index.get(d.t)}
    })
  })
}
function deathContext(c,d){
  const rescue=rescueFor(d)
  const minute=deathMinute(d)
  const summary=horizontal(c.who(d.p.id),c.badge(c.esc(d.reason||'原因未记录'),'red'),c.esc(d.enemy||'未知敌人')+' · '+c.esc(d.zone||'未知区域'),
    rescue?c.badge(tmName(c,rescue.from)+' 救援','green'):c.badge('未记录救援'),pinPlay(c,d.r,d.p.id,d.t))
  const last=lastSamples(d)
  return vstack(summary,
    last.length?c.table(['相对时刻','行动','生命','法力','该段承伤'],last.map(m=>[
      m.sec?m.sec+' 秒':c.badge('倒地','red'),c.esc(m.action||'未知'),format(c,m.hp,'%'),format(c,m.mana,'%'),format(c,m.hit)
    ])):note('本次倒地没有秒级采样。'),
    note('事件 '+c.esc(d.key)+' · 该分钟实战 '+format(c,minute.fight,' 秒')+' · 受击 '+format(c,minute.hits,' 次')+' · 有效施放 '+
      (cap(d.r,'casts')?format(c,minute.casts,' 次'):'—')+'。'+(d.r.live?'只列已采集证据。':'倒地前 15 秒按 5 秒分段模拟。')))
}
function bossContext(c,b,downs){
  const covered=cap(b.r,'deaths')
  const group=downs.filter(d=>d.r===b.r&&within(d.t,b.start,b.t))
  const jump=d=>{
    // Use the exact record from the same sorted, scoped list as the destination.
    const i=downs.indexOf(d)
    showDetail(c,{mode:'deaths',mZone:'全部',mType:'all',focus:'全部',mCause:'全部',mPeriod:-1,
      mEvent:d.key,page:Math.floor(i/7)})
  }
  const tags=horizontal(c.badge(c.esc(b.reason||'未知'),b.win?'green':'red'),'<strong>'+c.esc(b.name)+'</strong>','敌方剩余 '+format(c,b.remain,'%'),
    '存活 '+format(c,b.alive)+' / '+b.r.players.length,'首领生命 '+format(c,b.hp),'累计对首领伤害 '+format(c,b.damage))
  const effect=horizontal(c.badge(b.desc,b.pivotal?'gold':''),
    b.alt!=null?'直接结算增量 '+c.num(b.bonus)+' · 移除后余量 '+signed(c,b.alt):note('未提供移除加成的重算依据。'),
    c.btn('查看关键贡献',()=>c.go('contributions',{rid:b.r.id,cvMode:'boss',cvEvent:b.key}),'small'))
  const rows=b.r.players.map(p=>{
    const pt=point(p,b.t)||{}
    const ds=group.filter(d=>d.p===p)
    const minutes=p.minutes.filter(m=>within(m.t,b.start,b.t)&&m.observed!==false)
    const captured=minutes.length
    const links=b.links.filter(e=>e.from===p.id||e.to===p.id)
    const select=d=>c.btn(eventStamp(d),()=>jump(d),'small')
    return [c.who(p.id),format(c,pt.hp,'%')+' / '+format(c,pt.mana,'%'),format(c,pt.hits),format(c,pt.fight),format(c,pt.engaged),cap(b.r,'casts')?format(c,pt.casts):'—',
      ds.length?horizontal(...ds.map(select)):covered?'—':'未采集',pinPlay(c,b.r,p.id,b.t),
      captured?c.num(total(minutes,'damage')):'—',captured?c.num(total(minutes,'fight')):'—',
      cap(b.r,'team')?links.length:'—']
  })
  return vstack(tags,effect,bossShares(c,b),
    c.table(['收尾队员','生命 / 法力','最后一分钟受击','战斗秒','有效行动秒','有效施放','战中倒地','查看末段','挑战期间总伤害','挑战战斗秒','关联协作'],rows),
    note('最后状态取结算分钟。点倒地时间查看对应玩家与该次事件。挑战区间 '+stamp(b.start)+' 至 '+stamp(b.t)+' 的总伤害含其他敌人，不能当成对首领的伤害。'+
      (b.r.live?'实机未知指标留空。':'模拟击败耗时由伤害进度估算。只有模拟记录可用固定其余行动的静态重算。')))
}
function bossPressure(c,attempts,downs){
  const successful=attempts.filter(b=>b.win===true)
  const failed=attempts.filter(b=>b.win===false)
  const timeout=failed.filter(b=>b.reason==='超时')
  const coverage=failed.filter(b=>cap(b.r,'deaths'))
  const none=b=>!downs.some(d=>d.r===b.r&&within(d.t,b.start,b.t))
  const wiped=count(failed,b=>b.reason==='团灭')
  const close=timeout.filter(b=>b.hp>0&&valid(b.damage))
  const delta=[1,3,5,10]
  const select=c.s.hpTest
  const gate=delta.includes(select)?select:5
  const reversed=close.filter(b=>b.damage>=b.hp*(1-gate/100)&&b.damage<b.hp)
  const labels=unique(attempts.map(b=>b.name))
  const data=labels.map(name=>{
    const n=items=>count(items,b=>b.name===name)
    const active=coverage.filter(b=>b.name===name)
    return [name,n(attempts),n(successful),n(timeout),n(failed.filter(b=>b.reason==='团灭')),
      n(active.filter(none)),n(active),n(close),n(reversed)]
  })
  const head=['首领','样本','击破','超时','团灭','无人倒地的失败','倒地可查的失败','超时可重算','血量降 '+gate+'% 可过线']
  return c.card('失败拆解 · 输出压力与生存压力',vstack(
    horizontal(c.badge('超时 '+timeout.length,'orange'),c.badge('团灭 '+wiped,'red'),c.badge('无人倒地的失败 '+count(coverage,none)+' / '+coverage.length,'blue'),
      attempts.length!==failed.length+successful.length?c.badge('未知结果 '+(attempts.length-failed.length-successful.length)):''),
    c.table(head,data.map(([name,...rest])=>[c.btn(c.esc(name),()=>showDetail(c,{focus:name,mEvent:null,mCause:'全部',mPeriod:-1,mode:'boss',page:0}),'small ghost'),...rest])),
    close.length?horizontal('血量假设',...delta.map(n=>c.btn('−'+n+'%',()=>c.set({hpTest:n}),n===gate?'small primary':'small')),
      c.badge('超时过线 '+reversed.length+' / '+close.length,'purple')):note('没有同时记录首领生命和实际对首领伤害的超时样本。'),
    reversed.length?horizontal(...reversed.slice(0,5).map(b=>c.btn(session(b.r)+' '+c.esc(b.name)+' · 差 '+c.num(b.hp-b.damage),
      ()=>showDetail(c,{focus:b.name,mode:'boss',mEvent:b.key,mCause:'全部',mPeriod:-1,page:0}),'small'))):'',
    note('静态检查仅替换超时场次的生命阈值，固定伤害和其他行动，不模拟转阶段、玩家策略和行为变化。未知结果排除在胜率外，未采集的倒地不算零。')
  ),exportButton(c,[head,...data],'首领失败拆解'))
}
function monsterDetails(c,attempts,downs,mode,focus) {
  const deaths=mode==='deaths'
  const data=deaths?downs:attempts
  const field=deaths?'enemy':'name'
  const selected=data.some(e=>e[field]===focus)?focus:'全部'
  const zone=deaths&&data.some(e=>e.zone===c.s.mZone)?c.s.mZone:'全部'
  const causes=['全部',...unique(data.map(e=>e.reason))]
  const cause=causes.includes(c.s.mCause)||!deaths&&c.s.mCause==='未击败'?c.s.mCause:'全部'
  const periods=tenMinuteBins(c.runs)
  const period=periods.includes(c.s.mPeriod)?c.s.mPeriod:-1
  const type=deaths&&['regular','boss'].includes(c.s.mType)?c.s.mType:'all'
  const list=data.filter(e=>(selected==='全部'||e[field]===selected)&&(zone==='全部'||e.zone===zone)&&
    (cause==='全部'||e.reason===cause||cause==='未击败'&&e.win===false)&&
    (type==='all'||!!deathMinute(e).boss===(type==='boss'))&&
    (period===-1||e.t>period-10&&e.t<=period))
  const options=['全部',...unique(data.map(e=>e[field]))]
  const reset={page:0,mEvent:null}
  const clear={...reset,focus:null,mCause:null,mPeriod:-1,mZone:null,mType:'all'}
  const selectors=horizontal(
    picker(c,'focus',options.map(s=>[s,s==='全部'?(deaths?'所有敌人':'所有首领'):s]),selected,reset),
    deaths?picker(c,'mZone',[['全部','全部区域'],...unique(data.map(e=>e.zone)).map(s=>[s,s])],zone,reset):'',
    deaths?picker(c,'mType',[['all','所有敌群'],['regular','普通敌群'],['boss','首领战']],type,reset):'',
    picker(c,'mCause',[...causes,...(deaths?[]:['未击败'])].map(s=>[s,s==='全部'?(deaths?'全部原因':'全部结局'):s]),cause,reset),
    picker(c,'mPeriod',[[-1,'全部时段'],...periods.map(t=>[t,(t-10)+'–'+t+'′'])],period,reset),
    c.btn('清除',()=>c.set(clear),'small ghost')
  )
  const view=picker(c,'mode',[['boss','首领战'],['deaths','倒地']],mode,clear)
  const page=Number.isInteger(c.s.page)?Math.max(0,c.s.page):0
  const active=list.find(e=>e.key===c.s.mEvent)||list[Math.min(page,Math.max(0,Math.ceil(list.length/7)-1))*7]
  const choose=e=>c.btn(e.key===active?.key?'已展开':deaths?'看倒地':'队伍状态',()=>showDetail(c,{mEvent:e.key}),active===e?'small primary':'small')
  const rows=deaths ? data=>c.table(['展开','场次','时间','玩家','区域','敌人','原因','倒地时法力','回看'],data.map(d=>[
    choose(d),label(d.r),eventStamp(d),c.who(d.p.id),c.esc(d.zone||'—'),c.esc(d.enemy||'—'),c.esc(d.reason||'—'),format(c,lastSamples(d).at(-1)?.mana,'%'),pinPlay(c,d.r,d.p.id,d.t)
  ])) : data=>c.table(['展开','场次','首领','区域','等级','时长','结局','首领剩余','存活','结束回看'],data.map(e=>[
    choose(e),label(e.r),c.esc(e.name),c.esc(e.zone),e.level,format(c,e.seconds,' 秒'),c.badge(c.esc(e.reason||'未知'),e.win?'green':'red'),format(c,e.remain,'%'),e.alive,play(c,e.r,0,e.t)
  ]))
  const seconds=deaths?unique(list.flatMap(d=>lastSamples(d).map(m=>m.sec).filter(valid))).sort((a,b)=>a-b):[]
  const ids=seatIds(attempts.map(b=>b.r))
  c.exportData(deaths?
    [['场次','版本','分钟','玩家','区域','敌人','倒地原因','倒地分钟战斗秒','受击次数','救援者','事件编号','座位编号',
      ...seconds.flatMap(sec=>['生命%','法力%','承伤','行动'].map(k=>sec+' 秒 '+k))],
      ...list.map(d=>[d.r.id,d.r.version,d.t,d.p.name,d.zone,d.enemy,d.reason,deathMinute(d).fight,deathMinute(d).hits,
        c.people[rescueFor(d)?.from],d.key,d.p.id,...seconds.flatMap(t=>{const m=lastSamples(d).find(x=>x.sec===t);return [m?.hp,m?.mana,m?.hit,m?.action]})])]:
    [['场次','版本','结束分钟','首领','区域','等级','时长秒','击败','原因','首领生命','受伤','剩余生命%','存活人数','事件编号','开始分钟','直接结算增量','移除后余量',
      ...ids.flatMap(i=>['生命%','法力%','战斗秒','行动秒','受击'].map(k=>c.people[i]+' '+k))],
      ...list.map(e=>[e.r.id,e.r.version,e.t,e.name,e.zone,e.level,e.seconds,e.win==null?'未知':e.win?'是':'否',e.reason,e.hp,e.damage,e.remain,e.alive,e.key,e.start,e.bonus,e.alt,
        ...ids.flatMap(i=>{const p=person(e.r,i),m=p?point(p,e.t):null;return [m?.hp,m?.mana,m?.fight,m?.engaged,m?.hits]})])])
  return c.card(detailTitle('遭遇明细 · '+list.length+' 条'),vstack(selectors,
    active?'<div class="inset">'+vstack('<strong>'+label(active.r)+' · '+eventStamp(active)+' · '+(deaths?'倒地前记录':'结算时队伍状态')+'</strong>',
      deaths?deathContext(c,active):bossContext(c,active,downs))+'</div>':'',
    pager(c,list,rows,7),note('按分钟定位。CSV 导出已筛选的'+(deaths?'倒地与可用秒级快照。':'首领战和结算时队员状态。'))),view)
}

const tenMinuteBins=runs=>Array.from({length:Math.ceil(Math.max(1,...runs.map(r=>r.minutes))/10)},(_,i)=>(i+1)*10)
export function monsters(c) {
  const {runs,tools,entries}=scope(c)
  if(!entries.length)return tools+blank('当前筛选没有遭遇记录。')
  const order=(a,b)=>b.r.id-a.r.id||b.t-a.t
  const attempts=runs.flatMap(r=>r.bosses.map((b,i)=>bossRecord(r,b,i))).sort(order)
  const downs=collectDeaths(entries).sort(order)
  const known=attempts.filter(e=>typeof e.win==='boolean')
  const mode=c.s.mode==='deaths'?'deaths':'boss'
  const wins=items=>items.filter(d=>d.win)
  const time=items=>median(wins(items).map(b=>b.seconds))
  const seconds=x=>valid(x)?round(x)+' 秒':'—'
  const fight=sum(entries.map(x=>total(x.p.steps,'fight')))
  const overview=c.stats([
    ['首领挑战',runs.some(r=>cap(r,'bosses'))||attempts.length?attempts.length+' 次':'—',runs.length+' 场 · 按队伍计次'],
    ['挑战成功率',frac(c,wins(known).length,known.length),wins(known).length+' 次击败 / '+known.length+' 次已知结果'],
    ['击败时间中位数',seconds(time(attempts)),'仅含成功的挑战'],
    ['累计倒地',runs.some(r=>cap(r,'deaths'))||downs.length?downs.length+' 次':'—',fight&&runs.every(r=>cap(r,'deaths'))?'每 10 分钟实战 '+(downs.length*600/fight).toFixed(2)+' 次':'缺少完整战斗或倒地记录']
  ])
  const dimension=['reason','enemy'].includes(c.s.by)?c.s.by:'zone'
  const buckets=ranked(downs,dimension)
  const stattitle={zone:'区域',reason:'原因',enemy:'敌人'}[dimension]
  const reasons=c.card('倒地分布 · '+stattitle,vstack(
    downs.length?c.bars(buckets.slice(0,6).map(d=>[c.esc(d.title),d.values.length,'var(--accent)',d.values.length+' 次'])):blank('没有倒地记录'),
    note('按倒地次数排序'+(buckets.length>6?'，显示前 6 项':'')+'。按实战时长折算的结果见下方区域压力。')
  ),c.tabs('by',[['zone','区域'],['enemy','敌人'],['reason','原因']],'zone'))
  const bins=tenMinuteBins(runs)
  const countBins=data=>bins.map(t=>data.filter(d=>d.t<=t&&d.t>t-10).length)
  const pressure=c.card('挑战与倒地时段',vstack(c.line([
    {name:'首领挑战结束',values:countBins(attempts),color:'var(--blue)'},
    {name:'玩家倒地',values:countBins(downs),color:'var(--accent)'}
  ],bins.map(t=>t+'′'),{height:190,unit:' 次',selected:bins.indexOf(c.s.mPeriod),onPoint:i=>showDetail(c,{mPeriod:bins[i],page:0,mEvent:null})}),
    note('每 10 分钟累计次数。点选时段筛选下方遭遇明细。')))
  const sort=c.s.order||'fails'
  const bossRows=ranked(attempts,'name').map(d=>({
    name:d.title,values:d.values,known:count(d.values,x=>typeof x.win==='boolean'),rate:wins(d.values).length/Math.max(1,count(d.values,x=>typeof x.win==='boolean')),
    fails:d.values.filter(x=>x.win===false),success:time(d.values),worst:Math.max(...d.values.map(x=>x.seconds).filter(valid))
  })).sort((a,b)=>sort==='time'?(b.success??-1)-(a.success??-1):sort==='rate'?a.rate-b.rate:b.fails.length-a.fails.length||a.rate-b.rate)
  const ranking=c.card('首领难度明细',bossRows.length?c.table(
    ['首领','出现区域','击败 / 挑战','成功率','击败中位耗时','最长挑战','失败原因','失败剩余生命中位','记录'],
    bossRows.map(d=>[c.esc(d.name),c.esc(unique(d.values.map(x=>x.zone)).join('、')),wins(d.values).length+' / '+d.known,
      frac(c,wins(d.values).length,d.known),seconds(d.success),seconds(d.worst),
      ranked(d.fails,'reason').map(x=>c.esc(x.title)+' '+x.values.length).join(' · ')||'—',format(c,median(d.fails.map(e=>e.remain)),'%'),
      horizontal(...(d.fails.length?['全部','未击败']:['全部']).map(k=>c.btn(k,()=>showDetail(c,{focus:d.name,mode:'boss',mCause:k,mEvent:null,mPeriod:-1,page:0}),
        mode==='boss'&&c.s.focus===d.name&&c.s.mCause===k?'small primary':'small')))])
  ):blank('没有首领挑战记录'),picker(c,'order',[['fails','未击败次数优先'],['rate','成功率最低优先'],['time','击败耗时最长优先']],sort))
  const details=monsterDetails(c,attempts,downs,mode,c.s.focus)
  return '<div class="between"><strong>区域与首领 · '+runs.length+' 场</strong>'+tools+'</div>'+
    coverage(c,runs,['bosses','deaths','waves','casts'])+overview+'<div class="grid2">'+pressure+reasons+'</div>'+pressureTable(c,entries,downs)+ranking+
    (attempts.length?bossPressure(c,attempts,downs):'')+details
}
