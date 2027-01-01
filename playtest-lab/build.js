
// All analysis is derived from the filtered run list. A seat is one player in one run.
const distinct = values => [...new Set(values)]
const median = list => {
  const a = [...list].sort((a,b)=>a-b), n=a.length
  return n ? (a[Math.floor((n-1)/2)] + a[Math.floor(n/2)])/2 : null
}
const minutes = n => n == null ? '—' : `${n} 分`
const mid = list => minutes(median(list))
const end = x => x.p.minutes.at(-1)
const runNo=run=>'#'+String(run.id).padStart(2,'0')
const active = m => m.active!=null
const equipped = m => m.equip!=null
const retained = m => equipped(m) && m.removed==null
const counter = list => {
  const counts = new Map()
  for (const item of list) counts.set(item,(counts.get(item)||0)+1)
  return [...counts].sort((a,b)=>b[1]-a[1])
}
const selectedMod = (c,mods,preferred) => mods.includes(c.s.mod) ? c.s.mod : mods.includes(preferred) ? preferred : mods[0]
const modPick = (c,mods,selected,reset={},allTitle='',key='mod',label='选择模块') => {
  const text = name => c.esc(name || allTitle)
  const list = allTitle ? ['',...mods] : mods
  return `<select aria-label="${label}" ${c.on(e=>c.set({[key]:e.target.value,...reset}),'change')}>${list.map(v=>`<option value="${c.esc(v)}" ${v===selected?'selected':''}>${text(v)}</option>`).join('')}</select>`
}
const empty = msg => `<div class="inset muted bl-empty">${msg}</div>`
const seatLabel = (c,x) => `<div class="row">${c.who(x.p.id)} <span class="muted tiny">${runNo(x.run)} · ${c.esc(x.run.version)}</span></div>`
const jump = (c,x,t,label='') => c.btn(`${c.icon('play')} ${label || t+'′ 回看'}`,()=>c.jump(x.run.id,x.p.id,t),'small')
const sub = s => `<div class="tiny muted">${s}</div>`
const pageRows = (c,rows,key,head,make,none='暂无符合条件的记录',n=8) => {
  if(!rows.length)return empty(none)
  const max = Math.ceil(rows.length/n)
  const page = Math.max(0,Math.min(max-1,Number(c.s[key])||0))
  const prev = page ? c.btn('上一页',()=>c.set({[key]:page-1}),'small'):''
  const next = page+1<max?c.btn('下一页',()=>c.set({[key]:page+1}),'small'):''
  const foot=max===1?'':`<div class="between bl-foot">${sub(`共 ${rows.length} 条 · 第 ${page+1} / ${max} 页`)}<div class="row">${prev}${next}</div></div>`
  return c.table(head,rows.slice(page*n,page*n+n).map(make))+foot
}
const sheet = `<style>
  .bl-foot{margin-top:14px}.bl-empty{text-align:center;padding:22px 8px}.bl-btm{margin-top:12px}
  .bl-selects select{max-width:100%}.bl-wrap{container-type:inline-size;min-width:0}
  .bl-mini{display:inline-flex;align-items:center;gap:5px;min-width:0;padding:5px 8px;border-radius:7px;background:var(--soft);font-size:12px;color:var(--ink)}
  .bl-action{font:inherit;color:var(--ink);background:none;padding:0;border:0;cursor:pointer;text-align:left}
  .bl-action:hover{text-decoration:underline;text-underline-offset:4px}
  .bl-strip{display:flex;flex-wrap:wrap;align-items:center;gap:8px 12px}
  .bl-row{display:grid;grid-template-columns:auto minmax(0,1fr) auto;align-items:center;gap:10px 16px}
  .bl-row+.bl-row{border-top:1px solid var(--line);padding-top:14px;margin-top:14px}
  .bl-dim{color:var(--muted);font-size:12px}.bl-right{color:var(--accent);font-weight:600}
  .bl-picks{display:flex;flex-wrap:wrap;gap:7px;align-items:center}
  .bl-picks button{display:inline-flex;gap:6px;align-items:center;border:1px solid var(--line);background:var(--panel);color:var(--ink);border-radius:9px;font:inherit;font-size:13px;padding:7px 10px;cursor:pointer}
  .bl-picks button:is(:hover,[aria-pressed=true]){border-color:var(--accent);color:var(--ink);background:color-mix(in srgb,var(--accent) 9%,var(--panel))}

  .bl-story{display:grid;gap:10px;grid-template-columns:auto minmax(0,1fr);align-items:baseline}
  .bl-story>time{font-variant-numeric:tabular-nums;font-weight:600}
  .bl-step{display:flex;justify-content:space-between;align-items:center;gap:8px;flex-wrap:wrap;border-left:2px solid var(--line);padding:8px 0 8px 16px;position:relative}
  .bl-step:before{content:'';position:absolute;top:16px;left:-5px;background:var(--dot);width:8px;height:8px;border-radius:100%}
  .bl-step b{font-size:13px}
  .bl-stage{display:grid;gap:7px}.bl-stage+.bl-stage{border-top:1px solid var(--line);padding-top:14px}
  .bl-labels{display:flex;flex-wrap:wrap;gap:5px;align-items:center}
  .bl-uid{font-family:ui-monospace,monospace;font-size:12px;overflow-wrap:anywhere;color:var(--muted)}
  .bl-tag{color:var(--ink);background:var(--soft);border-radius:6px;font-size:12px;padding:4px 7px}
  .bl-query{width:150px;max-width:100%;min-width:0;background:var(--panel);border:1px solid var(--line);border-radius:8px;padding:7px 10px;color:var(--ink);font:inherit}
  .bl-small{font-size:13px}.bl-mini:has(button:hover){background:color-mix(in srgb,var(--accent) 10%,var(--panel))}
  .bl-track{display:flex;gap:2px;overflow:hidden;border-radius:7px;height:20px;background:var(--soft)}
  .bl-track button{flex-grow:var(--span);flex-basis:0;border:0;background:var(--cell);padding:0;min-width:2px}
  .bl-track button:is(:hover,:focus-visible){outline:2px solid var(--ink);outline-offset:-2px}
  .bl-chart{display:grid;gap:10px}
  .bl-legend{display:flex;gap:7px 12px;flex-wrap:wrap}
  .bl-legend i{display:inline-block;width:8px;height:8px;border-radius:50%;margin-right:4px}
  @media(max-width:540px){.bl-story{gap:5px}.bl-step{padding-left:10px}.bl-step .btn.small{padding:5px 7px}.bl-strip{gap:6px}.bl-strip .seg{max-width:100%;overflow:auto}}
  @container(max-width:475px){.bl-row{grid-template-columns:1fr auto;gap:8px}.bl-row>div:nth-child(2){grid-column:1/-1;grid-row:2}}
</style>`
const colorAt = i => ['var(--accent)','var(--blue)','var(--purple)','var(--green)','var(--gold)','var(--muted)'][i%6]
const labelLink = (c,name,click,title='查看模块档案') => `<button type="button" class="bl-action" aria-label="${title} · ${c.esc(name)}" ${c.on(click)}>${c.mod(name)}</button>`
const handChain = (c,hand,ids) => hand.length ? hand.map((name,i)=>`<span class="bl-mini">${labelLink(c,name,()=>ids?.[i]?c.go('life',{uid:ids[i]}):c.go('modules',{mod:name}),ids?.[i]?'查看该实例':'查看模块档案')}</span>`).join('<span class="bl-dim">→</span>') : sub('空')
const handState = (c,s) => ['left','right'].map((k,i)=>`<div class="bl-picks" style="margin-top:5px">${sub(i?'右手':'左手')}${handChain(c,s[k],s[k+'Ids'])}</div>`).join('')



const minuteRows = p => p.minutes || p.steps
const total=(rows,key)=>add(rows,x=>x[key])
const pin = (c,x,t) => c.pinBtn?.(x.run.id,x.p.id,t) || ''
const focus = (c,x,t,label) => `<div class="row">${jump(c,x,t,label)}${pin(c,x,t)}</div>`
const uidTag = (c,uid) => `<span class="bl-uid">${c.esc(uid)}</span>`
const instance = (c,uid,text='实例') => c.btn(text,()=>c.go('life',{uid}),'small')
const itemsOf = all => all.flatMap(x=>x.p.loot.map(m=>({...x,m})))
const ids=rows=>distinct(rows.map(x=>x.run?x.run.id+':'+x.m.uid:x.m.uid))
const inHand = (s,uid) => s.leftIds?.includes(uid)||s.rightIds?.includes(uid)
const pageSelect = (c,key,values,label,patch={}) => modPick(c,values,c.s[key]||'',patch,label,key,label)
const ratios = (c,list,d) => c.bars(list.map(([key,n],i)=>[key,n,colorAt(i),`${n} · ${c.pct(n,d)}`]))
const moment = t => t==null?'—':`${t}′`
const hitsFor = (p,uid) => (p.chains||[]).filter(a=>a.uids.includes(uid))
const chainLink = (c,h) => `<div class="bl-labels">${h.names.map((n,i)=>`<span class="bl-mini">${labelLink(c,n,()=>c.go('life',{uid:h.uids[i]}),'查看该实例')}</span>`).join('<span class="muted">→</span>')}</div>`
const asTags = values => `<div class="bl-labels">${values.map(x=>`<span class="bl-tag">${x}</span>`).join('')}</div>`
const nonempty = (c,msg='当前筛选没有记录，请调整筛选。') => {
  c.exportData([['说明'],[msg]])
  return sheet+empty(msg)
}


// The flow bands represent seat counts. Keep the full population visible when selecting one node.
function flow(c,rows,titles) {
  const width = 104, gap = 9
  const columns = titles.map((title,j)=>{
    const labels = counter(rows.map(x=>x.path[j]))
    const main = labels.length>6?labels.slice(0,5):labels
    const names = main.map(x=>x[0])
    if(names.length<labels.length)names.push('其他')
    return names.map((label,i)=>{
      const members = rows.filter(r=>label==='其他'?!names.slice(0,-1).includes(r.path[j]):label===r.path[j])
      return {label,members,i,j,key:`${j}-${label}`,ink:colorAt(i)}
    })
  })
  const count = Math.max(...columns.map(col=>col.length))
  const height = Math.max(176,count*46)
  const peak = Math.max(...columns.flat().map(n=>n.members.length))
  const unit = 38/peak
  const selected = columns.flat().find(n=>c.s.node===n.key)
  const matches = selected ? selected.members : rows
  const enabled = new Set(matches)
  for (const column of columns) {
    for(const node of column){
      const bar = unit*node.members.length
      const cy = (node.i+.5)*height/column.length
      Object.assign(node,{cy,y1:cy-bar/2,y2:cy-bar/2,bar})
    }
  }
  function ribbons(a,b) {
    let paths=''
    for(const src of a) for(const dest of b){
      const connection=src.members.filter(r=>dest.members.includes(r))
      if(!connection.length)continue
      const n=connection.length
      const hl=connection.filter(r=>enabled.has(r)).length
      const ribbon=(n,opacity)=>{
        const w=n*unit, start=src.y1+w/2, stop=dest.y2+w/2
        if(!w)return
        paths+=`<path d="M0 ${start} C50 ${start},54 ${stop},104 ${stop}" fill="none" stroke="${src.ink}" stroke-width="${w}" opacity="${opacity}"><title>${c.esc(src.label)} → ${c.esc(dest.label)} · ${n} 人局</title></path>`
        src.y1+=w
        dest.y2+=w
      }
      ribbon(hl,selected?0.57:0.32)
      ribbon(n-hl,.08)
    }
    return `<svg width="100%" height="${height}" viewBox="0 0 ${width} ${height}" preserveAspectRatio="none" aria-hidden="true">${paths}</svg>`
  }
  const nodes=col=>`<div style="position:relative;height:${height}px">${col.map(node=>{
    const picked = node===selected
    const num=node.members.filter(r=>enabled.has(r)).length
    const attr=c.on(()=>c.set({node:picked?'':node.key,branchSeat:null,branchPage:0}))
    return `<button class="bl-node" aria-pressed="${picked}" ${attr} style="top:${node.cy}px;--color:${node.ink};opacity:${num?1:.55}" title="${c.esc(node.label)} · ${node.members.length} 人局"><span>${c.esc(node.label)}</span><b>${node.members.length}</b></button>`
  }).join('')}</div>`
  const chart=`<style>
    .bl-river{display:grid;grid-template-columns:1fr .82fr 1fr .82fr 1fr;align-items:center;margin-top:12px;isolation:isolate;gap:0}
    .bl-river>div{min-width:0}.bl-river>.bl-label{text-align:center;font-weight:550;font-size:13px;color:var(--muted)}
    .bl-river .bl-node{position:absolute;left:0;transform:translateY(-50%);display:flex;align-items:center;gap:4px;justify-content:space-between;width:100%;border:1px solid var(--line);border-left:4px solid var(--color);font:inherit;padding:0 ${gap}px;font-size:13px;height:40px;background:var(--panel);color:var(--ink);border-radius:7px;cursor:pointer}
    .bl-node>span{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.bl-node b{font-size:13px}
    .bl-river .bl-node:is(:hover,[aria-pressed=true]){border-color:var(--color);background:color-mix(in srgb,var(--color) 10%,var(--panel))}
    @container(max-width:720px){.bl-river{grid-template-columns:1fr .37fr 1fr .37fr 1fr}.bl-river .bl-node{font-size:12px;height:38px;padding:0 5px}}
    @container(max-width:410px){.bl-river{grid-template-columns:1fr .2fr 1fr .2fr 1fr}.bl-river .bl-node{display:block;border-left-width:2px;line-height:1.3}.bl-node>span{display:block}.bl-river>.bl-label{font-size:11px}}
  </style><div class="bl-wrap"><div class="bl-river">${titles.map((t,i)=>`<div class="bl-label" style="grid-column:${1+2*i}">${t}</div>`).join('')}${nodes(columns[0])}${ribbons(columns[0],columns[1])}${nodes(columns[1])}${ribbons(columns[1],columns[2])}${nodes(columns[2])}</div></div>`
  return {chart,matches,selected}
}




// Synthetic rows have complete tracking. On live sessions only use available capabilities.
function seats(c){
  const defs=new Map(c.mods.map(m=>[m.name,m]))
  return c.runs.filter(r=>c.s.rid==null||r.id===c.s.rid).flatMap(run=>run.players
    .filter(p=>c.s.pid==null||p.id===c.s.pid)
    .map(p=>({
      run,p,defs,id:run.id+':'+p.id,live:!!(run.live||c.isLive),
      tracked:key=>!(run.live||c.isLive)||run.capabilities?.[key]===true
    })))
}
function coverage(c,rows){
  const texts=[]
  if(c.s.rid!=null||c.s.pid!=null)texts.push(`<div class="between">${c.badge([c.s.rid!=null?'第 '+c.esc(c.s.rid)+' 场':'',c.s.pid!=null?c.esc(c.people[c.s.pid]):''].filter(Boolean).join(' · '),'blue')}${c.btn('清除玩家与场次限定',()=>c.set({rid:null,pid:null}),'small')}</div>`)
  const blind=rows.filter(x=>!x.tracked('chains')).length
  const incomplete=rows.filter(x=>!x.tracked('loot')).length
  if(blind||incomplete)texts.push(`<div class="inset bl-small">${c.badge('采集范围','orange')}　${[blind?blind+' 人局缺少完整命中链':'',incomplete?incomplete+' 人局缺少完整获得记录':''].filter(Boolean).join('，')}。仅显示已采集的证据，缺失不计作失败。— 代表没有足够记录。</div>`)
  return texts.join('')
}
const escVal=(c,v)=>v==null||v===''?'—':c.esc(v)
const add=(a,f)=>a.reduce((s,d)=>s+(f(d)||0),0)
const stamp=(x,h)=>[x.run.id,x.p.id,h.id??'c'+x.p.chains.indexOf(h)].join(':')
const exportBtn=(c,rows,name)=>c.btn(c.icon('download',14)+' '+c.esc(name)+' · '+(rows.length-1)+' 行',()=>{
  if(rows.length<2)return c.toast?.('当前面板没有明细可导出')
  c.exportCSV(rows,'PAWA-'+name+'.csv')
},'small')
const styles=(p)=>distinct(p.buildTies?.length?p.buildTies:[p.build||'未分类'])
const styleLabel=p=>styles(p).join(' / ')
const family=(x,n)=>x.defs.get(n)?.tags||[]
const which=h=>h==='左手'?'left':h==='右手'?'right':null
const firstShot=(x,names)=>names?.find(n=>x.defs.get(n)?.type==='弹体')
const share=(c,n,d)=>d?c.pct(n,d):'—'
const profile=(c,p)=>p.formed!=null?moment(p.formed):p.formedStatus==='未成型'?'自报未成型':'未评价'
const idleRows=(x,t,n)=>Number.isFinite(t)&&t+n<=x.run.minutes&&x.p.minutes.slice(t+1,t+n+1).filter(v=>v.observed!==false).length===n
const eligible=(x,t,n)=>x.tracked('chains')&&idleRows(x,t,n)
const statusAt=x=>{
  const {m}=x
  if(m.sent!=null)return '转赠'
  if(!equipped(m))return x.tracked('loot')?'未装入':'未记录装入'
  if(active(m))return retained(m)?'生效留用':'生效后卸下'
  if(!x.tracked('chains'))return '命中未知'
  if(m.removed!=null)return '未命中即卸下'
  if(!eligible(x,m.equip,5))return '观察不足'
  return '有机会未命中'
}
function assembly(x,m,q=x.p.choices?.find(y=>y.uid===m.uid)){
  const t=m.equip??q?.t??m.t,s=x.p.minutes[t],pos=which(m.hand||q?.hand)
  const names=pos?s?.[pos]||[]:[],ids=pos?s?.[pos+'Ids']||[]:[]
  const def=x.defs.get(m.name)
  const budget=m.budget??q?.budget??(pos?s?.[pos+'Budget']:null)
  const cost=def?.cost
  const linked=equipped(m)&&ids.includes(m.uid)
  const mana=m.mana??q?.mana??(linked&&names.every(n=>Number.isFinite(x.defs.get(n)?.cost))?add(names,n=>x.defs.get(n).cost):null)
  const noPower=Number.isFinite(budget)&&Number.isFinite(cost)&&budget<cost&&def?.type==='弹体'
  const over=Number.isFinite(mana)&&Number.isFinite(budget)&&mana>budget
  const issue=noPower?'缺蓝':m.issue||''
  const shot=firstShot(x,names)
  const bare=shot?x.defs.get(shot)?.cost:null
  let label=''
  if(noPower)label='弹体超上限'
  else if(issue==='错位')label='修饰错位'
  else if(issue==='缺蓝')label='法力不足'
  else if(over)label='整手超预算'
  else if(Number.isFinite(mana)&&Number.isFinite(budget))label='整手预算内'
  else label='预算未知'
  return {budget,mana,cost,over,noPower,issue,label,bare,linked,pos,names,ids}
}
function inspect(x){
  const {m,p}=x
  const info=assembly(x,m)
  const hits=hitsFor(p,m.uid)
  const cur=hits[0],start=m.equip
  const wait=active(m)&&equipped(m)?m.active-start:null
  const enough=eligible(x,start,5)
  const quick=enough&&wait!=null&&wait<=5
  const outcome=statusAt(x)
  const prior=cur&&info.pos?p.minutes[cur.t-1]:null
  const load=prior?.[info.pos+'Ids']||[]
  const missing=load.filter(id=>id&&!cur.uids.includes(id))
  const skipped=missing.map(id=>p.loot.find(l=>l.uid===id)?.name).filter(Boolean)
  const observed=cur&&load.includes(m.uid)
  const action=observed?(missing.length?'部分参与':'整手参与'):cur?'命中链可见':active(m)?'命中无链':!x.tracked('chains')?'命中未知':equipped(m)?outcome:'—'
  return {...x,...attemptStats(x),info,hits,wait,enough,quick,outcome,action,skipped}
}
// An attempt may include several physical items. The same hand attempt ID must be counted only once across items.
function attemptStats(x){
  const {m,p}=x
  const attempts=equipped(m)?(p.attempts||[]).filter(a=>a.uids.includes(m.uid)||a.skipped.includes(m.uid)):[]
  const tried=attempts.filter(a=>a.opportunities>0)
  const cast=tried.filter(a=>a.count>0&&a.uids.includes(m.uid))
  const first=cast[0]?.t??m.cast
  const missed=tried.filter(a=>!a.count||a.skipped.includes(m.uid))
  const incomplete=attempts.length===0||!x.tracked('casts')
  const extra=first!=null&&active(m)?m.active-first:null
  const onset=!equipped(m)?'未装入':!x.tracked('chains')?'命中未知':extra!=null?extra<=0?'首发命中':'额外等待':
    m.removed!=null?'命中前卸下':!eligible(x,m.equip,5)?'观察不足':incomplete?'尝试未知':!tried.length?'无出手':!cast.length?'未能施放':'已放未中'
  return {attempts,first,extra,onset,trials:incomplete?null:tried.length,skips:incomplete?null:missed.length,
    missed:incomplete?null:total(missed,'opportunities'),partial:incomplete?null:cast.filter(a=>a.skipped.length).length,
    firstFull:cast.find(a=>a.reason==='完整')?.t,firstPartial:cast.find(a=>a.reason==='降级')?.t}
}
function attemptDetail(x,a){
  const name=id=>x.p.loot.find(l=>l.uid===id)?.name||id
  const targets=a.uids.map(name)
  const skipped=a.skipped.map((id,i)=>name(id)+'（'+(a.reasons?.[i]||'原因未知')+'）').join(' / ')
  const result=a.opportunities===0?'没有出手':!a.count?'未能施放':a.skipped.includes(x.m.uid)?'未参与':x.tracked('chains')?a.hit===true?'命中':a.hit===false?'未命中':'未知':a.hit?'接触目标':'命中未知'
  const shot=firstShot(x,[...targets,...a.skipped.map(name)])
  return {targets:targets.join(' → '),skipped,result,bare:x.defs.get(shot)?.cost}
}
function lockItem(c,x,align='equip',text='对齐这件实物'){
  const {m,run,p}=x
  return c.btn(text,()=>c.go('compare',{rid:run.id,pid:p.id,t:m.equip??m.t,mod:m.name,align,vsUid0:m.uid,vsHand0:m.hand||''}),'small')
}
function attemptRows(c,rows,kind){
  const all=rows.flatMap(x=>x.attempts.map(a=>({x,a})))
  if(!all.length)return sub('该范围未记录可匹配实物编号的逐手尝试。')
  const csv=()=>[['场次','版本','玩家','实物','模块','手','尝试编号（跨实物去重）','分钟','局内毫秒','裸弹耗蓝','整手费用','法力上限','实际消耗','出手机会','该手施放数','施放状态','该实物结果','可参与模块','可参与编号','跳过与原因','跳过编号','有效命中'],...all.map(({x,a})=>{
    const d=attemptDetail(x,a)
    return [x.run.id,x.run.version,x.p.name,x.m.uid,x.m.name,a.hand,stamp(x,a),a.t,a.ms,d.bare,a.mana,a.budget,a.spent,a.opportunities,a.count,a.reason,d.result,d.targets,a.uids.join(' / '),d.skipped,a.skipped.join(' / '),x.tracked('chains')&&a.opportunities&&a.count&&a.uids.includes(x.m.uid)?a.hit:null]
  })]
  return `<div class="stack">
    <div class="between"><strong>逐手施放记录</strong>${c.btn(c.icon('download',14)+' 逐次明细 · '+c.num(all.length)+' 行',()=>c.exportCSV(csv(),'PAWA-逐手施放记录.csv'),'small')}</div>
    ${pageRows(c,all,kind+'Attempts',['分钟 / 手','实物','裸弹 / 整手 / 上限','该手施放 / 机会','施放状态','实物结果','可参与链','跳过与原因'],({x,a})=>{
      const d=attemptDetail(x,a)
      return [focus(c,x,a.t,moment(a.t)+' '+c.esc(a.hand)),instance(c,x.m.uid,c.esc(x.m.uid)),[d.bare,a.mana,a.budget].map(n=>n??'—').join(' / '),[a.count,a.opportunities].map(n=>n??'—').join(' / '),escVal(c,a.reason),d.result,escVal(c,d.targets),escVal(c,d.skipped)]
    },'',4)}
    ${sub('一行对应一次逐手记录中的一件实物。跨物品汇总按尝试编号去重，模拟局同手同分钟多发合并。接触目标仅代表实机碰撞，未确认有效扣血。')}
  </div>`
}
function handScore(x){
  const {p}=x,known=x.tracked('chains')
  const vals=['左手','右手'].map(hand=>add(p.chains,h=>h.hand===hand?h.damage:0))
  const [left,right]=vals,base=left+right
  const dominant=!known||!base?'—':left===right?'两手持平':left>right?'左手':'右手'
  const groups=new Map()
  for(const h of p.chains){
    const key=h.hand+' · '+h.names.join(' → ')
    if(!groups.has(key))groups.set(key,{key,damage:0,minutes:new Set(),count:0,first:h})
    const line=groups.get(key)
    line.damage+=h.damage||0
    line.minutes.add(h.t)
    line.count+=h.count||0
  }
  const ranked=[...groups.values()].sort((a,b)=>b.damage-a.damage)
  const used=[...ranked].sort((a,b)=>b.minutes.size-a.minutes.size||b.damage-a.damage)
  const regular=used.filter(q=>q.minutes.size===used[0]?.minutes.size).map(q=>q.key).join(' / ')
  return {known,left,right,base,dominant,ranked,lead:ranked[0],regular,span:used[0]?.minutes.size}
}
function routeDetails(c,x,score){
  const f=x.p,statement=f.intent||f.notes?.find(n=>n.intent)?.intent
  const top=score.lead
  const head=`<div class="between">${seatLabel(c,x)}${asTags(['玩家自认 · '+escVal(c,f.selfBuild),'终局候选 · '+c.esc(styleLabel(f)),'成型 · '+profile(c,f)])}</div>`
  const chart=score.base&&score.known?c.bars([['左手',score.left,c.colors[0],share(c,score.left,score.base)],['右手',score.right,c.colors[1],share(c,score.right,score.base)]]):sub('尚无可归到双手的完整命中链')
  return c.card('哪只手真正承担输出',`<div class="stack">${head}${statement?sub('玩家意图 · '+c.esc(statement)):''}${chart}
    ${score.known&&score.regular?sub('按命中分钟数的主力 · '+c.esc(score.regular)+' · 各 '+score.span+' 分钟。以下按整链伤害排序。'):''}
    ${top?c.table(['主要命中链','伤害','占双手链','命中分钟数','施放','首次'],score.ranked.slice(0,4).map(z=>[c.esc(z.key),c.num(z.damage),share(c,z.damage,score.base),z.minutes.size,c.num(z.count),focus(c,x,z.first.t,moment(z.first.t))])):''}
    ${sub('同一手序按手别、模块名称和顺序归并。占比分母为本人的左右手已记录链伤害，含团队增量。终局标签并列时全部保留，实际输出与玩家自认分开统计。')}
    </div>`,c.btn('体验与意图',()=>c.go('experience',{rid:x.run.id,pid:f.id}),'small'))
}


// Separate recorded candidates, affordable combinations and the chosen hand at the time of receipt.
function choiceFit(x,q,m){
  const info=assembly(x,m,q)
  const price=x.defs.get(q.name)?.cost
  const options=distinct(q.options||[])
  const budget=q.budget??info.budget
  const canTest=Number.isFinite(price)&&Number.isFinite(budget)
  const afford=canTest?options.filter(n=>Number.isFinite(x.defs.get(n)?.cost)&&x.defs.get(n).cost+price<=budget):[]
  const shared=n=>family(x,n).some(t=>family(x,q.name).includes(t))
  const linked=afford.filter(shared)
  const ready=Number.isFinite(q.mana)&&Number.isFinite(budget)&&q.mana<=budget
  return {options,afford,linked,ready,canTest,budget,info}
}
function routeChoices(x,gate,n,hand){
  const {p,run}=x
  const side=which(hand)
  const shots=s=>firstShot(x,s?.[side])||(side==='left'?s?.core:null)
  const initial=p.chains.filter(h=>h.t<=gate&&h.hand===hand).at(-1)
  const baseline=firstShot(x,initial?.names)
  const path=[]
  for(const s of p.minutes.slice(gate)){
    const core=(s.observed===false?'未采集':shots(s))||'无弹体'
    if(path.at(-1)?.core===core)continue
    if(path.length)path.at(-1).stop=s.t
    path.push({core,t:s.t,stop:run.minutes})
  }
  const choices=[]
  for(const q of p.choices||[]){
    if(q.t<=gate||x.defs.get(q.name)?.type!=='弹体')continue
    const before=(side==='left'?q.before:q.beforeRight)??shots(p.minutes[q.t-1])
    if(q.name===before)continue
    const m=p.loot.find(l=>l.uid===q.uid)
    if(!m)continue
    const fit=choiceFit(x,q,m)
    const changed=m.hand===hand&&equipped(m)
    const held=equipped(m)?(m.removed??run.minutes)-m.equip:null
    const enough=changed&&eligible(x,m.equip,n)
    const back=changed&&before?p.minutes.find(s=>s.t>m.equip&&shots(s)===before)?.t:null
    const sample=changed?p.chains.filter(h=>h.t>m.equip&&h.t<=m.equip+n):[]
    const links=sample.filter(h=>h.uids.includes(m.uid))
    const hitMinutes=distinct(links.map(h=>h.t)).length
    const damage=total(links,'damage'), base=total(sample,'damage')
    const lead=enough&&base>0&&damage/base>.5
    const retained=enough&&held>=n
    const heldHit=retained&&hitMinutes>0
    choices.push({m,q,before,changed,held,back,heldHit,enough,retained,lead,damage,base,hitMinutes,...fit})
  }
  const tried=choices.filter(d=>d.changed)
  const used=tried.filter(d=>active(d.m))
  const ret=tried.filter(d=>d.back!=null)
  const kept=tried.filter(d=>d.heldHit)
  const dominant=tried.filter(d=>d.lead)
  const tags=[]
  if(!choices.length)tags.push('无替代记录')
  if(choices.length&&!tried.length)tags.push('未换'+hand)
  if(choices.some(d=>d.q.reason==='保留现有构筑'))tags.push('曾主动保留')
  if(choices.some(d=>d.info.over))tags.push('曾超预算')
  if(tried.some(d=>d.held<=5&&d.m.removed!=null))tags.push('短试 ≤5′')
  if(tried.some(d=>d.enough&&!d.hitMinutes))tags.push('试过未命中')
  if(ret.length)tags.push('曾回切')
  if(kept.length)tags.push('留用且窗口内命中')
  if(dominant.length)tags.push('新弹体输出过半')
  if(p.formed==null)tags.push(p.formedStatus==='未成型'?'自报未成型':'未评价')
  return {...x,initial,baseline,path,choices,tried,used,ret,kept,dominant,tags}
}
function choiceTrace(c,x,gate,n,hand){
  const ids=distinct(x.path.map(d=>d.core))
  const legend=ids.map((k,i)=>`<span><i style="background:${colorAt(i)}"></i>${c.esc(k)}</span>`).join('')
  const segments=x.path.filter(d=>d.stop>d.t).map(d=>{
    const title=c.esc(`${d.t}–${d.stop}′ · ${d.core} · 回看`)
    return `<button type="button" style="--span:${d.stop-d.t};--cell:${colorAt(ids.indexOf(d.core))}" aria-label="${title}" title="${title}" ${c.on(()=>c.jump(x.run.id,x.p.id,d.t))}></button>`
  }).join('')
  const story=`<div class="bl-chart inset">
    <div class="between"><b>${gate}′ 前最后命中的${hand}弹体 · ${escVal(c,x.baseline)}</b>${x.initial?focus(c,x,x.initial.t,'看起点命中'):''}</div>
    <div class="bl-track">${segments}</div>
    <div class="between muted tiny"><span>${gate}′</span><div class="bl-legend">${legend}</div><span>${x.run.minutes}′</span></div>
    ${sub('色带按该手第一枚已装弹体的时长绘制。点任一段可回看，首枚弹体不一定是实际主力。')}
  </div>`
  const table=pageRows(c,x.choices,'chancePage',['获得 / 来源','原弹体 → 替代弹体','可支付搭配 / 同流派','目标手 · 耗蓝 / 上限','决策与理由','首次命中','装备时长','窗口内命中 / 伤害占比','回切','证据'],d=>{
    const {m,q,before,changed,held,back,afford,linked,canTest,info}=d
    return [`${moment(q.t)} · ${c.esc(m.source)}`,
      `<div class="row">${escVal(c,before)} → ${instance(c,m.uid,c.esc(q.name))}</div>${sub(uidTag(c,m.uid))}`,
      `<div style="white-space:normal;min-width:116px;max-width:185px" class="bl-small">${canTest?afford.length+' 张 · '+(linked.length?c.esc(linked.join('、')):'无同标签'):'缺预算'}</div>`,
      `${escVal(c,q.hand)} ${c.badge((q.mana??'—')+' / '+(d.budget??'—'),info.over?'orange':d.ready?'green':'')}${sub(info.label)}`,
      `${changed?'换'+hand:equipped(m)?'另一手尝试':escVal(c,q.decision)}${sub(escVal(c,q.reason))}`,
      moment(m.active),minutes(held),d.enough?d.hitMinutes+' 分 · '+share(c,d.damage,d.base):changed?'观察不足':'—',moment(back),focus(c,x,q.t,'回看')]
  },'观察期内没有记录到不同于这只手的替代弹体。',7)
  return c.card(`${runNo(x.run)} · ${c.esc(x.p.name)} 的替代机会`,`<div class="stack">${story}${asTags(x.tags)}${table}
    ${sub('首 '+n+' 分钟以玩家双手的已记录链伤害为分母，含新弹体的链为分子。回切按再次装回获得前的弹体名称计，可来自另一张同名卡。')}</div>`,
    c.btn('查看全部换装',()=>c.go('builds',{branchSeat:x.id,buildView:'paths',rid:x.run.id,pid:x.p.id}),'small'))
}
function opportunities(c,rows,filter) {
  const max=Math.max(...rows.map(x=>x.run.minutes))
  const gates=[0,5,10,20,30,45,60].filter(t=>t<max)
  const holds=[1,5,10,15,30]
  const standard=max>20?20:0
  const gate=gates.includes(c.s.choiceGate)?c.s.choiceGate:standard
  const threshold=holds.includes(c.s.choiceHold)?c.s.choiceHold:max<=5?1:max<30?5:15
  const hand=c.s.choiceHand==='右手'?'右手':'左手'
  const all=rows.filter(x=>x.run.minutes>gate).map(x=>routeChoices(x,gate,threshold,hand))
  const tags=counter(all.flatMap(x=>x.tags))
  const tag=tags.find(([t])=>t===c.s.choiceTag)?.[0]
  const part=all.filter(x=>(!tag||x.tags.includes(tag))&&(!c.s.choicePlayer||x.p.name===c.s.choicePlayer))
  const count=key=>part.filter(x=>x[key].length).length
  const choices=part.flatMap(x=>x.choices)
  const sample=choices.filter(d=>d.enough)
  const filters=`<div class="bl-strip bl-selects">${filter}${pageSelect(c,'choicePlayer',c.people,'全部玩家',{choiceSeat:null,routePage:0,chancePage:0})}
    ${pageSelect(c,'choiceTag',tags.map(([t])=>t),'全部路径标签',{choiceSeat:null,routePage:0,chancePage:0})}
    ${c.sel('choiceGate',gates.map(t=>[t,`从 ${t}′ 观察`]),standard)}
    ${c.sel('choiceHold',holds.map(t=>[t,`换后 ${t} 分钟`]),threshold)}
    ${c.tabs('choiceHand',[['左手','左手'],['右手','右手']],'左手')}</div>`
  const stats=c.stats([
    ['有替代弹体记录',`${count('choices')} 人局`,`共 ${part.length} 人局 · ${choices.length} 次获得`],
    ['尝试换'+hand,`${count('tried')} 人局`,`获替代后占 ${share(c,count('tried'),count('choices'))}`],
    ['留满窗口并命中',sample.length?`${count('kept')} 人局`:'—',`${sample.filter(d=>d.heldHit).length} / ${sample.length} 次完整观察`],
    ['新弹体输出过半',sample.length?`${count('dominant')} 人局`:'—',`首 ${threshold} 分钟超过双手链伤害一半`]
  ])
  const ready=choices.filter(d=>d.canTest)
  const compatible=ready.filter(d=>d.afford.length)
  const themed=ready.filter(d=>d.linked.length)
  const executable=themed.filter(d=>d.ready)
  const steps=c.card('构筑机会 · 从备选到可用',`<div class="stack">
    ${ratios(c,[['预算已知',ready.length],['单对可支付',compatible.length],['同标签可支付',themed.length],['且整手预算内',executable.length]],choices.length)}
    ${sub(`${gate}′ 后，记录中不同于当时${hand}弹体的获得事件。共 ${ids(choices).length} 件实物，转赠双方分别有决策机会。单对按弹体加一件候选修饰计算，同标签要求共享流派标签，并不保证有数值加成。整手指决策目标手。`)}
    ${asTags([`观察起点前已结束 ${rows.length-all.length} 人局`,`预算未知 ${choices.length-ready.length} 次`,`观察不足 ${choices.filter(d=>d.changed&&!d.enough).length} 次`,`曾回切 ${count('ret')} 人局`])}
  </div>`)
  const stops=choices.filter(d=>!equipped(d.m))
  const reasons=c.card('留包与转赠原因',`<div class="stack">${c.bars(counter(stops.map(d=>d.q.reason||'未记录原因')).map(([k,n],i)=>[c.esc(k),n,colorAt(i),n+' 次']))}
    ${sub('选项仅含获得时有记录的备选。主动保留、受限放弃和未知原因分开看。')}
    <div class="inset bl-strip">${asTags([`留用但首窗零命中 ${sample.filter(d=>d.retained&&!d.hitMinutes).length} 次`,`主动保留 ${stops.filter(d=>d.q.reason==='保留现有构筑').length} 次`,`已装到另一手 ${choices.filter(d=>!d.changed&&equipped(d.m)).length} 次`])}</div></div>`,sub(`共 ${stops.length} 次`))
  const current=part.find(x=>x.id===c.s.choiceSeat)||part.find(x=>x.ret.length)||part[0]
  const table=pageRows(c,part,'routePage',['玩家 / 场次','起点命中 → 终局首弹','获得 / 尝试 / 命中','回切','成型','路径标签','决策'],x=>[
    seatLabel(c,x),`${escVal(c,x.baseline)} → ${escVal(c,x.path.at(-1)?.core)}`,`${x.choices.length} / ${x.tried.length} / ${x.tracked('chains')?x.used.length:'—'}`,x.ret.length,profile(c,x.p),
    `<div style="max-width:240px">${asTags(x.tags)}</div>`,c.btn(x===current?'当前':'看机会',()=>c.go('builds',{...c.s,choiceSeat:x.id,chancePage:0}),x===current?'small primary':'small')
  ],'没有匹配的路径。',6)
  const data=[['场次','版本','玩家','观察起点','观察手','终局首弹','成型状态','成型分钟','路径标签','窗口分钟','获得分钟','实例编号','来源','原弹体','替代弹体','备选','可支付单对','同标签可支付','整手可支付','耗蓝','上限','目标手','决定','理由','首次命中','装备时长','回切','窗口完整','首窗命中分钟','首窗链伤害','首窗双手链伤害','留满且命中','输出过半'],
    ...part.flatMap(x=>x.choices.map(d=>[x.run.id,x.run.version,x.p.name,gate,hand,x.path.at(-1)?.core,profile(c,x.p),x.p.formed,x.tags.join('/'),threshold,d.m.t,d.m.uid,d.m.source,d.before,d.q.name,d.options.join('/'),d.canTest?d.afford.join('/'):'未知',d.canTest?d.linked.join('/'):'未知',d.canTest&&d.q.mana!=null?d.ready:null,d.q.mana,d.budget,d.q.hand,d.q.decision,d.q.reason,d.m.active,d.held,d.back,d.enough,...(d.enough?[d.hitMinutes,d.damage,d.base,d.heldHit,d.lead]:Array(5).fill(''))]))]
  const list=c.card('逐局路径对照',table,exportBtn(c,data,'替代机会'))
  c.exportData(data)
  return filters+stats+`<div class="grid2">${steps}${reasons}</div>`+(current?choiceTrace(c,current,gate,threshold,hand):'')+list
}

export function builds(c) {
  const all = seats(c)
  const mods = counter(all.flatMap(x=>x.p.loot.map(m=>m.name))).map(m=>m[0])
  const name = mods.includes(c.s.mod)?c.s.mod:''
  const rows = all.filter(x=> !name || x.p.loot.some(m=>m.name===name))
  const context=coverage(c,all)
  if(!rows.length)return context+nonempty(c)
  const modesView=`<div class="row">${c.tabs('buildView',[['paths','构筑流向'],['choices','替代机会与回切']],'paths')}</div>`
  const filter=modPick(c,mods,name,{node:'',branchSeat:null,branchPage:0,choiceSeat:null,routePage:0,chancePage:0},'全部获得记录')
  if(c.s.buildView==='choices')return sheet+context+modesView+opportunities(c,rows,filter)
  const hand=c.s.hand==='right'?'right':'left'
  const type = new Map(c.mods.map(m=>[m.name,m.type]))
  const checkpoint=Math.min(45,Math.max(...rows.map(x=>x.run.minutes)))
  const first = (s,t) => s?.[hand]?.find(m=>type.get(m)===t)
  for (const x of rows) {
    const middle=minuteRows(x.p)[checkpoint]
    x.score=handScore(x)
    x.path = [first(minuteRows(x.p)[0],'弹体') || '无弹体',!middle||middle.observed===false?'无记录':first(middle,'修饰') || '无修饰',styles(x.p).length>1?'并列流派':styleLabel(x.p)]
    x.changes=minuteRows(x.p).filter((s,i,a)=>i===0||s.observed!==a[i-1].observed||String(s.leftIds)!==String(a[i-1].leftIds)||String(s.rightIds)!==String(a[i-1].rightIds)||String(s.left)!==String(a[i-1].left)||String(s.right)!==String(a[i-1].right))
  }
  const graph=flow(c,rows,['起手弹体',checkpoint+'′ 修饰','最终玩法'])
  const {matches,selected}=graph
  const modes=counter(rows.flatMap(x=>styles(x.p)))
  const summary=c.stats([
    ['玩家记录',`${rows.length} 人局`,`${distinct(rows.map(x=>x.run.id)).length} 场 · ${distinct(rows.map(x=>x.p.id)).length} 席`],
    ['终局玩法候选',`${modes.length} 种`,`${rows.filter(x=>styles(x.p).length>1).length} 人局并列 · 计入所有候选`],
    ['成型时间中位数',mid(rows.map(x=>x.p.formed).filter(t=>t!=null)),`${rows.filter(x=>x.p.formedStatus==='未成型').length} 自报未成型 · ${rows.filter(x=>x.p.formed==null&&x.p.formedStatus!=='未成型').length} 未评价`],
    ['换装次数中位数',median(rows.map(x=>x.changes.length-1)),'逐分钟双手排列变化']
  ])
  const intro=c.card('构筑流向',graph.chart+`<div class="between">${sub(`单手取最靠左的相应模块，末列取双手玩法。线宽按人局数，点节点查看分支。`)}${name?c.btn(`查看 ${c.esc(name)}`,()=>c.go('modules',{mod:name}),'small'):''}</div>`,
    `<div class="row bl-selects">${filter}${c.tabs('hand',[['left','左手'],['right','右手']],'left')}</div>`)
  const focusIndex=matches.findIndex(x=>x.id===c.s.branchSeat)
  const pageKey=Math.max(0,Math.min(Math.ceil(matches.length/6)-1,Number.isInteger(c.s.branchPage)?c.s.branchPage:Math.floor(focusIndex/6)))
  const slice=matches.slice(pageKey*6,pageKey*6+6)
  const current=slice.find(x=>x.id===c.s.branchSeat)||slice[0]
  const lines=pageRows({...c,s:{...c.s,branchPage:pageKey}},matches,'branchPage',['玩家 / 场次','起手 → '+checkpoint+'′ 修饰','终局候选','主输出手','玩家自认','成型','换装','双手序列'],x=>[
    seatLabel(c,x),`${c.esc(x.path[0])} <span class="muted">→</span> ${c.esc(x.path[1])}`,c.badge(c.esc(styleLabel(x.p)),'purple'),x.score.dominant,escVal(c,x.p.selfBuild),profile(c,x.p),`${x.changes.length-1} 次`,
    c.btn(x===current?'查看中':'展开',()=>c.set({branchSeat:x.id}),x===current?'small primary':'small')
  ],'',6)
  const note=selected?`<div class="between bl-btm">${sub(`当前分支命中 ${matches.length} / ${rows.length} 人局`)}${c.btn('全部分支',()=>c.set({node:'',branchPage:0,branchSeat:null}),'small')}</div>`:''
  const branch=c.card(selected?`分支 · ${c.esc(selected.label)}`:'逐局路径',lines+note,`<div class="muted tiny">共 ${matches.length} 条</div>`)
  const trace = current.changes.map((s,i)=>{
    const before = minuteRows(current.p)[s.t]
    const after = minuteRows(current.p)[s.t+1]
    return `<div class="bl-row"><div><b>${s.t}′</b>${sub(i?s.zone:'初始')}</div><div>${s.observed===false?sub('本分钟未采集'):handState(c,s)}<div class="bl-btm">${sub(`装配前后 1 分钟秒伤　${before?.fight?before.dps:'—'} → ${after?.fight?after.dps:'—'}`)}</div></div>${jump(c,current,s.t,'复盘')}</div>`
  }).join('')
  const history=c.card(`${c.esc(current.p.name)} · ${runNo(current.run)} 双手演变`,`<div class="bl-wrap">${trace}</div><div class="bl-btm">${sub('仅展示手序发生变化的分钟快照，点模块查看档案。秒伤变化也受战斗场景影响。')}</div>`, `<div class="row">${c.btn('看替代机会',()=>c.go('builds',{mod:name,rid:c.s.rid,pid:c.s.pid,buildView:'choices',choiceSeat:current.id}),'small')}${c.btn('查看玩家',()=>c.go('players',{pid:current.p.id,rid:current.run.id}),'small')}</div>`)
  const data=[['场次','版本','玩家','观察手','起手弹体',checkpoint+'分修饰','终局候选','成型状态','成型分钟','换装次数','末局左手','末局右手','玩家自认','玩家意图','左手链伤害','右手链伤害','输出主手','主链','主链伤害','主链命中分钟','命中时长主力（含并列）','主力命中分钟'],
    ...matches.map(x=>[x.run.id,x.run.version,x.p.name,hand==='left'?'左':'右',x.path[0],x.path[1],styleLabel(x.p),profile(c,x.p),x.p.formed,x.changes.length-1,end(x).left.join(' → '),end(x).right.join(' → '),x.p.selfBuild,x.p.intent,x.score.known?x.score.left:null,x.score.known?x.score.right:null,x.score.dominant,x.score.lead?.key,x.score.lead?.damage,x.score.lead?.minutes.size,x.score.known?x.score.regular:null,x.score.known?x.score.span:null])]
  c.exportData(data)
  const scoreRows=matches.filter(x=>x.score.known&&x.score.base)
  const measured=scoreRows.filter(x=>x.score.dominant==='右手').length
  const band=`<div class="between">${asTags([`右手伤害更高 ${measured} / ${scoreRows.length} 人局`,`终局候选并列 ${matches.filter(x=>styles(x.p).length>1).length} 人局`,`已有自认 ${matches.filter(x=>x.p.selfBuild).length} 人局`])}${exportBtn(c,data,'构筑路径')}</div>`
  return sheet+context+modesView+summary+intro+band+branch+routeDetails(c,current,current.score)+history
}


// A gift changes custody, never the physical count. Keep the whole chain when a holder matches.
function lineages(rows) {
  const byId=new Map()
  for(const x of rows){
    if(!byId.has(x.run.id+':'+x.m.uid))byId.set(x.run.id+':'+x.m.uid,[])
    byId.get(x.run.id+':'+x.m.uid).push(x)
  }
  return [...byId.values()].map(parts=>{
    parts.sort((a,b)=>a.m.t-b.m.t||Number(a.m.giftFrom!=null)-Number(b.m.giftFrom!=null))
    const first=parts[0],last=parts.at(-1)
    const used=parts.find(x=>equipped(x.m))
    const users=parts.filter(x=>active(x.m)),hit=users[0]
    const state=retained(last.m)?active(last.m)?'生效留用':statusAt(last):equipped(last.m)?'已卸下':'留包'
    return {...first,parts,last,used,users,hit,state,gift:parts.length>1}
  })
}

function usageStats(x){
  const {m,p}=x
  const minutes=p.minutes.filter((s,i,a)=>i&&a[i-1].observed!==false&&s.observed!==false&&inHand(a[i-1],m.uid))
  if(!x.tracked('chains')||!equipped(m))return {available:equipped(m)?minutes.length:null}
  const hit=new Set(),hand=new Set()
  for(const h of p.chains){
    if(h.uids.includes(m.uid))hit.add(h.t)
    if(h.hand===m.hand)hand.add(h.t)
  }
  let handIdle=0,missing=0,over=0,bare=0,fixed=0,checks=0,initial=0
  let neither=0,noCast=0,skipped=0,tested=0
  const used=new Map(x.attempts.map(a=>[a.t,a]))
  for(const s of minutes){
    const attempt=used.get(s.t)
    if(attempt&&Number.isFinite(s.casts)&&x.tracked('casts')){
      tested++
      if(s.casts===0)neither++
      else if(!attempt.count)noCast++
      else if(!attempt.uids.includes(m.uid))skipped++
    }
    if(!hand.has(s.t))handIdle++
    if(!hit.has(s.t))missing++
    if(m.active==null||s.t<m.active)initial++
    const prev=p.minutes[s.t-1]
    const side=which(m.hand)
    const budget=side&&prev?.[side+'Budget']
    if(!side||!Number.isFinite(budget)||!prev[side]?.length)continue
    if(prev[side].some(n=>!Number.isFinite(x.defs.get(n)?.cost)))continue
    const shot=firstShot(x,prev[side])
    if(!shot)continue
    checks++
    if(x.defs.get(shot).cost>budget)bare++
    if(add(prev[side],n=>x.defs.get(n)?.cost)>budget)over++
    if(x.defs.get(m.name)?.type==='修饰'&&prev[side].indexOf(shot)<prev[side+'Ids'].indexOf(m.uid))fixed++
  }
  return {available:minutes.length,handIdle,missing,hits:hit.size,initial,tested,neither:tested?neither:null,noCast:tested?noCast:null,skipped:tested?skipped:null,over:checks?over:null,bare:checks?bare:null,wrong:checks?fixed:null,checks}
}
function charge(x){
  const m=x.m,limit=m.uses??x.defs.get(m.name)?.uses
  return limit!=null?`${m.leftUses??'—'} / ${limit}${m.empty!=null?' · '+moment(m.empty)+' 用尽':''}`:x.live?'未限定或未记录':'不限'
}
function lifeStory(c,item) {
  const events=[], casts=[], opportunities=[]
  const add=(x,t,label,detail,i)=>{if(t!=null)events.push({x,t,label,detail,i})}
  for(const x of item.parts){
    const {p,m,info,hits,wait,action,skipped}=x
    const choice=p.choices?.find(d=>d.uid===m.uid)
    const detail=m.giftFrom!=null?'来自 '+(x.run.players[m.giftFrom]?.name||c.people[m.giftFrom]||'队友'):m.cost?'实付 '+m.cost+' 金币':m.offers?.length?'候选 '+m.offers.join(' / '):''
    add(x,m.t,m.source==='赠送'?'接收赠物':m.source+'获得',detail,1)
    if(choice)add(x,m.t,'决定'+(choice.decision||'待确认'),(m.reason||choice.reason||'未记录理由')+' · 预计耗蓝 '+(choice.mana??'—')+' / '+(choice.budget??'—'),2)
    add(x,m.equip,'装入'+(m.hand||''),'到手后 '+(m.equip-m.t)+' 分钟 · '+info.label,0)
    add(x,m.hint,'看到提示',info.issue||'检查顺序',4)
    add(x,m.fixed,'完成修正','距装入 '+(m.fixed-m.equip)+' 分钟',1)
    add(x,x.firstFull,'首次整手施放','本手未跳过任何模块',2)
    add(x,x.firstPartial,'首次降级施放','跳过部分模块后，此件仍参与',2)
    add(x,m.cast,'首次合法施放','装入后 '+(m.cast-m.equip)+' 分钟',2)
    add(x,m.active,'首次有效命中','装入后 '+(wait??'—')+' 分钟 · '+action+(skipped.length?' · 当手未参与 '+skipped.join('、'):''),3)
    if(hits.length>1)add(x,hits.at(-1).t,'最后命中','共 '+c.num(total(hits,'count'))+' 次同链施放',3)
    add(x,m.empty,'使用次数耗尽',charge(x),4)
    add(x,m.removed,'卸下','本次装备 '+(m.removed-m.equip)+' 分钟',5)
    add(x,m.sent,'转赠给'+(x.run.players[m.giftTo]?.name||c.people[m.giftTo]||'队友'),'持有 '+(m.sent-m.t)+' 分钟',2)
    if(m.sent==null)add(x,item.run.minutes,'记录结束',item.state+' · '+styleLabel(p),5)
    casts.push(...hits.map(h=>({...x,h})))
    if(equipped(m))opportunities.push(x)
  }
  events.sort((a,b)=>a.t-b.t)
  casts.sort((a,b)=>a.h.t-b.h.t)
  const timeline=[['场次','版本','实物','玩家','分钟','事件','说明'],...events.map(({x,t,label,detail})=>[x.run.id,x.run.version,x.m.uid,x.p.name,t,label,detail])]
  const path=`<div class="bl-story">${events.map(({x,t,label,detail,i})=>
    `<time>${moment(t)}</time><div class="bl-step" style="--dot:${colorAt(i)}"><div><b>${c.esc(x.p.name)} · ${c.esc(label)}</b>${detail?sub(c.esc(detail)):''}</div>${focus(c,x,t,'回看')}</div>`
  ).join('')}</div><div class="bl-btm">${exportBtn(c,timeline,'实物时间线')}</div>`
  const linked=[['场次','玩家','结算号','分钟','手别','生效链','实例顺序','同链施放数','整链伤害','其中团队增量'],...casts.map(x=>[x.run.id,x.p.name,stamp(x,x.h),x.h.t,x.h.hand,x.h.names.join(' → '),x.h.uids.join(' → '),x.h.count,x.h.damage,x.h.bonus])]
  const use=`<div class="stack">
    <div class="bl-stage"><div class="bl-labels">${item.parts.map(x=>c.who(x.p.id)).join(c.icon('arrow',15))} ${c.badge(item.state,item.hit?'green':'')}</div>
    ${sub('首次获得 → 最后持有 · '+(item.users.length?'有效命中者 '+item.users.map(x=>c.esc(x.p.name)).join('、'):item.parts.every(x=>x.tracked('chains'))?'未记录有效命中':'命中证据不足'))}</div>
    <div class="bl-stage">${asTags([`到首次命中 ${item.hit?minutes(item.hit.m.active-item.m.t):'—'}`,`同链施放 ${casts.length||item.parts.every(x=>x.tracked('chains'))?c.num(total(casts.map(x=>x.h),'count')):'—'} 次`,`剩余 / 初始次数 ${charge(item.last)}`])}
    ${opportunities.map(x=>{
      const d=x.usage,a=x.info
      return `<div class="inset stack"><div class="between">${c.who(x.p.id)} ${c.badge(c.esc(x.m.hand||'手别未知')+' · '+a.label,a.noPower||a.issue?'orange':'blue')}</div>
      ${asTags(['模块耗蓝 '+(a.cost??'—'),'整手 '+(a.mana??'—')+' / '+(a.budget??'—'),'首击 · '+x.action])}
      ${c.table(['装备分钟','该手无命中','此件未参与','此件命中','首击前空档'],[[d.available,d.handIdle,d.missing,d.hits,d.initial]])}
      ${c.table(['可核对施放分钟','双手均未施放','仅该手未施放','手施放但此件跳过'],[[d.tested,d.neither,d.noCast,d.skipped]])}
      <div class="row">${lockItem(c,x)}${x.trials?lockItem(c,x,'attempt','按尝试对齐'):''}</div>
      ${sub('可核对预算 '+(d.checks??'—')+' 分钟 · 裸弹超限 '+(d.bare??'—')+' 分 · 整手超限 '+(d.over??'—')+' 分 · 修饰错位 '+(d.wrong??'—')+' 分')}
      ${x.skipped.length?sub('首击时该手未参与模块 · '+c.esc(x.skipped.join('、'))):''}
      </div>`
    }).join('')||sub('没有装入记录')}
    ${attemptRows(c,opportunities,'life')}
    ${sub('按分钟开头手牌计。该手无命中包括未施放和施放未击中；此件未参与只查该编号。预算按手牌费用与法力上限估算，超限、错位和未命中可重叠。')}</div>
    <div class="bl-stage">
      <div class="between"><b>命中明细</b>${exportBtn(c,linked,'实物命中链')}</div>
      ${pageRows(c,casts,'lifeCast',['分钟 / 手','生效手序 / 实例','施放','整链伤害','复盘'],({p,h,run})=>[`${moment(h.t)} · ${c.esc(h.hand)}${sub(c.esc(p.name))}`,chainLink(c,h),h.count,c.num(h.damage),focus(c,{p,run},h.t,'回看')],'没有该编号的有效命中记录。',4)}
      ${sub('点链上任一模块查看同次参与的实物。整链伤害已含团队加成，不能单独归给这件模块。')}
    </div>
  </div>`
  return `<div class="grid2">${c.card('持有与决策时间线',path,sub(`${runNo(item.run)} · ${c.esc(item.run.version)} 版`))}${c.card('最终去向与实战',use)}</div>`
}
export function life(c) {
  const people=seats({...c,s:{...c.s,pid:null}})
  const items=itemsOf(people).map(inspect)
  const all=lineages(items.map(x=>({...x,usage:usageStats(x)})))
  const q=String(c.s.lifeQuery||'').trim().toLowerCase()
  const names=distinct(items.map(x=>x.m.name))
  const outcomes={
    '发生转赠':x=>x.gift,'受赠后生效':x=>x.parts.some(y=>y.m.giftFrom!=null&&active(y.m)),
    '从未装入':x=>!x.used,'装入未生效':x=>x.used&&!x.hit&&x.parts.every(y=>y.tracked('chains')),'生效留用':x=>x.state==='生效留用',
    '已卸下':x=>x.state==='已卸下','错位':x=>x.parts.some(y=>y.m.issue==='错位'),
    '缺蓝':x=>x.parts.some(y=>y.info.issue==='缺蓝'),'弹体超上限':x=>x.parts.some(y=>equipped(y.m)&&y.info.noPower),'首击部分参与':x=>x.parts.some(y=>y.action==='部分参与'),
    '已用尽':x=>x.parts.some(y=>y.m.empty!=null),'观察不足':x=>x.parts.some(y=>y.outcome==='观察不足'),'命中未知':x=>x.parts.some(y=>y.outcome==='命中未知'),
    '已提示未修正':x=>x.parts.some(y=>y.m.hint!=null&&y.m.fixed==null)
  }
  const rows=all.filter(x=>
    (c.s.pid==null||x.parts.some(y=>y.p.id===c.s.pid))&&(!q||x.m.uid.toLowerCase().includes(q))&&(!c.s.lifeName||x.m.name===c.s.lifeName)&&
    (!c.s.lifeSource||x.m.source===c.s.lifeSource)&&(!c.s.lifePlayer||x.parts.some(y=>y.p.name===c.s.lifePlayer))&&
    (!c.s.lifeRun||runNo(x.run)===c.s.lifeRun)&&(!Object.hasOwn(outcomes,c.s.lifeState)||outcomes[c.s.lifeState](x))
  )
  const patch={uid:null,lifePage:0,lifeCast:0}
  const pick=(key,values,title)=>pageSelect(c,key,values,title,patch)
  const tools=`<div class="bl-strip bl-selects">
    <form class="row" ${c.on(e=>{e.preventDefault();c.set({...patch,lifeQuery:e.currentTarget.elements.q.value.trim()})},'submit')}>
    <input name="q" type="search" class="bl-query" autocomplete="off" aria-label="搜索实例编号" placeholder="输入全部或部分编号" maxlength="60" value="${c.esc(c.s.lifeQuery||'')}">
    <button class="btn small" type="submit">${c.icon('search',15)}查找</button></form>
    ${pick('lifeRun',c.runs.map(runNo),'全部场次')}${pick('lifeName',names,'全部模块')}
    ${pick('lifeSource',distinct(all.map(x=>x.m.source)),'原始来源')}${pick('lifePlayer',distinct(people.map(x=>x.p.name)),'任一持有人')}
    ${pick('lifeState',Object.keys(outcomes),'全部经历')}${c.btn('重置',()=>c.go('life'),'small ghost')}</div>`
  const gifted=rows.filter(x=>x.gift)
  const stats=c.stats([
    ['唯一物品',c.num(rows.length),`${c.num(rows.flatMap(x=>x.parts).length)} 次获得 · 转赠沿用原编号`],
    ['曾经装入',c.num(rows.filter(x=>x.used).length),`${c.num(rows.filter(x=>!x.used).length)} 件始终留包或转手`],
    ['产生过命中',items.some(x=>x.tracked('chains'))||rows.some(x=>x.hit)?c.num(rows.filter(x=>x.hit).length):'—',`${c.num(rows.filter(outcomes['装入未生效']).length)} 件未命中 · 其中 ${rows.filter(outcomes['观察不足']).length} 件观察不足`],
    ['转赠物品',gifted.length,`${gifted.filter(outcomes['受赠后生效']).length} 件由受赠者用出`]
  ])
  const data=[['场次','版本','实例编号','模块','稀有度','原始来源','首位持有人','末位持有人','有效命中者','终局状态','本次持有人','本次来源','获得分钟','决策理由','装入分钟','位置','初装障碍','提示分钟','修正分钟','首次合法施放分钟','命中分钟','卸下分钟','转赠分钟','转赠给','同链施放次数','模块耗蓝','整手费用','法力上限','整手超限分钟','裸弹超限分钟','该手未命中分钟','此件未参与分钟','实际命中分钟数','首击完整度','未参与模块','初始次数','剩余次数','耗尽时刻','观察结果','五分钟观察完整','可核对施放分钟','双手未施放分钟','仅该手未施放分钟','已施放但此件跳过分钟','首次完整施放分钟','首次降级施放分钟','合法首发结果'],
    ...rows.flatMap(x=>x.parts.map(y=>{
      const {p,m,usage,info}=y
      return [x.run.id,x.run.version,m.uid,m.name,m.rarity,x.m.source,x.p.name,x.last.p.name,x.users.map(z=>z.p.name).join('/'),x.state,p.name,m.source,m.t,m.reason,m.equip,m.hand,info.issue,m.hint,m.fixed,m.cast,m.active,m.removed,m.sent,y.run.players[m.giftTo]?.name,y.tracked('chains')||y.hits.length?total(y.hits,'count'):null,info.cost,info.mana,info.budget,usage.over,usage.bare,usage.handIdle,usage.missing,usage.hits,y.action,y.skipped.join('/'),m.uses,m.leftUses,m.empty,y.outcome,equipped(m)?y.enough:null,usage.tested,usage.neither,usage.noCast,usage.skipped,y.firstFull,y.firstPartial,y.onset]
    }))]
  c.exportData(data)
  const chosen=rows.find(x=>x.m.uid===c.s.uid)
  const item=chosen||gifted.find(outcomes['受赠后生效'])||gifted[0]||rows[0]
  const header=sheet+coverage(c,people)+tools+stats
  if(!item)return header+empty('没有匹配的实物，请调整筛选或清空编号。')
  const top=`<div class="between"><div class="bl-strip">${c.mod(item.m.name)} ${uidTag(c,item.m.uid)} ${c.badge(c.esc(item.m.source),'blue')} ${c.badge(c.esc(item.m.rarity),'purple')}</div>
    <div class="row">${c.btn('模块对照',()=>c.go('modules',{mod:item.m.name}),'small')}${c.btn('搭配分析',()=>c.go('combos',{mod:item.m.name}),'small')}</div></div>`
  const list=pageRows(c,rows,'lifePage',['场次 / 版本','模块 / 编号','原始来源','持有人','首个命中','终局去向','详情'],x=>[
    `${runNo(x.run)} · ${c.esc(x.run.version)}`,`${c.mod(x.m.name)}<br>${uidTag(c,x.m.uid)}`,`${c.esc(x.m.source)} · ${moment(x.m.t)}`,
    x.parts.map(y=>c.esc(y.p.name)).join(' → '),x.hit?`${c.esc(x.hit.p.name)} · ${moment(x.hit.m.active)}`:'—',c.badge(x.state,x.hit?'green':''),
    c.btn(x===item?'当前':'追踪',()=>c.go('life',{...c.s,uid:x.m.uid,lifeCast:0}),x===item?'small primary':'small')
  ])
  const blocks=blockerPanel(c,people.filter(x=>item.parts.some(y=>y.id===x.id)),item.m.name,item)
  return header+(c.s.uid&&!chosen?empty('指定编号不在当前范围内，已展示筛选结果中的示例。'):'')+top+lifeStory(c,item)+(blocks?.html||'')+c.card('实物清单',list+`<div class="bl-btm">${sub('筛选任一持有人后，仍保留同件物品的完整流转。CSV 按持有人分行，按编号去重即可还原件数。')}</div>`,exportBtn(c,data,'实物清单'))
}





// Live diagnostics are a second view of the same casts. They never increment
// attempts, kills, effective hits or item-level failure counts.
function blockerPanel(c,seats,name,item=null){
  if(!seats.some(x=>x.live))return null
  const labels=['原因未知','等待回蓝轮询','预算不足未施放','跳过后仍施放','次数用尽','空手或条件未满足']
  const source=[]
  for(const x of seats){
    if(!x.live)continue
    for(const b of x.p.blockers||[]){
      if(item&&!item.parts.some(y=>y.id===x.id&&equipped(y.m)&&y.m.hand===b.hand&&b.t>=y.m.equip&&b.t<=(y.m.removed??y.run.minutes)))continue
      const matched=b.names?.includes(name)
      source.push({x,b,matched,status:labels[b.status]||labels[0],match:matched?'同名被跳过':b.names?.length?'其他模块被跳过':'无模块名'})
    }
  }
  const state=c.s.blockState,hand=c.s.blockHand,scope=c.s.blockScope
  const records=source.filter(y=>(!state||y.status===state)&&(!hand||y.b.hand===hand)&&(!scope||y.match===scope))
    .sort((a,b)=>b.x.run.id-a.x.run.id||a.b.ms-b.b.ms||a.x.p.id-b.x.p.id)
  const data=[['场次','版本','匿名席位','手别','首条时间毫秒','分钟','状态','记录数','首次所需法力','当时法力','跳过模块','参照模块','与参照关系','采集覆盖','实物上下文（未确认归属）'],...records.map(({x,b,status,match})=>[
    x.run.id,x.run.version,x.p.name,b.hand,b.ms,b.t,status,b.count,b.needed,b.mana,b.names?.join(' / '),name,match,x.tracked('casts')?'已采集':'采集不完整',item?.m.uid
  ])]
  const patch={blockPage:0,...(item?{}:{blExport:'blocks'})}
  const filters=`<div class="bl-strip bl-selects">
    ${pageSelect(c,'blockHand',['左手','右手'],'双手记录',patch)}
    ${pageSelect(c,'blockState',labels,'全部施放状态',patch)}
    ${pageSelect(c,'blockScope',['同名被跳过','其他模块被跳过','无模块名'],'所有模块关系',patch)}
    ${hand||state||scope?c.btn('清空施放筛选',()=>c.set({...patch,blockHand:null,blockState:null,blockScope:null}),'small'):''}
  </div>`
  const incomplete=seats.some(x=>!x.tracked('casts')||!Array.isArray(x.p.blockers))
  const totals=labels.map((label,i)=>{
    const same=records.filter(a=>a.status===label)
    if(!same.length)return ''
    return label+' '+c.num(add(same,y=>y.b.count))+(i===1?' 次轮询':' 次')
  }).filter(Boolean)
  const clockLabel=ms=>{
    if(!Number.isFinite(ms))return '—'
    return Math.floor(ms/60000)+'分 '+((ms%60000)/1000).toFixed(3)+'秒'
  }
  const context=item?'仅看该实物装入至卸下期间，同一持有人同手的记录。首尾按分钟取，可能包含换装前后其他实物。':'独立按当前场次和玩家范围筛选，双手均列出。'
  const html=c.card(item?'实机施放 · 同手时间线':'实机施放 · 等待与跳过',`<div class="stack">
    ${sub(context+'参照模块为 '+c.esc(name)+'。同名无法确认是同件实物，未列模块名时只说明这只手的状态。')}
    ${filters}${totals.length?asTags(totals):''}
    ${pageRows(c,records,'blockPage',['玩家 / 场次','首条时间','手别','状态','记录数','所需 / 当时法力','跳过模块','与参照关系','回看'],({x,b,status,match})=>[
      seatLabel(c,x),clockLabel(b.ms),escVal(c,b.hand),c.badge(c.esc(status),b.status===1?'':b.status===3?'blue':'orange'),b.count,
      [b.needed,b.mana].map(v=>v??'—').join(' / '),escVal(c,b.names?.join('、')),c.esc(match),focus(c,x,b.t,'复盘')
    ],source.length?'当前筛选没有对应记录。':'没有采集到对应的逐手状态，无法判断是否有阻碍。',6)}
    ${sub('同一批次相同手别、状态、法力门槛和跳过列表合并，时间与法力都取首条。回蓝轮询不算失败，降级仍计已施放，其余状态用于解释施放记录，不能重复累加。'+(incomplete?'部分记录不完整，缺失状态不计作失败。':''))}
  </div>`,exportBtn(c,data,'实机施放记录'))
  return {html,data}
}

function moduleData(rows){
  return [['场次','版本','玩家','模块','稀有度','来源','候选','金币','获得分钟','装入分钟','手','生效分钟','卸下分钟','结果','实例编号','决策理由','障碍','曝光分钟','修正分钟','首次合法施放分钟','转赠分钟','转赠给','赠送人','耗蓝','整手费用','上限','预算判定','首次命中情况','首击未参与模块','等待分钟','额外等待样本','有完整五分钟记录','五分钟内命中','初始次数','剩余次数','用尽时间','首次可施放','合法首发结果','首发至命中分钟','有机会记录','未能参与记录','未能参与机会数','部分施放记录','首次完整施放','首次降级施放'],
    ...rows.map(({run,p,m,outcome,info,action,wait,enough,quick,skipped,first,onset,extra,trials,skips,missed,partial,firstFull,firstPartial})=>[run.id,run.version,p.name,m.name,m.rarity,m.source,(m.offers||[]).join(' / '),m.cost,m.t,m.equip,m.hand,m.active,m.removed,outcome,m.uid,m.reason,info.issue,m.hint,m.fixed,m.cast,m.sent,run.players[m.giftTo]?.name,run.players[m.giftFrom]?.name,info.cost,info.mana,info.budget,equipped(m)?info.label:'',action,skipped.join(' / '),wait,wait==null?'':wait>1,equipped(m)?enough:null,enough?quick:'',m.uses,m.leftUses,m.empty,first,onset,extra,trials,skips,missed,partial,firstFull,firstPartial])]
}
function diagnostics(c,all,name){
  const player=c.s.waitPlayer,hand=c.s.waitHand
  const modes=['当前模块','全部修饰','全部弹体','全部装入']
  const mode=modes.includes(c.s.waitScope)?c.s.waitScope:modes[0]
  const rows=all.filter(x=>equipped(x.m)&&(!player||x.p.name===player)&&(!hand||x.m.hand===hand)&&
    (mode===modes[0]?x.m.name===name:mode==='全部装入'||x.defs.get(x.m.name)?.type===mode.slice(2)))
  const by=c.s.waitBy==='人'?'人':c.s.waitBy==='手'?'手':'版本'
  const key=x=>[x.run.version,by==='人'?x.p.name:by==='手'?x.m.hand:''].join(' ').trim()
  const group=distinct(rows.map(key)).sort()
  const grouped=group.map(s=>{
    const a=rows.filter(x=>key(x)===s)
    const delay=a.filter(x=>x.wait!=null).map(x=>x.wait)
    const issues=a.filter(x=>x.info.issue==='错位')
    const fixed=issues.filter(x=>x.m.fixed!=null)
    const hinted=issues.filter(x=>x.m.hint!=null)
    const enough=a.filter(x=>x.enough)
    const quick=enough.filter(x=>x.quick)
    const blue=a.filter(x=>x.info.issue==='缺蓝')
    return {s,a,delay,issues,fixed,hinted,enough,quick,blue}
  })
  const result=(a,label)=>a.filter(x=>x.outcome===label).length
  const table=c.table(['版本 / 分组','装入','至下一分钟','2–5′','6–15′','>15′','5′ 内 / 完整窗口','中位','额外等待中位','未中卸下','观察不足','有机会未中','无链证据'],grouped.map(({s,a,delay,enough,quick})=>[
    c.badge(c.esc(s),'purple'),a.length,delay.filter(t=>t<=1).length,delay.filter(t=>t>1&&t<=5).length,delay.filter(t=>t>5&&t<=15).length,
    delay.filter(t=>t>15).length,`${quick.length} / ${enough.length} · ${share(c,quick.length,enough.length)}`,mid(delay),mid(delay.filter(t=>t>1)),
    result(a,'未命中即卸下'),result(a,'观察不足'),result(a,'有机会未命中'),result(a,'命中未知')
  ]))
  const issues=c.table(['版本 / 分组','初装错位','曝光提示','完成修正','装入 → 修正','曝光 → 修正','修正后施放','修正后命中','缺蓝','其中弹体超限','首击部分参与'],grouped.map(({s,a,issues,fixed,hinted,blue})=>[
    c.badge(c.esc(s),'purple'),`${issues.length} · ${share(c,issues.length,a.length)}`,`${hinted.length} / ${issues.length}`,`${fixed.length} / ${issues.length}`,
    mid(fixed.map(({m})=>m.fixed-m.equip)),mid(fixed.filter(({m})=>m.hint!=null&&m.fixed>=m.hint).map(({m})=>m.fixed-m.hint)),
    `${fixed.filter(({m})=>m.cast!=null&&m.cast>=m.fixed).length} / ${fixed.length}`,`${fixed.filter(({m})=>active(m)&&m.active>=m.fixed).length} / ${fixed.length}`,
    blue.length,blue.filter(x=>x.info.noPower).length,a.filter(x=>x.action==='部分参与').length
  ]))
  const flagged=rows.filter(x=>x.info.noPower||x.info.over||x.info.issue||x.action==='部分参与')
  const flags=['弹体超上限','修饰错位','法力不足','整手超预算','首击部分参与']
  const flag=c.s.blFlag
  const filtered=flag?flagged.filter(x=>flag==='首击部分参与'?x.action==='部分参与':x.info.label===flag):flagged
  const sort=x=>(x.info.noPower?10000:0)+(x.m.active??x.m.removed??x.run.minutes)-x.m.equip
  filtered.sort((a,b)=>sort(b)-sort(a))
  const patch={blExport:'wait',blFlag:null,blFlagPage:0}
  const data=moduleData(rows)
  const title=mode==='当前模块'?c.esc(name):mode
  const html=c.card('从装入到有效命中',`<div class="stack">
    <div class="between"><div class="row bl-selects">${pageSelect(c,'waitPlayer',distinct(all.map(x=>x.p.name)),'所有玩家',patch)}${pageSelect(c,'waitHand',['左手','右手'],'双手',patch)}
      ${c.tabs('waitBy',[['版本','版本'],['人','按玩家'],['手','按手']],'版本')}</div>${sub(title+' · '+rows.length+' 次装入')}</div>
    ${table}${sub('首击按记录分钟减装入分钟。至下一分钟含同分钟。额外等待中位仅计超过 1 分钟才命中的记录。5 分钟内命中只比较装入后有完整 5 分钟记录的样本，含提前卸下。无命中按无链证据、已卸下、观察不足和有机会未中分别计数。')}
    <b>按首次合法施放拆分</b>
    ${c.table(['版本 / 分组','首发命中','额外等待','首发至命中中位（>0）','命中前卸下','观察不足','无出手','未能施放','已放未中','未知'],grouped.map(({s,a})=>{
      const n=k=>a.filter(x=>x.onset===k).length
      return [c.esc(s),n('首发命中'),n('额外等待'),mid(a.filter(x=>x.extra>0).map(x=>x.extra)),n('命中前卸下'),n('观察不足'),n('无出手'),n('未能施放'),n('已放未中'),n('命中未知')+n('尝试未知')]
    }))}
    ${sub('逐件按实际参与合法施放的首分钟归类，单独看首发后仍需等待多久。无出手指全程没有战斗出手机会，未能施放指有出手机会但该件从未参与。缺少实物级尝试或命中证据时归入未知。')}
    <b>错位、缺蓝与部分施放</b>${issues}${sub('已记录错位和缺蓝以装入数为分母。弹体超限比较自身耗蓝与装入时法力上限；整手超限仍可能部分施放。首击部分参与表示命中链未覆盖当手全部模块，不推断具体原因。')}
    <div class="between"><div class="row"><b>复查装配</b>${pageSelect(c,'blFlag',flags,'全部障碍和部分命中',{blFlagPage:0,blExport:'flags'})}</div>${exportBtn(c,moduleData(filtered),'装配复查')}</div>
    ${pageRows(c,filtered,'blFlagPage',['玩家 / 场次','模块 / 装入','装配判定','模块 / 整手 / 上限','首次命中','当前结果','回看'],x=>[
      seatLabel(c,x),`${instance(c,x.m.uid,c.esc(x.m.name))} ${moment(x.m.equip)}`,c.badge(x.info.label,x.info.noPower?'red':'orange'),
      [x.info.cost,x.info.mana,x.info.budget].map(y=>y??'—').join(' / '),moment(x.m.active)+sub(x.action),x.outcome,focus(c,x,x.m.equip,'看装入')
    ],'当前范围没有可复查的装配记录。',5)}
    ${attemptRows(c,rows,'modules')}
  </div>`,`<div class="row bl-selects">${modPick(c,modes,mode,patch,'','waitScope','waitScope')}${exportBtn(c,data,'装入诊断')}</div>`)
  return {html,data,flags:moduleData(filtered)}
}
export function modules(c){
  const all=seats(c)
  if(!all.length)return coverage(c,all)+nonempty(c)
  const list=itemsOf(all).map(inspect)
  const names=distinct([...list.map(x=>x.m.name),...c.mods.map(m=>m.name)])
  if(!names.length)return coverage(c,all)+nonempty(c,'当前没有已采集模块。')
  const name=selectedMod(c,names,list.some(x=>x.m.name==='主角光环')?'主角光环':names[0])
  const def=all[0].defs.get(name)||{type:'类型未知',rarity:'稀有度未知'}
  const data=list.filter(x=>x.m.name===name)
  const used=data.filter(x=>equipped(x.m)),worked=used.filter(x=>active(x.m))
  const known=used.filter(x=>x.tracked('chains'))
  const enough=used.filter(x=>x.enough)
  const items=lineages(data)
  const recorded=worked.map(x=>x.wait)
  const offers=list.filter(({m})=>m.offers?.includes(name)&&m.source==='Boss')
  const kept=data.filter(x=>retained(x.m))
  const heading=`<div class="between"><div class="bl-strip">${c.mod(name)}${c.badge(c.esc(def.rarity),def.rarity==='传说'?'gold':'blue')}${sub(c.esc(def.type)+' · 耗蓝 '+(def.cost??'—')+(def.uses!=null?' · 初始 '+def.uses+' 次':''))}</div>
     <div class="row bl-selects">${modPick(c,names,name,{modulePage:0,source:'全部',outcome:'全部',waitScope:'当前模块',blFlag:null,blExport:'history'})}${c.btn('实物追踪',()=>c.go('life',{lifeName:name,rid:c.s.rid,pid:c.s.pid}),'small')}${c.btn('构筑路径',()=>c.go('builds',{mod:name,rid:c.s.rid,pid:c.s.pid}),'small')}${c.btn('搭配分析',()=>c.go('combos',{mod:name,rid:c.s.rid,pid:c.s.pid}),'small')}</div></div>`
  const stats=c.stats([
    ['唯一物品',items.length,`${data.length} 次获得 · ${distinct(data.map(x=>x.id)).length} 人局`],
    ['装入率',share(c,used.length,data.length),`${used.length} / ${data.length} 次获得后装入`],
    ['五分钟内命中率',share(c,enough.filter(x=>x.quick).length,enough.length),`${enough.filter(x=>x.quick).length} / ${enough.length} 次完整观察`],
    ['装入到生效',mid(recorded),`中位等待 · ${recorded.length} 次有效命中记录`]
  ])
  const sources=distinct(data.map(x=>x.m.source))
  const funnels=[['获得',data],['曾装入',used],['曾生效',worked],['结束时仍装备',kept]]
  const funnel=c.card('模块使用情况',data.length?
    `<div class="stack">${c.bars(funnels.filter(([k])=>k!=='曾生效'||known.length||worked.length).map(([label,rows],i)=>[label,rows.length,colorAt(i),`${rows.length} · ${share(c,rows.length,data.length)}`]))}
     ${sub('按持有次数计。仍装备的实例也可能从未生效。')}
     <div class="inset"><div class="between"><strong>首领候选选择</strong>${c.badge(offers.length?`${offers.filter(x=>x.m.name===name).length} / ${offers.length}`:'无候选记录','blue')}</div>
     <div class="bl-btm">${sub('仅按已记录的奖励候选计机会，扭蛋直接获得不计。')}</div></div></div>`:empty('本次筛选没有该模块的获得记录。'+(offers.length?`曾出现于 ${offers.length} 次首领候选。`:'')))
  const column=c.card('按来源拆解',c.table(['来源','获得','装入','生效','留用'],sources.map(source=>{
    const part=data.filter(x=>x.m.source===source)
    return [c.esc(source),part.length,part.filter(x=>equipped(x.m)).length,part.some(x=>x.tracked('chains')||active(x.m))?part.filter(x=>active(x.m)).length:'—',part.filter(x=>retained(x.m)).length]
  }))+`<div class="bl-btm">${sub(`${items.filter(x=>x.gift).length} 件转赠，${items.filter(x=>x.parts.some(y=>y.m.giftFrom!=null&&active(y.m))).length} 件有受赠者命中记录。留用按已装入且未卸下计。`)}</div>`)
  const diag=diagnostics(c,list,name)
  const blocks=blockerPanel(c,all,name)
  const filter=data.filter(x=>(!c.s.source||c.s.source==='全部'||x.m.source===c.s.source)&&(!c.s.outcome||c.s.outcome==='全部'||x.outcome===c.s.outcome))
  const timeLink=(x,t)=>t==null?'—':`<button type="button" class="bl-action bl-right" ${c.on(()=>c.jump(x.run.id,x.p.id,t))}>${t}′</button>`
  const trace=moduleData(filter)
  const histPick=(key,values,label)=>modPick(c,['全部',...values],c.s[key]||'全部',{modulePage:0,blExport:'history'},'',key,key).replace('>全部</option>','>'+label+'</option>')
  const history=c.card(c.esc(name)+' · 实例履历',pageRows(c,filter,'modulePage',['玩家 / 场次','来源','获得','装入','提示 / 修正','合法施放','生效','卸下','结果','剩余 / 初始','实物追踪','回看'],x=>{
    const {m}=x
    return [seatLabel(c,x),c.esc(m.source)+(m.cost?sub(m.cost+' 金币'):''),timeLink(x,m.t),timeLink(x,m.equip),`${timeLink(x,m.hint)} / ${timeLink(x,m.fixed)}${sub(equipped(m)?x.info.label:'')}`,timeLink(x,m.cast),timeLink(x,m.active),timeLink(x,m.removed),c.badge(x.outcome,active(m)?'green':equipped(m)?'orange':''),charge(x),instance(c,m.uid,uidTag(c,m.uid)),jump(c,x,m.equip??m.t,c.esc(m.hand||'获得'))]
  },'没有匹配当前来源和结果的实例。',6)+`<div class="bl-btm">${sub(`共 ${filter.length} 次获得 · ${ids(filter).length} 件实物。点时间回看，点编号追踪流转。`)}</div>`,
    `<div class="row bl-selects">${histPick('source',sources,'全部来源')}${histPick('outcome',distinct(data.map(x=>x.outcome)),'全部结果')}${exportBtn(c,trace,'实例履历')}</div>`)
  const ranking=c.mods.filter(m=>!c.s.grade||c.s.grade==='所有稀有度'||m.rarity===c.s.grade).map(m=>{
    const items=list.filter(x=>x.m.name===m.name)
    const put=items.filter(x=>equipped(x.m)),ok=put.filter(x=>active(x.m)),complete=put.filter(x=>x.enough)
    return {...m,unique:ids(items).length,got:items.length,put:put.length,active:ok.length,miss:put.filter(x=>x.outcome==='有机会未命中').length,keep:items.filter(x=>retained(x.m)).length,quick:complete.filter(x=>x.quick).length,total:complete.length,waits:ok.map(x=>x.wait)}
  })
  ranking.sort((a,b)=>(b[c.s.rankMod||'got']-a[c.s.rankMod||'got'])||b.got-a.got)
  const rankData=[['模块','稀有度','实物','获得','装入','已记录命中','留用','有机会未中','五分钟命中','完整窗口','等待分钟中位'],...ranking.map(r=>[r.name,r.rarity,r.unique,r.got,r.put,r.active,r.keep,r.miss,r.quick,r.total,median(r.waits)])]
  const summary=c.card('全模块对照',pageRows(c,ranking,'rankPage',['模块','稀有度','实物','获得','装入','有命中记录','留用','有机会未中','5′ 内 / 完整窗口','等待中位'],r=>[
    labelLink(c,r.name,()=>c.go('modules',{mod:r.name,rid:c.s.rid,pid:c.s.pid})),c.esc(r.rarity),r.unique,r.got,r.put,r.active,r.keep,r.miss,`${r.quick} / ${r.total}`,mid(r.waits)
  ],'暂无此稀有度的模块。'),`<div class="row bl-selects">${modPick(c,['所有稀有度',...distinct(c.mods.map(m=>m.rarity))],c.s.grade||'所有稀有度',{rankPage:0,blExport:'rank'},'','grade','grade')}${c.sel('rankMod',[['unique','按实物件数'],['got','按获得数'],['active','按生效数'],['keep','按留用数'],['miss','按有机会未中数']],'got')}${exportBtn(c,rankData,'全模块对照')}</div>`)
  const axes={wait:['装入诊断',diag.data],flags:['装配复查',diag.flags],history:['实例履历',trace],rank:['全模块对照',rankData]}
  if(blocks)axes.blocks=['实机施放记录',blocks.data]
  const key=Object.hasOwn(axes,c.s.blExport)?c.s.blExport:c.s.waitScope||c.s.waitPlayer||c.s.waitHand?'wait':'history'
  const [label,result]=axes[key]
  c.exportData(result)
  const source=`<div class="between">${sub('顶栏 CSV · '+label+' · '+(result.length-1)+' 行。各面板也可单独导出。')}${c.sel('blExport',Object.entries(axes).map(([k,[name]])=>[k,'导出 '+name]),key)}</div>`
  return sheet+coverage(c,all)+heading+source+stats+`<div class="grid2">${funnel}${column}</div>`+diag.html+(blocks?.html||'')+history+summary
}

// Ownership, simultaneous placement and actual casts use different evidence.
// The chain logged at t+1 resolves using the hands at t. Match both UIDs.
function pairsIn(all,scope,mods) {
  const groups=new Map(),singles=new Map()
  const type=new Map(mods.map(m=>[m.name,m.type]))
  const pairKey=(a,b)=>a<b?a+'|'+b:b+'|'+a
  const split=scope==='split'
  for(const x of all){
    const seen=new Map()
    const loot=new Map(x.p.loot.map(m=>[m.uid,m]))
    const hits=new Map(),attempts=new Map()
    for(const a of x.p.attempts||[]){
      if(!attempts.has(a.t))attempts.set(a.t,[])
      attempts.get(a.t).push(a)
    }
    for(const h of x.p.chains||[]){
      if(!hits.has(h.t))hits.set(h.t,[])
      hits.get(h.t).push(h)
    }
    for(const s of minuteRows(x.p)){
      if(s.observed===false)continue
      const save=(a,b,ua,ub,where)=>{
        if(a===b)return
        const key=pairKey(a,b)
        if(!seen.has(key)){
          if(!groups.has(key))groups.set(key,{a,b,rows:[],confirmed:[]})
          const r={...x,s,a,b,ua,ub,where,casts:[],held:0,ready:null,direction:null,budget:null,affordable:null,last:-1}
          groups.get(key).rows.push(r)
          seen.set(key,r)
        }
        const r=seen.get(key)
        if(s.t!==r.last&&s.t<x.run.minutes){
          r.held++
          r.last=s.t
        }
        if(r.ready==null&&[ua,ub].every(id=>loot.get(id)?.active!=null&&loot.get(id).active<=s.t))r.ready=s.t
        if(split)return
        const valid=!(type.get(a)==='弹体'&&type.get(b)==='修饰')
        if(valid&&r.direction==null)r.direction=s.t
        const budget=s[which(where)+'Budget']??[ua,ub].map(id=>loot.get(id)).find(m=>m?.equip===s.t)?.budget
        const aCost=x.defs.get(a)?.cost,bCost=x.defs.get(b)?.cost
        if([budget,aCost,bCost].every(Number.isFinite)){
          r.budget=true
          if(valid&&aCost+bCost<=budget)r.affordable??=s.t
        }
        for(const u of attempts.get(s.t+1)||[]){
          if(u.hand!==where||!u.count||!u.uids.includes(ua)||!u.uids.includes(ub))continue
          if(u.reason==='完整')r.firstFull??=u.t
          if(u.reason==='降级')r.firstPartial??=u.t
          r.firstCast??=u.t
        }
        for(const h of hits.get(s.t+1)||[]){
          if(where!==h.hand||!ua||!ub||!h.uids.includes(ua)||!h.uids.includes(ub)||r.casts.some(y=>y.h===h))continue
          r.casts.push({h,a,b,ua,ub,valid})
        }
      }
      for(const mod of [...s.left,...s.right]){
        if(!singles.has(mod))singles.set(mod,new Set())
        singles.get(mod).add(x.id)
      }
      if(split){
        s.left.forEach((left,i)=>s.right.forEach((right,j)=>save(left,right,s.leftIds[i],s.rightIds[j],'左 → 右')))
      }else{
        for(const [hand,uids,where] of [[s.left,s.leftIds,'左手'],[s.right,s.rightIds,'右手']]){
          for(let i=0;i<hand.length;i++)for(let j=i+1;j<hand.length;j++){
            if(scope==='neighbor'&&j>i+1)break
            save(hand[i],hand[j],uids[i],uids[j],where)
          }
        }
      }
    }
  }
  for(const g of groups.values())g.confirmed=g.rows.filter(x=>x.casts.length)
  const combos=[...groups.values()].sort((u,v)=>v.rows.length-u.rows.length)
  const pair=(a,b)=>groups.get(pairKey(a,b))?.rows||[]
  const confirmed=(a,b)=>groups.get(pairKey(a,b))?.confirmed||[]
  return {singles,combos,pair,confirmed}
}
function matrix(c,names,pair,main,other,set) {
  const n=names.length
  const largest=Math.max(1,...names.flatMap(x=>names.map(y=>pair(x,y).length)))
  const merged=names.map((x,i)=>`<div class="bl-mname" title="${c.esc(x)}">${c.esc(x)}</div>`+names.map((y,j)=>{
    if(i===j)return '<span class="bl-tile muted">–</span>'
    const qty=pair(x,y).length
    const picked=(x===main&&y===other)||(y===main&&x===other)
    const text=`${x} × ${y} · ${qty} 人局`
    return `<button type="button" aria-pressed="${picked}" aria-label="${c.esc(text)}" title="${c.esc(text)}" class="bl-tile" style="--heat:${qty?(8+56*Math.sqrt(qty/largest)).toFixed(1):0}%" ${c.on(()=>set(x,y))}>${qty||'·'}</button>`
  }).join('')).join('')
  return `<style>
    .bl-heat{display:grid;gap:4px;grid-template-columns:minmax(80px,1.7fr) repeat(${n},minmax(32px,1fr));align-items:stretch;font-variant-numeric:tabular-nums}
    .bl-heat .bl-tile{display:grid;place-items:center;min-height:37px;border:none;border-radius:5px;font-size:13px;padding:0}
    .bl-heat button.bl-tile{font:inherit;background:color-mix(in srgb,var(--accent) var(--heat),var(--soft));color:var(--ink);cursor:pointer}
    .bl-heat .bl-tile:is(:hover,[aria-pressed=true]){outline:2px solid var(--ink);outline-offset:-2px;font-weight:700}
    .bl-mname,.bl-mcol{display:flex;align-items:center;font-size:12px;color:var(--muted);line-height:1.2;justify-content:center}
    .bl-mname{justify-content:flex-end;padding-right:5px;text-align:right}
    .bl-mcol{text-align:center;align-items:end;padding-bottom:5px}
    @container(max-width:480px){.bl-heat{gap:3px;grid-template-columns:68px repeat(${n},minmax(0,1fr))}.bl-heat button.bl-tile{font-size:12px}.bl-mcol{writing-mode:vertical-rl;align-items:center;justify-content:end;justify-self:center;padding-bottom:3px}}
    @media(pointer:coarse){.bl-heat .bl-tile{min-height:43px}}
  </style><div class="bl-wrap"><div class="bl-heat"><div></div>${names.map(x=>`<div class="bl-mcol">${c.esc(x)}</div>`).join('')}${merged}</div></div>
    <div class="bl-btm">${sub('颜色越深，所选口径的人局越多。点号代表 0，点击方格查看具体顺序。')}</div>`
}

// Center the selected module. Keep the strongest partners visible and reserve a slot for a manual pick.
function partnerGraph(c,mods,pair,count,main,other,set){
  const ranks=mods.filter(name=>name!==main).map(name=>({name,n:pair(main,name).length}))
    .sort((a,b)=>b.n-a.n||a.name.localeCompare(b.name,'zh-CN'))
  const linked=ranks.filter(x=>x.n>0)
  const shown=linked.slice(0,8)
  if(!shown.some(x=>x.name===other)){
    if(shown.length===8)shown.pop()
    shown.push(ranks.find(x=>x.name===other))
  }
  // A fixed eight-position ring keeps the shortest labels and the widest ones equally selectable.
  const slots=[[50,13],[85,13],[85,50],[85,87],[50,87],[15,87],[15,50],[15,13]]
  const layouts=[[],[0],[0,4],[0,3,5],[0,2,4,6],[0,2,3,5,6],[7,1,2,3,5,6],[0,1,2,3,5,6,7],[0,1,2,3,4,5,6,7]]
  const high=shown[0]?.n||1
  const points=shown.map((m,i)=>{
    const [x,y]=slots[layouts[shown.length][i]]
    return {...m,x,y,picked:m.name===other}
  })
  const lines=points.filter(p=>p.n).map(({n,x,y,picked})=>
    `<line x1="50%" x2="${x}%" y1="50%" y2="${y}%" stroke="${picked?'var(--accent)':'var(--blue)'}" stroke-opacity="${picked ? .8 : .33}" stroke-width="${1+7*n/high}" />`).join('')
  const nodes=points.map(({name,n,x,y,picked})=>
    `<button class="bl-sat" type="button" aria-pressed="${picked}" style="left:${x}%;top:${y}%" ${c.on(()=>set(main,name))} aria-label="${c.esc(main)} × ${c.esc(name)} · ${n} 人局">${c.mod(name)}<span>${n} 人局</span></button>`).join('')
  const summary=linked.length ? `${linked.length} 种搭配 · 线越粗，人局越多` : '此范围内未记录到配对'
  return `<style>
    .bl-net{position:relative;height:288px}
    .bl-net>svg{width:100%;height:100%;pointer-events:none}
    .bl-sat,.bl-hub{position:absolute;display:grid;place-items:center;align-content:center;gap:3px;width:min(30%,132px);height:62px;transform:translate(-50%,-50%);font-size:13px;border:1px solid var(--line);background:var(--panel);box-shadow:0 2px 5px #1b253509;border-radius:12px;line-height:1.4}
    .bl-sat>span:last-child,.bl-hub>span:last-child{font-size:12px;font-variant-numeric:tabular-nums;color:var(--muted)}
    .bl-sat:is(:hover,[aria-pressed=true]){border-color:var(--accent);background:color-mix(in srgb,var(--accent) 8%,var(--panel))}
    .bl-sat[aria-pressed=true]{box-shadow:0 0 0 1px var(--accent)}
    .bl-hub{top:50%;left:50%;height:68px;color:var(--panel);background:var(--ink);border-color:var(--ink)}
    .bl-hub>span:last-child{color:#dedfe6}.bl-hub:hover{box-shadow:0 0 0 2px var(--accent)}
    @container(max-width:400px){.bl-net .tile{display:none}.bl-hub,.bl-sat{font-size:12px;height:56px;border-radius:9px}}
  </style><div class="bl-wrap"><div class="bl-net" role="group" aria-label="${c.esc(main)}的搭配关系">
    <svg width="100%" height="100%" aria-hidden="true">${lines}</svg>
    <button class="bl-hub" type="button" aria-label="查看${c.esc(main)}档案，曾装入 ${count(main)} 人局" ${c.on(()=>c.go('modules',{mod:main}))}>${c.mod(main)}<span>${count(main)} 人局</span></button>${nodes}
  </div></div><div class="between bl-btm">${sub(summary)}${c.btn(`以${c.esc(other)}为中心`,()=>set(other,main),'small')}</div>
  <div class="bl-btm">${sub('中心计装入人局。外围最多展示 8 项，按当前口径优先显示高频搭配与所选模块。')}</div>`
}



function pairCSV(mode,rows,split,directional){
  return [['范围','场次','版本','玩家','首次共现分钟','位置','前项','后项','左手','右手','终局候选','首次前项编号','首次后项编号','共现分钟数','共现时均已生效分钟','方向正确分钟','首次同次分钟','同次分钟数','同链施放数','所选组合的整链伤害（跨组合勿加总）','其中团队增量','首次方向与双卡费用可用','结算号','主观玩法','命中可判定','首次同时施放','首次整手施放','首次降级施放'],
    ...rows.map(x=>{
      const visible=!split&&x.tracked('chains')
      return [mode,x.run.id,x.run.version,x.p.name,x.s.t,x.where,x.a,x.b,x.s.left.join(' → '),x.s.right.join(' → '),styleLabel(x.p),x.ua,x.ub,x.held,x.ready,
        directional?x.direction:null,x.casts[0]?.h.t,visible?distinct(x.casts.map(y=>y.h.t)).length:null,...['count','damage','bonus'].map(k=>visible?total(x.casts.map(y=>y.h),k):null),directional?x.affordable:null,x.casts.map(y=>stamp(x,y.h)).join(' / '),x.p.selfBuild,visible,x.firstCast,x.firstFull,x.firstPartial]
    })]
}
function chainCSV(rows){
  const seen=new Map()
  for(const {x,h} of rows)seen.set(stamp(x,h),[stamp(x,h),x.run.id,x.run.version,x.p.name,h.t,h.hand,h.names.join(' → '),h.uids.join(' → '),h.count,h.damage,h.bonus])
  return [['唯一结算号','场次','版本','玩家','分钟','手别','完整命中链','实物编号顺序','施放数','整链有效伤害','其中团队增量'],...seen.values()]
}

export function combos(c) {
  const rows=seats(c)
  if(!rows.length)return coverage(c,rows)+nonempty(c)
  const recorded=rows.some(x=>x.tracked('chains'))
  const scope=c.s.scope||'same',split=scope==='split',byCast=recorded&&!split&&c.s.pairMetric==='hits'
  const {singles,combos:groups,pair,confirmed}=pairsIn(rows,scope,c.mods)
  const count=m=>singles.get(m)?.size||0
  const mods=distinct([...singles.keys(),...c.mods.map(m=>m.name)])
  const lead=groups[0]
  const primary=lead&&(count(lead.b)>count(lead.a)?lead.b:lead.a)
  const main=selectedMod(c,mods,primary)
  const first=groups.find(g=>g.a===main||g.b===main)
  const fallback=first?(first.a===main?first.b:first.a):mods.find(m=>m!==main)
  const other=mods.includes(c.s.other)&&c.s.other!==main?c.s.other:fallback
  if(!other)return coverage(c,rows)+nonempty(c,'缺少可配对的模块。')
  const match=pair(main,other)
  const usage=[...singles.keys()].sort((a,b)=>count(b)-count(a))
  const names=usage.filter(x=>x!==main&&x!==other).slice(0,5)
  names.push(main,other)
  names.sort((a,b)=>count(b)-count(a)||a.localeCompare(b,'zh-CN'))
  const reset={pairPage:0,hitPage:0,pairOutcome:''}
  const set=(mod,partner)=>c.set({...reset,mod,other:partner})
  const controls=`<div class="between"><div class="row bl-selects">
    ${modPick(c,mods,main,{other:null,...reset})}
    <span class="muted">×</span>
    ${modPick(c,mods.filter(x=>x!==main),other,reset,'','other','搭配模块')}</div>
    ${c.tabs('scope',[['same','同手'],['neighbor','同手相邻'],['split','分居双手']],'same')}</div>`
  const mode=split?'分居双手':scope==='neighbor'?'同手相邻':'同手'
  const threshold=[1,5,10,15,30].includes(c.s.chainWindow)?c.s.chainWindow:15
  const seen=rows.filter(x=>[main,other].every(m=>x.p.loot.some(l=>l.name===m||l.offers?.includes(m))))
  const have=rows.filter(x=>[main,other].every(m=>x.p.loot.some(l=>l.name===m)))
  const own=have.filter(x=>{
    const a=x.p.loot.filter(l=>l.name===main)
    const b=x.p.loot.filter(l=>l.name===other)
    return a.some(u=>b.some(v=>Math.max(u.t,v.t)<Math.min(u.sent??Infinity,v.sent??Infinity)))
  })
  const together=rows.filter(x=>singles.get(main)?.has(x.id)&&singles.get(other)?.has(x.id))
  const matched=confirmed(main,other)
  const hits=matched.flatMap(x=>x.casts.map(y=>({...y,x})))
  const activeSeats=match.filter(x=>x.ready!=null)
  const firstActive=activeSeats.filter(x=>x.s.t===x.ready)
  const ordered=match.filter(x=>x.direction!=null)
  const directional=!split&&[main,other].map(n=>rows[0].defs.get(n)?.type).sort().join(',')==='修饰,弹体'
  const stats=c.stats([
    ['出现过的组合',`${groups.length} 组`,`${mode} · ${rows.length} 人局`],
    ['所选组合共现',`${match.length} 人局`,`${distinct(match.map(x=>x.p.id)).length} 席 · ${distinct(match.map(x=>x.run.id)).length} 场`],
    ['快照中均已生效',recorded?`${activeSeats.length} 人局`:'—',recorded?`首次 ${firstActive.length} · 后续 ${activeSeats.length-firstActive.length}`:'命中证据不足'],
    split?['首次共现中位',mid(match.map(x=>x.s.t)),'跨手只比较独立生效']:['同次有效命中',recorded?`${matched.length} 人局` :'—',recorded?`共现中占 ${c.pct(matched.length,match.length)} · ${c.num(total(hits.map(y=>y.h),'count'))} 次施放`:'未记录完整链']
  ])
  const graph=c.s.pairView==='graph'
  const measure=byCast?confirmed:pair
  const mat=c.card(graph?'模块关系图':byCast?'命中矩阵':'共现矩阵',
    graph?partnerGraph(c,mods,measure,count,main,other,set):matrix(c,names,measure,main,other,set),
    `<div class="row">${split||!recorded?'':c.tabs('pairMetric',[['placed','共现'],['hits' ,'同次命中']],'placed')}${c.tabs('pairView',[['matrix','矩阵'],['graph','关系图']],'matrix')}</div>`)
  const bars=[['均见到过',seen.length],['均获得过',have.length],['同时持有',own.length],['均装过',together.length],[mode,match.length]]
  if(directional)bars.push(['方向正确',ordered.length])
  if(directional&&match.some(x=>x.budget))bars.push(['顺序与双卡预算可用',match.filter(x=>x.affordable!=null).length])
  if(!split&&match.some(x=>x.p.attempts?.length)){
    bars.push(['两件共同施放',match.filter(x=>x.firstCast!=null).length])
    if(match.some(x=>!x.live)){
      bars.push(['含整手施放',match.filter(x=>x.firstFull!=null).length],['含降级施放',match.filter(x=>x.firstPartial!=null).length])
    }
  }
  if(recorded){
    bars.push(split?['双方已生效',activeSeats.length]:['同次命中',matched.length])
    if(!split)bars.push(['同次命中 ≥ '+threshold+' 分',matched.filter(x=>distinct(x.casts.map(y=>y.h.t)).length>=threshold).length])
  }
  const details=c.card('组合观察',`<div class="stack"><div class="bl-picks">${[main,other].map(m=>labelLink(c,m,()=>c.go('modules',{mod:m}))).join('<span class="muted"> × </span>')}</div>
    ${ratios(c,bars,seen.length)}
    ${sub('各行独立按人局去重，分母为均见过两件（含首领奖励候选）。整手与降级可在同一人局发生。'+(directional?'方向正确只要求修饰在弹体之前。双卡预算只检查两件费用与手上限，整链可能含其他模块。':split?'左手与右手分别结算。':'同类模块不判定方向。'))}
    ${match.length?`<div class="inset"><strong>首次共现排列 · 中位 ${mid(match.map(x=>x.s.t))}</strong><div class="bl-btm">${counter(match.map(x=>x.a)).map(([a,n])=>`<div class="between" style="padding:4px 0"><span>${c.esc(a)} → ${c.esc(a===main?other:main)}</span><b>${n} 人局</b></div>`).join('')}</div>${sub(split?'箭头从左手指向右手。':'箭头表示同手的排列先后。')}</div>`:empty(`这两个模块未${mode}出现。可切换观察范围或选择其他搭配。`)}
    </div>`)
  const slotFilters={'首次均生效':x=>x.ready===x.s.t,'后续均生效':x=>x.ready!=null&&x.ready!==x.s.t,'快照未齐':x=>x.ready==null}
  if(!split&&recorded)Object.assign(slotFilters,{'有同次命中':x=>x.casts.length,'无同次命中':x=>x.tracked('chains')&&!x.casts.length})
  if(!split&&match.some(x=>!x.live&&x.p.attempts?.length))Object.assign(slotFilters,{'有整手施放':x=>x.firstFull!=null,'有降级施放':x=>x.firstPartial!=null})
  const observed=Object.hasOwn(slotFilters,c.s.pairOutcome)?match.filter(slotFilters[c.s.pairOutcome]):match
  const shown=observed.flatMap(x=>x.casts.map(y=>({...y,x})))
  const panel=pairCSV(mode,observed,split,directional)
  const history=c.card('从首次共现到实际生效',pageRows(c,observed,'pairPage',['玩家 / 场次','首次共现','当时顺序 / 实例','共现时长','均已生效',...(split?[]:['首次整手 / 降级施放','首次同次','命中分钟']),'最终玩法','回看'],x=>[
    seatLabel(c,x),`${moment(x.s.t)} · ${c.esc(x.s.zone)}`,`<div class="row">${instance(c,x.ua,c.esc(x.a))} → ${instance(c,x.ub,c.esc(x.b))}</div>${sub(x.where)}`,
    minutes(x.held),moment(x.ready),...(split?[]:[moment(x.firstFull)+' / '+moment(x.firstPartial),moment(x.casts[0]?.h.t),x.tracked('chains')?distinct(x.casts.map(y=>y.h.t)).length:'—']),c.esc(styleLabel(x.p)),focus(c,x,x.s.t,'看手序')
  ],'没有符合条件的共现记录。',6)+`<div class="bl-btm">${sub('点模块看当时的实物。均已生效要求同一分钟快照上的两件实物都已有命中记录。共现时长按上手分钟累计，同一分钟只计一次。'+(!split&&matched.some(x=>x.ready==null)?`另有 ${matched.filter(x=>x.ready==null).length} 人局同次命中后立即换装，快照未捕捉到双生效。`:''))}</div>`,
    `<div class="row bl-selects">${sub(`${observed.length} 人局`)}${pageSelect(c,'pairOutcome',Object.keys(slotFilters),'全部共现',{pairPage:0,hitPage:0})}${exportBtn(c,panel,'当前组合')}</div>`)
  const chains=split||!recorded?'':c.card('同次命中证据',`<div class="stack">
    ${asTags([`首次同次中位 ${mid(observed.filter(x=>x.casts.length).map(x=>x.casts[0].h.t))}`,`命中分钟中位 ${mid(observed.filter(x=>x.casts.length).map(x=>distinct(x.casts.map(y=>y.h.t)).length))}`,
      `整链有效伤害 ${c.num(total(shown.map(y=>y.h),'damage'))}`,`其中团队增量 ${c.num(total(shown.map(y=>y.h),'bonus'))}`])}
    ${pageRows(c,shown,'hitPage',['玩家 / 场次','命中分钟','生效手序 / 实例','施放','整链伤害','团队增量','回看'],({x,h})=>[
      seatLabel(c,x),`${moment(h.t)} · ${h.hand}`,chainLink(c,h),c.num(h.count),c.num(h.damage),c.num(h.bonus),focus(c,x,h.t,'看命中')
    ],'当前手序下没有同次生效证据。',5)}
    ${sub('每分钟每手汇总，按上一分钟末手牌的两个编号核对。仅证明参与同一次结算。团队增量已计入整链，缺少移除单卡的对照，无法分离这对模块的净增伤。跨组合相加会重复。')}
  </div>`,exportBtn(c,chainCSV(shown.map(({x,h})=>({x,h}))), '所选命中链'))
  if(byCast)groups.sort((a,b)=>b.confirmed.length-a.confirmed.length)
  const ranking=c.card('组合清单',pageRows(c,groups,'pairsPage',['组合','共现',...(split?[]:['同次命中','命中 / 共现']),'涉及玩家','首次共现中位','最终玩法数','详情'],g=>[
    `<div class="row">${c.mod(g.a)}<span class="muted">×</span>${c.mod(g.b)}</div>`,`${g.rows.length} 人局`,...(split?[]:[recorded?g.confirmed.length:'—',recorded?c.pct(g.confirmed.length,g.rows.length):'—']),
    distinct(g.rows.map(x=>x.p.id)).length,mid(g.rows.map(x=>x.s.t)),distinct(g.rows.flatMap(x=>styles(x.p))).length,
    c.btn('对照',()=>c.go('combos',{mod:g.a,other:g.b,rid:c.s.rid,pid:c.s.pid,scope,pairPage:0,pairView:c.s.pairView,pairMetric:c.s.pairMetric}),'small')
  ]),sub(`按${byCast?'同次命中':'共现'}人局数降序`))
  const allExport=()=>[['范围','场次','版本','玩家','前项','后项','首次共现分钟','共现分钟数','同次命中分钟数','结算号（交集勿求和）'],...groups.flatMap(g=>g.rows.map(x=>[mode,x.run.id,x.run.version,x.p.name,x.a,x.b,x.s.t,x.held,!split&&x.tracked('chains')?distinct(x.casts.map(z=>z.h.t)).length:null,x.casts.map(z=>stamp(x,z.h)).join(' / ')]))]
  const exports=`<div class="between"><span class="tiny muted">顶栏 CSV · 当前筛选组合 ${observed.length} 行。全量清单按组合 × 人局导出，跨组合统计伤害请用去重命中链。</span>
    <div class="row">${c.btn('全部共现 · '+c.num(add(groups,g=>g.rows.length))+' 行',()=>c.exportCSV(allExport(),'PAWA-全部共现.csv'),'small')}
    ${rows.some(x=>x.p.chains.length)?c.btn('全部去重命中链',()=>c.exportCSV(chainCSV(rows.flatMap(x=>x.p.chains.map(h=>({x,h})))),'PAWA-全部去重命中链.csv'),'small'):''}</div></div>`
  c.exportData(panel)
  const floor=[1,3,5,10,20].includes(c.s.chainSeats)?c.s.chainSeats:5
  const deep=groups.filter(g=>g.confirmed.filter(x=>distinct(x.casts.map(y=>y.h.t)).length>=threshold).length>=floor)
  const sustained=split||!recorded?'':c.card('跨人局的持续命中',`<div class="stack">${asTags(['同手序范围共现 '+groups.length+' 组','至少一次同次命中 '+groups.filter(g=>g.confirmed.length).length+' 组','达到持续条件 '+deep.length+' 组','当前组合达标 '+matched.filter(x=>distinct(x.casts.map(y=>y.h.t)).length>=threshold).length+' 人局'])}
  ${sub('每个达标人局单独累计同次命中的分钟数。同分钟多次只计一次。观察过短的人局不用于判断组合无效。')}
  ${deep.length?`<div class="row">${deep.slice(0,6).map(g=>c.btn(c.esc(g.a)+' × '+c.esc(g.b),()=>set(g.a,g.b),'small')).join('')}</div>`:''}</div>`,`<div class="row">${c.sel('chainWindow',[1,5,10,15,30].map(n=>[n,'累计 ≥ '+n+' 分钟']),15)}${c.sel('chainSeats',[1,3,5,10,20].map(n=>[n,'至少 '+n+' 人局']),5)}</div>`)
  return sheet+coverage(c,rows)+controls+exports+stats+`<div class="split">${mat}${details}</div>`+history+chains+sustained+ranking
}
