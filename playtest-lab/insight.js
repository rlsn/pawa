// Pure views for the local playtest workspace; no runtime service or model calls.
const available=(r,k)=>!r.live||!!r.capabilities?.[k]
const total = (xs,fn=x=>x) => xs.reduce((s,x)=>s+fn(x),0)
const mean = xs => xs.length ? total(xs)/xs.length : null
function median(xs){
  xs=xs.filter(Number.isFinite)
  if(!xs.length)return null
  const vals=xs.slice().sort((a,b)=>a-b)
  const mid=Math.floor(vals.length/2)
  return vals.length%2 ? vals[mid] : (vals[mid-1]+vals[mid])/2
}
const fmt=(x,unit='')=>x==null||!Number.isFinite(x)?'—':Number(x.toFixed(1))+unit
const signed=(x,y,unit='')=>{
  if(x==null||y==null)return '—'
  const delta=Number(y.toFixed(1))-Number(x.toFixed(1))
  return (delta>0?'+':'')+fmt(delta,unit)
}
const keyCount = xs => Array.from(xs.reduce((m,s)=>m.set(s,(m.get(s)||0)+1),new Map()))
  .sort((a,b)=>b[1]-a[1])
const idText=r=>'#'+String(r.id).padStart(2,'0')
const held = l => l.equip!=null&&l.removed==null
const records = (runs,pid=null)=>runs.flatMap(r=>r.players.filter(p=>pid==null||p.id===pid).map(p=>({r,p})))
const dropsOf = rows => rows.flatMap(({r,p})=>p.loot.map(l=>({r,p,l})))
const tagsOf = rows => rows.flatMap(({r,p})=>p.notes.map(note=>({r,p,note})))
const modSet = c => new Set(c.mods.filter(m=>m.type==='修饰').map(m=>m.name))
const pull = l=>l.source==='扭蛋'
const gold = l=>pull(l)&&l.rarity==='传说'
const wait = l=>l.active==null||l.equip==null?null:l.active-l.equip
const ratio = (num,den)=>den>0?num*100/den:null
const linkTo=(c,r,p,t,txt=null)=>c.btn((txt || idText(r)+' · '+t+'′')+' '+c.icon('arrow'),()=>c.jump(r.id,p.id,t),'small')
const chosen=(val,opts)=>opts.some(x=>x[0]===val)?val:opts[0]?.[0]
const playerAt=(r,i)=>r.players.find(p=>p.id===i)
const snap=(p,t)=>p.minutes[t]?.t===t?p.minutes[t]:p.minutes.find(x=>x.t===t)
const seat=(c,r,i)=>playerAt(r,i)?.name||c.people[i]||'未知队员'
const actorList=(c,runs)=>c.people.flatMap((name,i)=>runs.some(r=>playerAt(r,i))?[[i,name]]:[])
const rosterLabel=(c,r,p)=>c.isLive?c.esc(p.name||seat(c,r,p.id)):c.who(p.id)
const completeWindow=({r,l,p},n=5)=>l.equip!=null&&r.minutes-l.equip>=n&&available(r,'chains')&&
  (!r.live||Array.from({length:n},(_,i)=>p?.minutes[l.equip+i+1]).every(m=>m&&m.observed!==false))
const onTime=l=>wait(l)!=null&&wait(l)<=5
const unmet=x=>x.l.active!=null?'已命中':x.l.equip==null?'未装入':!available(x.r,'chains')?'缺命中链':x.l.removed!=null?'未中卸下':completeWindow(x)?'观察满 5 分未中':'观察不足'
const statusNames=['自报成型','自报未成型','已反馈未报成型','未评价']
function formation(c,r,p){
  if(p.formed!=null||p.formedStatus==='已成型'||p.formedStatus==='自报成型')return statusNames[0]
  const notes=c.notesAll?.(r.id,p.id)||p.notes
  if(p.formedStatus==='未成型'||p.formedStatus==='自报未成型')return statusNames[1]
  return notes.some(n=>n.source==='即时'||n.source==='局后')?statusNames[2]:statusNames[3]
}
function handShare(p,from=-1,to=Infinity){
  const v=p.chains.filter(x=>x.t>from&&x.t<=to)
  const a=['左手','右手'].map(k=>total(v.filter(x=>x.hand===k),x=>x.damage))
  if(!total(a))return '缺链路'
  return (a[0]===a[1]?'两手相同':a[0]>a[1]?'左手':'右手')+' '+fmt(ratio(Math.max(...a),total(a)),'%')
}
const plColor=(c,i)=>c.colors[i]||'var(--accent)'
const css=`<style>
.ins-layout{display:grid;gap:14px;align-content:start;min-width:0}
.ins-layout .inset{overflow-wrap:anywhere;min-width:0}
.ins-ctrl{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(190px,100%),1fr));gap:10px}
.ins-ctrl label,.ins-entry{display:grid;gap:6px;font-size:13px;min-width:0}
.ins-entry :is(input,textarea),.ins-ctrl :is(select,input,textarea){font:inherit;color:var(--ink);background:var(--panel);border:1px solid var(--line);border-radius:9px;padding:10px 12px;min-width:0;max-width:100%;width:100%}
.ins-entry textarea,.ins-ctrl textarea{resize:vertical;line-height:1.65}
.ins-entry :is(input,textarea):focus,.ins-ctrl :is(input,textarea):focus{outline-color:var(--accent)}
.ins-entry textarea::placeholder,.ins-ctrl :is(textarea,input)::placeholder{color:var(--muted)}
.ins-list{display:grid;gap:0}
.ins-list>div{padding:11px 0;border-bottom:1px solid var(--line)}
.ins-list>div:first-child{padding-top:0}
.ins-list>div:last-child{border-bottom:0;padding-bottom:0}
.ins-list>div>div{min-width:0}
.ins-list>div>span{overflow-wrap:anywhere}
.ins-link{border:0;background:none;padding:0;color:inherit;text-align:left;font:inherit;cursor:pointer}
.ins-link:hover{color:var(--accent)}
.ins-meta{font-size:12px;color:var(--muted);line-height:1.65}
.ins-prose{line-height:1.75;white-space:pre-wrap;overflow-wrap:anywhere}
.ins-question{margin-left:auto;max-width:94%;padding:10px 14px;color:var(--ink);background:var(--soft);border-radius:14px 14px 3px 14px;overflow-wrap:anywhere}
.ins-ai .btn{white-space:normal;word-break:break-word;height:auto}
.ins-ai .ins-prompt{text-align:left;display:flex;gap:8px;justify-content:space-between;width:100%;align-items:center;line-height:1.6;padding:10px 12px}
.ins-ai .ins-prompt svg{flex-shrink:0}
.ins-thread .ins-reply{padding:0 0 0 14px;border-left:3px solid var(--accent)}
.ins-thread .ins-reply>div{min-width:0}
.ins-note-top{display:flex;justify-content:space-between;gap:10px;align-items:center;flex-wrap:wrap}
.ins-note-top strong{overflow-wrap:anywhere}
.ins-kpi-label{display:flex;align-items:center;gap:6px;font-weight:600}
.ins-q-title{display:flex;align-items:center;gap:7px;font-weight:650}
.ins-q-title svg{color:var(--accent)}
.ins-qs{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(205px,100%),1fr));gap:8px}
.ins-actions{display:flex;align-items:center;justify-content:flex-end;gap:6px;flex-wrap:wrap}
.ins-include{display:flex;align-items:center;gap:7px;cursor:pointer;min-height:30px}
.ins-include input{accent-color:var(--accent)}
.ins-value{font-size:17px;font-weight:650}
.ins-min-label{min-width:52px}
.ins-matrix{display:grid;gap:5px;align-items:stretch;grid-template-columns:minmax(42px,auto) repeat(6,minmax(54px,1fr));font-size:12px;overflow:auto}
.ins-matrix>span{padding:7px 0;text-align:center;align-self:center}
.ins-matrix button{background:color-mix(in srgb,var(--tone) var(--intensity),var(--soft));border-radius:7px;min-height:38px;font-variant-numeric:tabular-nums;color:var(--ink);font-weight:600;cursor:pointer;border:2px solid transparent}
.ins-matrix button:is(:focus-visible,:hover,[aria-pressed=true]){border-color:var(--tone)}
.ins-matrix button:disabled{cursor:default;color:var(--muted);border:0}
.ins-stream{border:1px solid var(--line);border-radius:12px;padding:14px;display:grid;gap:9px;min-width:0}
.ins-filter{padding:11px 14px;border-radius:12px;border:1px solid var(--line);background:var(--panel)}
.ins-source{display:grid;grid-template-columns:1fr auto;gap:6px 10px;align-items:center}
.ins-source .rail{grid-column:1/-1}
.ins-layout table .ins-link{color:var(--accent)}
</style>`

const tagTone={'爽点':'orange','挫败':'red','配合':'blue','发现':'purple','疑似数值问题':'gold','成型':'green'}
const markTypes=c=>Object.keys(tagTone).filter(k=>k!=='成型'||c.isLive)
const sources=c=>['即时','局后',c.shared?'团队':'本机','推断']
const sourceTitle={反馈:'反馈 · 含本机',原始:'原始 · 即时和局后',全部:'全部 · 含推断',即时:'即时反馈',局后:'局后回忆',本机:'本机补写',团队:'团队补写',推断:'系统推断'}
const sourceLabel=c=>(sourceTitle[c.noteFilter]||sourceTitle.反馈).replace('本机',c.shared?'团队':'本机')
const sourceBadge=(c,n)=>c.badge(c.esc(n.source+(n.author?' · '+n.author:'')),n.source==='推断'?'red':['团队','本机'].includes(n.source)?'blue':'')
const emotionBadge=(c,n)=>c.badge(c.esc(n.type),Object.hasOwn(tagTone,n.type)?tagTone[n.type]:'')
const tm=t=>t==null?'—':t+'′'
const pins=(c,r,p,t)=>c.pinBtn(r.id,p.id,t)
const actorOpts=(c,runs=c.runs)=>[['all','全部玩家'],...actorList(c,runs)]
function withoutRuns(c){
  c.exportData([['范围'],['无匹配对局']])
  return c.card('暂无匹配对局','<div class="empty">请调整顶部的版本或场次范围。</div>')
}
function pageBox(c,key,xs,view,n=6){
  const count=Math.ceil(xs.length/n)
  if(!count)return '<div class="empty">没有符合条件的记录</div>'
  const page=Math.min(Math.max(0,Math.trunc(c.s[key])||0),count-1)
  return view(xs.slice(page*n,page*n+n))+(count===1?'':`<div class="between"><span class="ins-meta">${page*n+1}–${Math.min(xs.length,(page+1)*n)} / ${xs.length} 条</span><div class="row">
    ${page?c.btn(c.icon('back')+' 上一页',()=>c.set({[key]:page-1}),'small'):''}
    <select aria-label="选择页码" ${c.on(e=>c.set({[key]:e.currentTarget.selectedIndex}),'change')}>${Array.from({length:count},(_,i)=>`<option ${i===page?'selected':''}>第 ${i+1} 页</option>`).join('')}</select>
    ${page+1<count?c.btn('下一页 '+c.icon('next'),()=>c.set({[key]:page+1}),'small'):''}
  </div></div>`)
}
function intervals(runs){
  const end=Math.max(1,...runs.map(r=>r.minutes)),size=Math.max(1,Math.ceil(end/6))
  const n=Math.ceil(end/size)
  return {periods:Array.from({length:n},(_,i)=>[i,i*size+'–'+Math.min(end,(i+1)*size)+'′']),size,end,
    period:t=>Math.min(n-1,Math.floor(t/size))}
}
const noteSelectors={pid:'all',rid:'all',emotion:'all',period:'all',context:'all',markPage:0}
function linkedEvents(c,r,p){
  const events=[]
  const add=(t,type,desc)=>{if(t!=null)events.push({t,type,desc})}
  add(p.formed,'成型','自报成型')
  p.loot.forEach(l=>{
    if(gold(l))add(l.t,'爆金','扭蛋爆金 · '+l.name)
    if(l.source!=='初始')add(l.active,'命中',l.name+' 首次命中')
    if(l.issue){
      add(l.equip,'受阻',l.name+' '+l.issue)
      add(l.fixed,'纠正',l.name+' 纠正'+l.issue)
    }
  })
  for(const x of p.ledger||[])if(x.kind==='余额不足')add(x.t,'缺钱','差 '+Math.max(0,x.price-x.balance)+' 金币 · '+(x.info||'未购买'))
  for(const x of p.choices||[]){
    if(x.decision==='留包')add(x.t,'留包',x.name+' · '+(x.reason||'未记原因'))
    if(x.decision==='装入')add(x.t,'尝试',x.name+' · '+(x.reason||'新装入'))
  }
  p.deaths.forEach(d=>add(d.t,'倒地',d.enemy+' · '+d.reason))
  r.team.filter(e=>e.from===p.id||e.to===p.id).forEach(e=>add(e.t,'协作',seat(c,r,e.from)+' → '+seat(c,r,e.to)+' '+e.type+(e.mod?' '+e.mod:'')))
  r.bosses.forEach(b=>add(b.t,'首领',b.name+' '+(b.win==null?'未结算':b.win?'击败':'失败')))
  return events
}
const typesAround=['成型','爆金','尝试','留包','命中','受阻','纠正','缺钱','倒地','协作','首领']
function eventCoverage(c,samples,span,radius,selectedKind,periods){
  const noteTypes=markTypes(c)
  const rows=typesAround.map(k=>{
    const hits=samples.filter(x=>x.type===k)
    const marked=type=>hits.filter(x=>x.tags.has(type)).length
    return [k,hits.length,...noteTypes.map(marked)]
  })
  const options=[['all','全部时段'],...periods]
  const head=['事件','发生次数',...noteTypes]
  const values=rows.map(([k,n,...counts])=>[c.btn(k,()=>c.set({context:selectedKind===k?'all':k,markPage:0}),'small'+(selectedKind===k?' primary':'')),c.num(n),
    ...counts.map(x=>n?`<span style="font-variant-numeric:tabular-nums">${c.pct(x,n)} <span class="ins-meta">· ${x}</span></span>`:'—')])
  return {
    html:c.card('各类事件附近的标记率',`<div class="ins-layout">
      <div class="ins-meta">按玩家、来源及时段统计，保留所有类型和事件作对照。每格展示附近出现该类标记的事件占比与次数。点击首列筛选上方记录。</div>
      ${c.table(head,values)}
      <div class="ins-meta">分母为所选玩家在此时段内的事件数。只要前后 ${radius} 分钟内、同一时段里出现该玩家的同类标记，这次事件就计入一次。一条标记可覆盖多次事件。首领按队员分别计，协作按双方分别计。高频事件更易偶然重叠。${c.isLive?'成型事件可直接来自成型标记，不作为独立验证。未采集到的事件无法计算标记率。':''}</div>
    </div>`,c.badge(new Map(options).get(span))),
    csv:[[],['事件附近出现对应标记的次数'],head,...rows]
  }
}
function noteDetail(c,{r,p,note:n,near}){
  const now=snap(p,n.t)
  const draft=()=>c.go('versions',{draft:{
    title:p.name+' · '+n.type+'片段复测',status:'待复测',
    hypothesis:n.source==='推断'?'验证这段系统推断是否符合玩家的实际体验。':'复现标记附近的情境，确认引发感受的具体因素。',
    change:'',check:'同一玩家在相近局面中是否有相同感受？比较行动和反馈，记录未复现的场次。',
    scope:`${idText(r)} · ${r.version} · ${p.name} · ${n.t}′ · ${n.source}`,
    result:n.text+'\n'+near.slice(0,5).map(x=>x.t+'′ '+x.desc).join('，')
  }})
  return `<div class="ins-stream">
    <div class="between"><div class="row">${rosterLabel(c,r,p)} ${emotionBadge(c,n)} ${sourceBadge(c,n)}<span class="ins-meta">${idText(r)} · ${c.esc(r.version)} · ${n.t}′</span></div>
      <div class="row">${linkTo(c,r,p,n.t,'回看')} ${pins(c,r,p,n.t)}</div></div>
    <div class="ins-prose">${c.esc(n.text)}${n.intent&&n.intent!==n.text?'<br>当时意图　'+c.esc(n.intent):''}</div>
    <div class="ins-meta">${now&&now.observed!==false?'此刻 · '+c.esc(now.zone)+' · 左手弹体 '+c.esc(now.core||'空')+' · 法力 '+fmt(now.mana,'%')+' · 生命 '+fmt(now.hp,'%'):'暂无分钟快照'}</div>
    <div class="row">${near.slice(0,4).map(x=>c.btn(x.t+'′ '+c.esc(x.desc),()=>c.jump(r.id,p.id,x.t),'small')).join('')||'<span class="ins-meta">这个时间窗内没有匹配事件。</span>'}
    ${near.length>4?'<span class="ins-meta">另有 '+(near.length-4)+' 项</span>':''}</div>
    <div class="between"><div class="row">${c.btn('同队对照',()=>c.go('players',{pid:p.id,rid:r.id,t:n.t}),'small')}
    ${c.btn('补写标记',()=>c.mark(r.id,p.id,n.t),'small')}
    ${n.source===(c.shared?'团队':'本机')&&n.key!=null?c.btn(c.icon('trash')+' 删除',()=>c.removeMark(n.key),'small'):''}
    </div>${c.btn('起草复测 '+c.icon('arrow'),draft,'small')}</div>
  </div>`
}
// Local debriefs stay separate from captured marks. A session/seat pair is the identity.
const surveyStorage=c=>'pawa.lab.survey.3.'+(c.sourceKey|| (c.isLive?'captured':'mock'))
const surveyID=({r,p})=>r.id+'/'+p.id
function surveyMap(c){
  if(c.shared)return {...c.shared.docs.surveys}
  try{
    const obj=JSON.parse(localStorage.getItem(surveyStorage(c))||'{}')
    return obj&&typeof obj==='object'&&!Array.isArray(obj)?obj:{}
  }catch{return {}}
}
const storedFor=(map,{r,p})=>{
  const s=map[surveyID({r,p})]
  return s&&s.rid===r.id&&s.pid===p.id?s:null
}
const surveyFields={status:'本人是否成型',formed:'成型分钟',selfBuild:'自认玩法',intent:'想实现什么',switchReason:'换装决定',block:'最主要障碍',joy:'最想再玩的瞬间',team:'配合感受',teammate:'相关队友',comment:'玩家原话'}
function debriefForm(c,rows,map){
  const at=rows.find(x=>x.r.id===c.s.rid&&x.p.id===c.s.pid)||rows[0]
  if(!at)return ''
  const {r,p}=at,value=storedFor(map,at)||{}
  const confirming=c.s.removeSurvey===surveyID(at)
  const opts={
    status:['未评价','已成型','未成型'],
    switchReason:['','主动保留已有搭配','换装后持续使用','试过又换回','想换但放弃','未遇到可替换的卡'],
    block:['','没遇到适配组件','没钱购买','法力不足','没看懂顺序','没有可用槽位','来得太晚','次数用尽','没有障碍','其他'],
    team:['','主动创造机会','感受到队友帮助','配合改变局势','没注意到联动','队友先清完了','没有配合机会'],
    teammate:['',...r.players.filter(q=>q.id!==p.id).map(q=>q.name)]
  }
  const field=k=>{
    const v=value[k]??''
    const body=opts[k]?`<select name="${k}">${opts[k].map(x=>`<option value="${c.esc(x)}" ${x===v?'selected':''}>${c.esc(x||'留空')}</option>`).join('')}</select>`:
      k==='formed'?`<input type="number" min="0" max="${r.minutes}" name="formed" placeholder="可不填 · 0 至 ${r.minutes}" value="${c.esc(v)}">`:
      `<input type="text" maxlength="280" name="${k}" placeholder="${k==='intent'?'当时想把哪两件东西搭在一起？':k==='joy'?'抽到、打出、转型，还是一次救援？':'选填'}" value="${c.esc(v)}">`
    return `<label><span>${surveyFields[k]}</span>${body}</label>`
  }
  async function save(e){
    e.preventDefault()
    const data=Object.fromEntries(new FormData(e.target))
    const error=e.target.querySelector('[role=alert]')
    if(data.formed&&(!Number.isInteger(Number(data.formed))||Number(data.formed)<0||Number(data.formed)>r.minutes)){error.textContent='请输入本场范围内的整分钟。';return}
    if(data.formed&&data.status!=='已成型'){error.textContent='填写成型分钟时，请把本人是否成型选择为已成型。';return}
    if(data.status==='未评价'&&!Object.keys(surveyFields).some(k=>k!=='status'&&data[k]?.trim())){error.textContent='请至少回答一项，未回答的项目保留为空。';return}
    const note={...data,rid:r.id,pid:p.id,formed:data.formed===''?null:Number(data.formed),stamp:new Date().toLocaleString('zh-CN',{hour12:false})}
    try{
      const surveys={...surveyMap(c),[surveyID(at)]:note}
      if(c.shared)await c.shared.save({surveys})
      else localStorage.setItem(surveyStorage(c),JSON.stringify(surveys))
    }
    catch(err){error.textContent=c.shared?err.message:'浏览器存储不可用，请先复制本次回答。';return}
    c.set({survey:false,removeSurvey:false})
    c.toast?.(c.shared?'局后问卷已同步至团队':'局后问卷已保存在此浏览器')
  }
  const remove=async()=>{
    const data=surveyMap(c)
    delete data[surveyID(at)]
    try{if(c.shared)await c.shared.save({surveys:data});else localStorage.setItem(surveyStorage(c),JSON.stringify(data))}
    catch(err){c.toast?.(c.shared?err.message:'此浏览器不允许修改存储');return}
    c.set({survey:false,removeSurvey:false})
  }
  return c.card('局后问卷 · '+idText(r)+' · '+c.esc(p.name),`<form class="ins-layout" ${c.on(save,'submit')}>
    <div class="ins-meta">独立询问玩家，再核对事件。选填，避免记录身份信息。问卷${c.shared?'同步至团队当前数据源':'只保存在本机当前数据源'}，同一场同一席位的再次保存会更新原回答。</div>
    <div class="ins-ctrl">${['status','formed','selfBuild'].map(field).join('')}</div>
    <div class="ins-ctrl">${['intent','switchReason','block'].map(field).join('')}</div>
    <div class="ins-ctrl">${['joy','team','teammate'].map(field).join('')}</div>
    <div class="ins-ctrl">${field('comment')}</div>
    <div class="between"><span role="alert" class="negative"></span><div class="row">
    ${value.stamp?c.btn(confirming?'确认删除这份问卷':'删除',()=>confirming?remove():c.set({removeSurvey:surveyID(at)}),'small'):''}
    ${c.btn('取消',()=>c.set({survey:false,removeSurvey:false}),'small')}
    <button type="submit" class="btn small primary">保存局后回答</button></div></div>
  </form>`)
}
function debrief(c,rows){
  const map=surveyMap(c)
  const local=rows.map(x=>({...x,s:storedFor(map,x)})).filter(x=>x.s)
  const count=k=>rows.filter(({r,p})=>formation(c,r,p)===k).length
  const answerCount=local.filter(x=>x.s.status==='已成型'||x.s.status==='未成型')
  const passed=answerCount.filter(x=>x.s.status==='已成型')
  const open=({r,p})=>c.go('experience',{rid:r.id,pid:p.id,survey:true})
  const interviewCSV=[['场次','玩家','原始成型状态','原始成型分钟','原始自认玩法','原始意图','局后记录时间',...Object.values(surveyFields)],
    ...rows.map(x=>{const {r,p}=x,s=storedFor(map,x);return [r.id,p.name,formation(c,r,p),p.formed,p.selfBuild,p.intent,s?.stamp,...Object.keys(surveyFields).map(k=>s?.[k])]})]
  const decision=keyCount(local.map(x=>x.s.switchReason).filter(Boolean))
  const barrier=keyCount(local.map(x=>x.s.block).filter(Boolean))
  const handoffs=keyCount(local.map(x=>x.s.team).filter(Boolean))
  const render=(title,data)=>c.card(title,data.length?c.bars(data.map(([name,n])=>[c.esc(name),n,'var(--blue)',n+' 人局'])):'<div class="ins-meta">暂无有效回答</div>')
  const raw=statusNames.map(k=>[k,count(k)])
  const source=c.card('成型反馈 · '+rows.length+' 人局',`<div class="ins-layout">
    ${c.bars(raw.map(([k,n],i)=>[k,n,['var(--green)','var(--red)','var(--blue)','var(--muted)'][i],n+' 人局']))}
    <div class="ins-meta">按原始登记单列。没回答成型的玩家不计为失败。补充标记、推断与局后问卷不覆盖原始记录。</div></div>`)
  const info=c.card(c.shared?'局后追问 · 团队共享':'局后追问 · 本机独立保存',`<div class="ins-layout">
    <div class="between"><span>已保存 ${local.length} / ${rows.length} 份</span><span>回答成型 ${passed.length} / ${answerCount.length} 份</span></div>
    <div class="ins-meta">按当前场次和玩家统计，不受标记来源、类型或时段影响。每人每局可补一份，了解想玩什么、为什么换装和是否察觉配合。</div>
    <div class="row">${rows.length?c.btn('填写 '+idText(rows[0].r)+' '+c.esc(rows[0].p.name),()=>open(rows[0]),'small primary'):''}
    ${c.exportCSV?c.btn('导出问卷及原始状态',()=>c.exportCSV(interviewCSV,'PAWA-局后问卷.csv'),'small'):''}</div></div>`)
  const order=rows.slice().sort((a,b)=>Number(!!storedFor(map,b))-Number(!!storedFor(map,a)))
  return '<div class="grid2">'+source+info+'</div>'+
    (local.length?'<div class="grid3">'+render('主动选择',decision)+render('主要阻碍',barrier)+render('配合感受',handoffs)+'</div>':'')+
    c.card('按人追问 · 原始回答与局后问卷',pageBox(c,'surveyPage',order,group=>c.table(['场次 / 玩家','原始成型','原始意图 / 自认玩法','局后问卷','回看'],group.map(x=>{
      const {p,r}=x,s=storedFor(map,x)
      const summary=s?Object.entries(surveyFields).filter(([k])=>s[k]!==''&&s[k]!=null).map(([k,label])=>label+'　'+s[k]+(k==='formed'?'′':'')).join(' · '):''
      return [idText(r)+' '+rosterLabel(c,r,p),formation(c,r,p)+(p.formed!=null?' '+tm(p.formed):''),c.esc([p.intent,p.selfBuild].filter(Boolean).join(' / ')||'—'),
        `<div style="min-width:150px;max-width:370px;white-space:normal;overflow-wrap:anywhere">${c.esc(summary)} ${s?.author?c.badge(c.esc(s.author)):''} ${c.btn(s?'编辑问卷':'补录',()=>open(x),'small')}</div>`,
        linkTo(c,r,p,s?.formed??p.formed??r.minutes)]
    })),5))
}
export function experience(c){
  if(!c.runs.length)return withoutRuns(c)
  const sessions=[['all','全部 '+c.runs.length+' 场'],...c.runs.map(r=>[r.id,idText(r)+' · '+r.version])]
  const rid=chosen(c.s.rid,sessions)
  const runs=c.runs.filter(r=>rid==='all'||r.id===rid)
  const actors=actorOpts(c,runs),pid=chosen(c.s.pid,actors)
  const {periods,period,size,end}=intervals(runs)
  const noteTypes=markTypes(c)
  const emotions=[['all','全部类型'],...noteTypes.map(k=>[k,k])]
  const spans=[['all','全部时段'],...periods]
  const nearby=[['all','不限事件'],...typesAround.map(k=>[k,'靠近'+k]),['none','无相邻事件']]
  const type=chosen(c.s.emotion,emotions),span=chosen(c.s.period,spans),kind=chosen(c.s.context,nearby)
  const radius=[0,1,3,5].includes(c.s.radius)?c.s.radius:3
  const rows=records(runs,pid==='all'?null:pid)
  const inPeriod=t=>span==='all'||period(t)===span
  const events=[]
  const base=rows.flatMap(({r,p})=>{
    const es=linkedEvents(c,r,p)
    const marks=p.notes.filter(n=>inPeriod(n.t))
    for(const event of es){
      if(!inPeriod(event.t))continue
      const tags=new Set(marks.filter(n=>Math.abs(n.t-event.t)<=radius).map(n=>n.type))
      events.push({type:event.type,tags})
    }
    return c.notesAll(r.id,p.id).map(note=>{
      const near=es.filter(x=>Math.abs(note.t-x.t)<=radius).sort((a,b)=>Math.abs(note.t-a.t)-Math.abs(note.t-b.t)||a.t-b.t)
      return {r,p,note,near}
    })
  }).filter(x=>kind==='all'||(kind==='none'?!x.near.length:x.near.some(e=>e.type===kind)))
  const match=({note})=>(span==='all'||period(note.t)===span)&&(type==='all'||note.type===type)
  const population=base.filter(match)
  const includesSource=s=>c.noteFilter==='全部'||(c.noteFilter==='反馈'?s!=='推断':c.noteFilter==='原始'?['即时','局后'].includes(s):s===c.noteFilter)
  const visible=base.filter(x=>includesSource(x.note.source))
  const selected=visible.filter(match).sort((a,b)=>b.r.id-a.r.id||a.note.t-b.note.t)
  const coverage=new Set(selected.map(x=>x.r.id+'-'+x.p.id)).size
  const nType=k=>selected.filter(x=>x.note.type===k).length
  const auto=selected.filter(x=>x.note.source==='推断').length
  const heat=noteTypes.map(k=>periods.map(([i])=>visible.filter(x=>x.note.type===k&&period(x.note.t)===i).length))
  const max=Math.max(1,...heat.flat())
  const initial=rows[0]
  const filters=`<div class="ins-filter between"><div class="row">
    ${c.sel('rid',sessions,'all')} ${c.sel('pid',actors,'all')} ${c.sel('emotion',emotions,'all')} ${c.sel('period',spans,'all')}
    ${c.sel('context',nearby,'all')} ${c.sel('radius',[[0,'同一分钟'],[1,'前后 1 分钟'],[3,'前后 3 分钟'],[5,'前后 5 分钟']],3)}
    ${rid!=='all'&&c.runs.length>1?c.btn(c.isLive?'展开全部场次和席位':'扩展至所有场次',()=>c.set({rid:'all',pid:c.isLive?'all':pid,period:'all',markPage:0,survey:false}),'small'):''}
    ${c.btn('重置本页',()=>c.set({...noteSelectors,radius:3}),'small')}</div>
    <div class="row">${initial?c.btn('局后问卷',()=>c.go('experience',{rid:initial.r.id,pid:initial.p.id,survey:true}),'small'):''}
    ${initial?c.btn(c.icon('plus')+' 补写标记',()=>c.mark(initial.r.id,initial.p.id,Math.min(initial.r.minutes,span==='all'?Math.floor(initial.r.minutes/2):span*size+Math.floor(size/2))),'small primary'):''}</div></div>`
  const matrix=`<div class="ins-layout"><div class="ins-matrix" style="grid-template-columns:minmax(42px,auto) repeat(${periods.length},minmax(54px,1fr))"><span>分钟</span>${periods.map(([,s])=>'<span>'+s+'</span>').join('')}
    ${heat.map((xs,j)=>`<span>${noteTypes[j]}</span>`+xs.map((v,i)=>{
      const active=span===i&&type===noteTypes[j]
      return `<button type="button" style="--tone:var(--${['accent','red','blue','purple','gold','green'][j]});--intensity:${Math.round(v/max*43)}%" aria-label="${noteTypes[j]} ${periods[i][1]} · ${v} 条" aria-pressed="${active}" ${v?'':'disabled'} ${c.on(()=>c.set({emotion:active?'all':noteTypes[j],period:active?'all':i,markPage:0}))}>${v||'·'}</button>`
    }).join('')).join('')}</div>
    <div class="ins-meta">保留全部类型和时段作参照。点色块筛选下方记录，再点一次还原。按每 ${size} 分钟分段，边界归入下一段，最后一段包含 ${end}′。颜色按表中最高条数缩放。</div></div>`
  const sourcesBox=`<div class="ins-layout">${sources(c).map(s=>{
    const n=population.filter(x=>x.note.source===s).length
    return `<div class="ins-source"><button type="button" class="ins-link" ${c.on(()=>c.setNotes(s))}>${includesSource(s)?c.badge(sourceTitle[s],'blue'):sourceTitle[s]} ${c.icon('arrow',13)}</button><b>${n} 条</b><div class="rail"><i style="background:var(--${includesSource(s)?'blue':'line'});width:${n/Math.max(population.length,1)*100}%"></i></div></div>`
  }).join('')}<div class="row">${c.btn('仅看反馈',()=>c.setNotes('反馈'),'small')}${c.btn('含推断',()=>c.setNotes('全部'),'small')}</div>
    <div class="ins-meta">列出各来源的可选条数。蓝色表示已纳入，切换会同步全站。推断仅供追问，未记录的时段仍需向玩家核实。</div></div>`
  const actorsBySession=c.isLive?rows.map(({r,p})=>[p.id,r]):actorList(c,runs).filter(([i])=>pid==='all'||pid===i).map(([i])=>[i,null])
  const byPlayer=actorsBySession.map(([i,run])=>{
    const xs=selected.filter(x=>x.p.id===i&&(!run||run===x.r))
    const ts=xs.map(x=>x.note.t)
    return [(run?idText(run)+' ':'')+c.who(i),new Set(xs.map(x=>x.r.id)).size+' / '+(run?1:runs.filter(r=>playerAt(r,i)).length),...noteTypes.map(k=>xs.filter(x=>x.note.type===k).length),fmt(median(ts),'′'),c.btn('查看档案',()=>c.go('players',{pid:i,rid:run?.id??runs.find(r=>playerAt(r,i))?.id}),'small')]
  })
  const counts=typesAround.map(k=>[k,selected.filter(x=>x.near.some(e=>e.type===k)).length]).sort((a,b)=>b[1]-a[1])
  const rates=eventCoverage(c,events,span,radius,kind,periods)
  c.exportData([['场次','玩家','来源','类型','时段','事件','前后分钟'],[new Map(sessions).get(rid),new Map(actors).get(pid),sourceLabel(c),new Map(emotions).get(type),new Map(spans).get(span),new Map(nearby).get(kind),radius],
    [],['场次','版本','玩家','分钟','来源','类型','内容','当时意图','相邻事件','左手弹体','生命百分比','法力百分比'],
    ...selected.map(({r,p,note,near})=>{const s=snap(p,note.t);return [r.id,r.version,p.name,note.t,note.source,note.type,note.text,note.intent,near.map(e=>e.t+'′ '+e.desc).join('，'),s?.core,s?.hp,s?.mana]}),
    ...rates.csv])
  return css+filters+(c.s.survey?debriefForm(c,rows,surveyMap(c)):'')+c.stats([
    ['所选标记',selected.length+' 条',sourceLabel(c)+' · 推断 '+auto+' 条'],
    ['覆盖人局',coverage+' / '+rows.length,'同一玩家每场只计一次'],
    ['爽点 / 挫败',nType('爽点')+' / '+nType('挫败'),'标记条数 · 一人可标多次'],
    ['发现 / 配合',nType('发现')+' / '+nType('配合'),'另有疑似数值问题 '+nType('疑似数值问题')+' 条'+(c.isLive?' · 成型 '+nType('成型')+' 条':'')]
  ])+`<div class="split">${c.card('体验分布 · '+visible.length+' 条',matrix,c.badge(sourceLabel(c),'blue'))}
    ${c.card('来源对照',sourcesBox)}</div>`+
    c.card('附近发生了什么',`<div class="ins-layout"><div class="row">${counts.map(([k,n])=>c.btn(k+' '+n,()=>c.set({context:kind===k?'all':k,markPage:0}),'small'+(k===kind?' primary':''))).join('')}</div>
      <div class="ins-meta">按标记计数。前后 ${radius} 分钟内同类事件只记一次，跨类可重复。命中取非初始模块的首次生效。时间接近无法证明因果，点击事件可筛选记录。</div></div>`)+
    c.card('标记原文 · '+selected.length+' 条',`<div class="ins-layout">${pageBox(c,'markPage',selected,xs=>xs.map(x=>noteDetail(c,x)).join(''),5)}</div>`,
      c.badge('最近场次优先 · 局内按时间'))+
    rates.html+debrief(c,rows)+c.card(c.isLive?'逐局席位标记 · 同一席位不跨局归人':'各玩家的标记习惯',pageBox(c,'actorPage',byPlayer,xs=>c.table(['玩家','有标记场次',...noteTypes,'时刻中位',''],xs),8))
}
const prep = (r,i)=>r.team.filter(e=>e.from===i)
const sumKnown=(xs,fn)=>xs.length&&xs.every(x=>Number.isFinite(fn(x)))?total(xs,fn):null
const maxKnown=(xs,fn)=>{
  const values=xs.map(fn).filter(Number.isFinite)
  return values.length?Math.max(...values):null
}
const summary = (r,p)=>{
  const steps=p.steps.filter(s=>s.observed!==false&&s.t>0)
  const spent=sumKnown(steps,s=>s.engaged),combat=sumKnown(steps,s=>s.fight)
  return {
    formed:p.formed, damage:p.damage, share:Number.isFinite(p.damage)?ratio(p.damage,sumKnown(r.players,x=>x.damage)):null,
    deaths:available(r,'deaths')?p.deaths.length:null, kills:p.kills,
    support:available(r,'team')?prep(r,p.id).length:null, spent:available(r,'economy')?p.spent:null,
    pulled:available(r,'loot')?p.loot.filter(pull).length:null, gold:available(r,'loot')?p.loot.filter(gold).length:null,
    peak:maxKnown(steps.filter(s=>s.t%5===0),s=>s.dps),idle:maxKnown(steps,s=>s.idle),activity:spent==null?null:ratio(spent,combat)
  }
}
// Keep the outcome of a physical equip separate from player-reported intent.
// A hand has an opportunity when a target is available, even if this slot is skipped.
const outcomeLabels=['首次机会即命中','错过机会后命中','未中已卸下','观察不足 5 分','有机会未命中','无出手机会','缺少证据']
function equipOutcome(x){
  const {r,p,l}=x
  const rows=(p.attempts||[]).filter(a=>a.hand===l.hand&&a.t>=l.equip&&a.t<=(l.active??l.removed??r.minutes)&&
    (a.uids?.includes(l.uid)||a.skipped?.includes(l.uid)))
  const first=rows.find(a=>a.opportunities>0)
  if(!available(r,'chains'))return {first,index:6}
  if(l.active!=null)return {first,index:!first?6:first.t===l.active?0:1}
  if(l.removed!=null)return {first,index:2}
  if(!completeWindow(x))return {first,index:r.minutes-l.equip<5?3:6}
  return {first,index:first?4:rows.length&&available(r,'casts')?5:6}
}
function outcomeTable(c,groups){
  const survey=surveyMap(c)
  const headers=['范围','装入','可判定','已观察首机会','首机会至首中中位（分）',...outcomeLabels,'未评价人局','局后自报放弃 / 回切人局','问卷人局']
  const csv=groups.map(({title,rows,items})=>{
    const outcomes=items.map(equipOutcome)
    const count=i=>outcomes.filter(o=>o.index===i).length
    const delays=outcomes.flatMap(({index,first},i)=>index<2?[items[i].l.active-first.t]:[])
    const responses=rows.map(x=>storedFor(survey,x)).filter(Boolean)
    return [title,items.length,items.length-count(6),outcomes.filter(o=>o.first).length,fmt(median(delays)),...outcomeLabels.map((_,i)=>count(i)),
      rows.filter(x=>formation(c,x.r,x.p)==='未评价').length,responses.filter(s=>['想换但放弃','试过又换回'].includes(s.switchReason)).length,responses.length]
  })
  const label='从首个出手机会核对 · '+(groups.length>1?'修饰器':'全部模块')
  return {csv:[[],[label],headers,...csv],html:c.card(label,`<div class="ins-layout">
    ${c.table(headers,csv.map(row=>row.map(c.esc)))}
    <div class="ins-meta">机会指该手有目标且该件仍在手上，错位、超限或用尽被跳过也保留。中位数只看有首机会和命中的装入。命中按是否赶上首次机会区分，未命中依次看卸下、观察时间和出手机会。缺有效命中归属时单列缺证。卸下不能代替玩家意图，放弃和回切只按局后问卷计人局。</div>
  </div>`)}
}
const byMetric={
  formed:['成型时间',' 分'],share:['伤害占比','%'],peak:['峰值秒伤',''],deaths:['倒地次数',' 次'],
  support:['配合发起',' 次'],pulled:['扭蛋次数',' 抽'],spent:['金币支出',''],idle:['最长行动空档',' 秒'],activity:['有效行动占比','%']
}
function playerWindow(c,pid){
  const r=c.runs.find(x=>x.id===c.s.rid&&playerAt(x,pid))||c.runs.find(x=>playerAt(x,pid))
  const t=Number.isInteger(c.s.t)&&c.s.t>=0&&c.s.t<=r.minutes?c.s.t:Math.min(60,r.minutes)
  const start=Math.max(0,t-5)
  const players=r.players.map(p=>{
    const samples=p.minutes.slice(start+1,t+1).filter(x=>x.observed!==false)
    return {p,s:p.minutes[t],fight:sumKnown(samples,a=>a.fight),engaged:sumKnown(samples,a=>a.engaged),damage:sumKnown(samples,a=>a.damage),
      missed:sumKnown(samples,a=>a.missed),marks:p.notes.filter(x=>(x.t>start||x.t===0&&start===0)&&x.t<=t)}
  })
  const damage=sumKnown(players,x=>x.damage)
  const members=players.map(({p,s,fight,engaged,damage:d,missed,marks})=>[
    rosterLabel(c,r,p),c.esc(s?.core||'—'),handShare(p,start,t),c.esc(s?.zone||'—'),tm(p.formed!=null&&p.formed<=t?p.formed:null),
    damage?c.pct(d,damage):'—',fmt(fight&&d!=null?d/fight:null),fight?fmt(engaged)+' / '+fight+' 秒':'—',fight?fmt(missed):'—',
    marks.length?marks.map(n=>emotionBadge(c,n)).join(' '):'—',
    `<div class="row">${linkTo(c,r,p,t,'回看')}${pins(c,r,p,t)}</div>`])
  return c.card('同场同刻 · '+idText(r)+' · '+start+'–'+t+'′',`<div class="ins-layout">
    ${c.table(['队员','左手弹体','链伤主手','当前区域','已标成型','伤害占比','战斗秒伤','行动 / 战斗','未及出手','标记',''],members)}
    <div class="between"><span class="ins-meta">链伤主手按有明确归属的双手伤害比较，战斗量取此前至多 5 分钟。行动按有效秒数累计，未及出手表示目标先被击败。标记来源 · ${sourceLabel(c)}。${c.isLive?'仅汇总实际观测分钟，空白项或缺链路代表未采集到可靠证据。':''}</span>
    ${c.btn('本场体验',()=>c.go('experience',{pid,rid:r.id}),'small')} ${c.btn('跨场对照 '+c.icon('arrow'),()=>c.go('compare',{rid:r.id,pid,t}),'small')}</div>
    </div>`,`<div class="row">${c.sel('rid',c.runs.filter(x=>playerAt(x,pid)).map(x=>[x.id,idText(x)+' · '+x.version]),r.id)}
    ${c.sel('t',playerAt(r,pid).minutes.map(s=>[s.t,'第 '+s.t+' 分钟']),t)}</div>`)
}
function playerCompare(c,selected,other){
  const key=Object.hasOwn(byMetric,c.s.playerMetric)?c.s.playerMetric:'formed'
  const [name,unit]=byMetric[key]
  const rs=c.runs.slice().reverse()
  const series=[selected,other].map(i=>({
    name:c.esc(c.people[i]),color:plColor(c,i),values:rs.map(r=>playerAt(r,i)?summary(r,playerAt(r,i))[key]:null)
  }))
  let plot
  if(rs.length>1){
    plot=c.line(series,rs.map(idText),{height:215,unit,onPoint:j=>{
      const r=rs[j],p=r&&playerAt(r,selected)
      if(p)c.jump(r.id,selected,p.formed??r.minutes)
    }})
  }else{
    plot=c.bars(series.map(s=>[s.name,s.values[0]??0,s.color,fmt(s.values[0],unit)]))
  }
  return c.card('逐场对照',`<div class="ins-layout"><div class="between">
      <span class="ins-meta">对照玩家 ${c.esc(c.people[other])}　·　${name}</span>
      ${c.sel('playerMetric',Object.entries(byMetric).map(([k,[n]])=>[k,n]),'formed')}
    </div>${plot}<div class="ins-meta">${key==='support'?'按事件发起方统计救援、赠物、集火及湿电。':key==='peak'?'取每场所有 5 分钟片段中最高的战斗秒伤。':key==='formed'?'玩家自报成型，断点表示无时间记录。':key==='idle'?'取各 5 分钟片段中最长连续无行动秒数。':'每个数值对应一场试玩。'}${rs.length>1?' 点击曲线回看'+c.esc(c.people[selected])+'成型时刻，没标记则回看终局。':''}</div></div>`,
    `<div class="row"><span class="muted tiny">对照</span>${c.sel('vsPid',c.people.map((n,i)=>[i,n]).filter(([i])=>i!==selected),other)}</div>`)
}

export function players(input){
  if(!input.runs.length)return withoutRuns(input)
  const liveRun=input.runs.find(r=>r.id===input.s.rid)||input.runs[0]
  const c=input.isLive?{...input,runs:[liveRun]}:input
  const ids=actorList(c,c.runs)
  if(!ids.length)return withoutRuns(c)
  const selector=input.isLive?`<div class="ins-filter between">${input.sel('rid',input.runs.map(r=>[r.id,idText(r)+' · '+r.version]),liveRun.id)}
    <span class="ins-meta">实机按场次和匿名席位显示。不同场次的同一席位可能由不同玩家使用。</span></div>`:''
  const pid=chosen(c.s.pid,ids), alt=ids.filter(([i])=>i!==pid)
  const other=chosen(c.s.vsPid,alt)
  const rows=records(c.runs,pid), ps=rows.map(x=>x.p)
  const hist=rows.map(({r,p})=>summary(r,p))
  const outcomes=outcomeTable(c,[{title:ps[0].name,rows,items:dropsOf(rows).filter(x=>x.l.equip!=null)}])
  const formed=hist.map(h=>h.formed).filter(Number.isFinite)
  const tags=tagsOf(rows)
  const pref=keyCount(ps.map(p=>p.selfBuild||(p.buildTies?.length>1?'多流派并列':p.build)).filter(name=>name&&!['未评价','暂缺','未记录'].includes(name)))
  const kept=keyCount(ps.flatMap(p=>[...new Set(p.loot.filter(held).map(l=>l.name))]))
  const fav=c.s.fav==='held'?'held':'build'
  const feed=tags.filter(x=>!c.s.emotion||c.s.emotion==='all'||x.note.type===c.s.emotion)
  const latest=rows[0].r
  const mates=rows.flatMap(({r})=>r.team.filter(e=>[e.from,e.to].includes(pid)))
  const teamPairs=alt.map(([i,n])=>{
    const es=mates.filter(e=>[e.from,e.to].includes(i))
    const types=keyCount(es.map(e=>e.type))
    return {i,n,es,types}
  }).sort((a,b)=>b.es.length-a.es.length)
  const rollup=ids.map(([i,name])=>{
    const members=records(c.runs,i)
    const samples=members.map(({r,p})=>summary(r,p))
    const agg=key=>mean(samples.map(s=>s[key]).filter(Number.isFinite))
    return [
      `<button class="ins-link" ${c.on(()=>c.set({pid:i}))}>${c.who(i)}</button>`,
      fmt(median(samples.map(s=>s.formed)),' 分'),...statusNames.slice(1).map(k=>members.filter(x=>formation(c,x.r,x.p)===k).length),fmt(agg('share'),'%'),fmt(agg('activity'),'%'),fmt(agg('deaths')),
      fmt(agg('pulled')),fmt(sumKnown(samples,s=>s.gold)),fmt(sumKnown(samples,s=>s.support)),
      i===pid?c.badge('当前','orange'):c.btn('查看',()=>c.set({pid:i}),'small')]
  })
  const history=rows.map(({r,p},i)=>{
    const h=hist[i]
    return [idText(r),c.esc(r.date),c.esc(r.version),c.esc(p.buildTies?.length>1?p.buildTies.join(' / '):p.build||'—'),c.esc(p.selfBuild||'—'),handShare(p),h.formed==null?c.badge(formation(c,r,p),formation(c,r,p)===statusNames[1]?'orange':''):tm(h.formed),fmt(h.share,'%'),fmt(h.activity,'%'),fmt(h.deaths),fmt(h.gold)+' / '+fmt(h.pulled),
      `<div class="row">${linkTo(c,r,p,p.formed??r.minutes,p.formed==null?'看终局':'成型时刻')}${pins(c,r,p,p.formed??r.minutes)}</div>`]
  })
  c.exportData([['场次','日期','版本','玩家','自动玩法','并列候选','自认玩法','链伤主手','成型状态','成型分钟','有效伤害','伤害占比','击杀','倒地','发起协作','扭蛋','扭蛋传说','支出','结余','爽点','挫败','行动占比','最长空档秒','来源','发现','配合','疑似数值问题'],
    ...rows.map(({r,p},i)=>[r.id,r.date,r.version,p.name,p.build,p.buildTies?.join(' / '),p.selfBuild,handShare(p),formation(c,r,p),p.formed,p.damage,fmt(hist[i].share,'%'),
      p.kills,hist[i].deaths,hist[i].support,hist[i].pulled,hist[i].gold,hist[i].spent,available(r,'economy')?p.coins:null,
      p.notes.filter(n=>n.type==='爽点').length,p.notes.filter(n=>n.type==='挫败').length,fmt(hist[i].activity,'%'),hist[i].idle,sourceLabel(c),p.notes.filter(n=>n.type==='发现').length,p.notes.filter(n=>n.type==='配合').length,p.notes.filter(n=>n.type==='疑似数值问题').length]),...outcomes.csv])
  return css+selector+`<div class="between">
    <div class="row">${c.tabs('pid',ids.map(([i,n])=>[i,c.esc(n)]),pid)}<span class="muted tiny">${ps.length} 场 · ${c.isLive?fmt(ps[0].capture?.seconds,' 秒')+' 实际记录 / 末刻 '+tm(latest.minutes):fmt(total(rows,x=>x.r.minutes)/60)+' 小时'}</span></div>
    ${c.btn(c.icon('play')+' 回看 '+idText(latest)+' · '+c.esc(c.people[pid]),()=>c.jump(latest.id,pid,playerAt(latest,pid).formed??latest.minutes),'small')}
  </div>`+
    c.stats([
      ['成型时间中位数',fmt(median(formed),' 分'),'已标记 '+formed.length+' / '+ps.length+' 场 · 未评价 '+rows.filter(({r,p})=>formation(c,r,p)==='未评价').length+' 场'],
      ['使用的玩法',pref.length?pref.length+' 种':'—',pref.length?'最常出现 '+c.esc(pref[0][0])+' · '+pref[0][1]+' 场':'暂无自认或终局标签'],
      ['场均伤害占比',fmt(mean(hist.map(s=>s.share).filter(Number.isFinite)),'%'),'累计 '+fmt(sumKnown(ps,p=>p.kills))+' 次击杀'],
      available(latest,'team')?['参与配合',mates.length+' 次','发起 '+total(hist,s=>s.support)+' 次 · 救援队友 '+mates.filter(e=>e.type==='救援'&&e.from===pid).length+' 次']:['参与配合','—','暂无可归属的团队事件']
    ])+
    outcomes.html+playerWindow(c,pid)+`<div class="split">${other==null?c.card('单人记录','当前仅一个席位，可查看其手牌和局后反馈。'):playerCompare(c,pid,other)}
    ${c.card('构筑偏好',`<div class="ins-layout">
      <div class="ins-meta">${fav==='held'?'每场结束仍装备，同名模块每场只计一次。':'优先玩家自认玩法，缺失时用终局分类，并列单列。'}</div>
      ${c.bars((fav==='held'?kept:pref).slice(0,6).map(([v,n])=>[fav==='held'?`<button class="ins-link" ${c.on(()=>c.go('modules',{mod:v}))}>${c.mod(v)}</button>`:c.esc(v),n,plColor(c,pid),n+' 场']))}
      <div class="between"><span class="ins-meta">${(fav==='held'?kept:pref).length} 种 · 最多显示 6 种</span>
      ${c.btn('查看构筑 '+c.icon('arrow'),()=>c.go('builds',{mod:kept[0]?.[0]}),'small')}</div></div>`,
      c.tabs('fav',[['build','玩法'],['held','留用模块']],'build'))}</div>
      <div class="grid2">
      ${c.card('玩家标记 · '+feed.length,`<div class="ins-layout"><div class="between"><span class="ins-meta">来源 · ${sourceLabel(c)}</span>
      ${c.btn('分析体验 '+c.icon('arrow'),()=>c.go('experience',{...noteSelectors,pid,rid:c.isLive?latest.id:'all',emotion:c.s.emotion||'all'}),'small')}</div><div class="ins-list">${feed.slice(0,c.s.moreTags?feed.length:4).map(({r,p,note})=>
        `<div class="between"><div><div class="row">${emotionBadge(c,note)}${sourceBadge(c,note)}<span class="ins-meta">${c.esc(p.selfBuild||p.build)}</span></div>
        <div class="ins-prose">${c.esc(note.text)}</div></div>${linkTo(c,r,p,note.t)}</div>`).join('')||'<span class="muted">此范围暂无该类标记。</span>'}</div>
        ${feed.length>4?c.btn(c.s.moreTags?'收起标记':'显示全部 '+feed.length+' 条',()=>c.set({moreTags:!c.s.moreTags}),'small'):''}</div>`,
        c.sel('emotion',[['all','全部标记'],...markTypes(c).map(t=>[t,t])],'all'))}
      ${c.card('配合对象',`<div class="ins-layout"><div class="ins-list">${!available(latest,'team')?'本局协作采集不全。':!teamPairs.length?'本场暂无其他队员。':teamPairs.map(({i,es,types})=>
        `<div class="between"><div class="ins-layout" style="gap:5px">${c.who(i)}
        <span class="ins-meta">${types.map(([t,n])=>c.esc(t)+' '+n).join(' · ')||'未记录到互动'}</span></div>
        <div class="row"><strong>${es.length} 次</strong>${c.btn('对照',()=>c.set({vsPid:i}),'small')}</div></div>`).join('')}</div>
        <div class="ins-meta">发起和接收都算参与。队友分别显示，同一事件在两人的个人页各出现一次。</div>
        <div>${c.btn('查看团队配合 '+c.icon('arrow'),()=>c.go('team',c.isLive?{rid:latest.id}:{}),'small')}</div></div>`)}
      </div>`+
      c.card('同队玩家',c.table(['玩家','成型中位',...statusNames.slice(1),'场均伤害占比','场均行动占比','场均倒地','场均扭蛋','累计爆金','发起配合',''],rollup))+
      c.card(c.esc(c.people[pid])+' · 试玩记录',c.table(['场次','日期','版本','终局标签','自认玩法','链伤主手','成型','伤害占比','行动占比','倒地','金 / 抽','回看'],history),c.badge(rows.length+' 场'))
}


const legacyExperiments='pawa.playtest-lab.experiments.v1'
const experimentFields=['title','hypothesis','change','status','check','result','scope','stamp']
function readNotes(experimentsKey){
  try{
    const parsed=JSON.parse(localStorage.getItem(experimentsKey)||'[]')
    return Array.isArray(parsed)? parsed.filter(n=>n&&typeof n.id==='string'&&experimentFields.every(k=>typeof n[k]==='string')):[]
  }catch{return []}
}
const testLabels={
  wrong:['初次错位率','%','初装错位 ÷ 所有装入，错位发生在提示之前'],
  hinted:['提示曝光率','%','展示提示 ÷ 初次错位'],
  fixed:['错位纠正率','%','成功改序 ÷ 初次错位，含自行纠正'],
  repair:['纠正用时',' 分','已纠正者装入到改序的中位时间'],
  missedFix:['未纠正就卸下','%','未纠正即卸下 ÷ 初次错位'],
  cast:['合法施法率','%','有合法施法记录 ÷ 全部装入'],
  quick:['5 分内生效率','%','5 分内命中 ÷ 装入后有完整 5 分钟观测，含提前卸下'],
  quickAll:['5 分内命中 · 全部','%','5 分内命中 ÷ 全部装入，保留短窗口作敏感性对照'],
  quickWrong:['错位后 5 分内命中','%','错位后 5 分内命中 ÷ 有完整 5 分钟观察的错位装入'],
  immediate:['同分钟或下一分钟','%','等待不超过 1 分钟的命中 ÷ 至少可观察 1 分的装入'],
  tail:['等待至少 10 分','%','等了至少 10 分钟才命中 ÷ 所有装入'],
  tooShort:['观察不足','%','有命中采集但无法观测完整 5 分钟 ÷ 所有装入，含提前命中的短窗口'],
  removed:['命中前卸下','%','有命中记录能力且未中卸下 ÷ 全部装入'],
  missed:['5 分内未生效','%','完整窗口内未中 ÷ 有完整 5 分钟观察的装入，含提前卸下'],
  never:['观察充分仍未命中','%','整局无命中 ÷ 有完整 5 分钟观察的装入，含提前卸下'],
  delay:['额外等待的命中耗时',' 分','首次命中晚于下一分钟的样本，从装入算起的中位耗时'],
  formed:['成型时间',' 分','仅统计有自报成型时间的人局，中位时间'],
  incomplete:['自报未成型比例','%','明确未成型 ÷ 明确报告成型与否，不含未评价与没回答成型问题'],
  unmarked:['已反馈未报成型','%','有其他原始反馈但未回答是否成型 ÷ 所有人局'],
  silent:['未评价','%','无原始评价与成型登记 ÷ 所有人局，补写和推断不计'],
  builds:['最终玩法',' 种','不同的终局自动标签。参照并列和玩家自认再判断偏好'],
  falls:['场均倒地',' 次','按人局平均，未采集的场次不参与'],
  fun:['场均爽点标记',' 次','每人每场的爽点条数，随来源筛选变化'],
  skill:['配合参与',' 次','每人每场作为发起方或接收方的平均次数'],
  gold:['扭蛋爆金率','%','扭蛋获得的传说模块 ÷ 扭蛋总次数']
}
function testData(c,rows,hand='all'){
  const modifiers=modSet(c),all=dropsOf(rows)
  const items=all.filter(({l})=>modifiers.has(l.name)&&l.equip!=null&&(hand==='all'||hand===l.hand))
  const castable=items.filter(x=>available(x.r,'casts'))
  const tracked=items.filter(x=>available(x.r,'chains'))
  const complete=tracked.filter(x=>completeWindow(x)),first=tracked.filter(x=>completeWindow(x,1))
  const issues=items.filter(({l})=>l.issue==='错位')
  const completedIssues=complete.filter(x=>x.l.issue==='错位')
  const fixed=issues.filter(({l})=>l.fixed!=null)
  const hits=tracked.map(({l})=>wait(l)).filter(d=>d!=null)
  const eligible=rows.filter(x=>available(x.r,'economy')&&available(x.r,'loot'))
  const draws=dropsOf(eligible).filter(({l})=>pull(l))
  const n=items.length,wrong=issues.length,rate=xs=>[xs.filter(x=>onTime(x.l)).length,xs.length]
  const evaluated=rows.filter(({r,p})=>available(r,'feedback')||formation(c,r,p)!=='未评价')
  const status=evaluated.map(({r,p})=>formation(c,r,p)),count=k=>status.filter(s=>s===statusNames[k]).length
  const samples={
    wrong:[wrong,n],hinted:[issues.filter(({l})=>l.hint!=null).length,wrong],fixed:[fixed.length,wrong],
    missedFix:[issues.filter(({l})=>l.fixed==null&&l.removed!=null).length,wrong],
    cast:[castable.filter(({l})=>l.cast!=null).length,castable.length],quick:rate(complete),quickAll:rate(tracked),quickWrong:rate(completedIssues),
    immediate:[first.filter(x=>wait(x.l)!=null&&wait(x.l)<=1).length,first.length],
    tail:[hits.filter(d=>d>=10).length,tracked.length],
    missed:[complete.filter(x=>!onTime(x.l)).length,complete.length],
    never:[complete.filter(x=>x.l.active==null).length,complete.length],
    tooShort:[tracked.length-complete.length,tracked.length],
    removed:[tracked.filter(x=>x.l.active==null&&x.l.removed!=null).length,tracked.length],
    incomplete:[count(1),count(0)+count(1)],silent:[count(3),status.length],unmarked:[count(2),status.length],
    gold:[draws.filter(({l})=>gold(l)).length,draws.length]
  }
  const lens={delay:hits.filter(d=>d>1),repair:fixed.map(({l})=>l.fixed-l.equip),formed:rows.map(x=>x.p.formed).filter(Number.isFinite),
    builds:rows.map(x=>x.p.build).filter(Boolean),falls:rows.filter(x=>available(x.r,'deaths')).map(x=>x.p.deaths.length),
    fun:rows.filter(x=>available(x.r,'feedback')||x.p.notes.length).map(x=>x.p.notes.filter(t=>t.type==='爽点').length),
    skill:rows.filter(x=>available(x.r,'team')).map(({r,p})=>r.team.filter(e=>e.from===p.id||e.to===p.id).length)}
  return {
    n:rows.length,items,issues,samples,active:hits.length,delayed:lens.delay.length,tracked:tracked.length,
    ...Object.fromEntries(Object.entries(samples).map(([k,ab])=>[k,ratio(...ab)])),
    counts:Object.fromEntries(Object.entries(lens).map(([k,v])=>[k,v.length])),
    delay:median(lens.delay), repair:median(lens.repair),formed:median(lens.formed),
    builds:lens.builds.length?new Set(lens.builds).size:null,
    falls:mean(lens.falls),fun:mean(lens.fun),skill:mean(lens.skill)
  }
}
function reportValue(x,k){
  const val=fmt(x[k],testLabels[k][1])
  const sample=x.samples[k]?.join('/')??x.counts[k]
  return val+' ('+sample+')'
}
function compareCell(a,b,key){
  const [label,unit,desc]=testLabels[key]
  return [label,reportValue(a,key),reportValue(b,key),signed(a[key],b[key],unit==='%'?' 个百分点':unit),desc]
}

function experimentEditor(c,scope,summaryText){
  const experimentsKey=c.sourceKey?legacyExperiments+'.'+c.sourceKey:legacyExperiments
  const notes=c.shared?.docs.experiments||readNotes(experimentsKey)
  const archived=!c.shared&&!c.isLive&&experimentsKey!==legacyExperiments?readNotes(legacyExperiments):[]
  const draft=c.s.draft||{}
  const editing=!!draft.id
  const defaultExp={
    title:'装备顺序提示能否缩短等待？',hypothesis:'玩家可能没有注意到修饰器作用于右侧弹体。',
    change:'在错误排列时提示修饰方向。保持伤害、耗蓝和掉落配置一致。',
    check:'四人同种子交错体验 A / B，各两人先 A 和先 B。分别记录首次错位、提示曝光、改序耗时、首次施法与五分钟命中。复核放弃、未作答、明确未成型与体验标记。',status:'待复测',result:summaryText
  }
  async function save(e){
    e.preventDefault()
    const f=e.target,data=Object.fromEntries(new FormData(f))
    const error=f.querySelector('[role="alert"]')
    if(!data.title.trim()){error.textContent='请填写实验名称。';return}
    const current=c.shared?.docs.experiments||readNotes(experimentsKey)
    const id=draft.id||String(Date.now())
    const note={...data,id,scope:draft.scope||scope,stamp:new Date().toLocaleString('zh-CN',{hour12:false})}
    try{
      const experiments=[note,...current.filter(n=>n.id!==id)]
      if(c.shared)await c.shared.save({experiments})
      else localStorage.setItem(experimentsKey,JSON.stringify(experiments))
    }
    catch(err){error.textContent=c.shared?err.message:'浏览器本地存储不可用，请先复制记录。';return}
    c.set({draft:null,newNote:false,expSaved:id})
  }
  async function removeNote(id){
    try{
      if(c.shared)await c.shared.save({experiments:notes.filter(n=>n.id!==id)})
      else localStorage.setItem(experimentsKey,JSON.stringify(readNotes(experimentsKey).filter(n=>n.id!==id)))
    }
    catch(err){if(c.shared){c.toast(err.message);return}c.set({removeError:true});return}
    c.set({removing:null,expSaved:null,removeError:false})
  }
  const open=!!c.s.draft||c.s.newNote
  const act=(txt,fn)=>c.btn(txt,fn,'small')
  const input=(label,name,placeholder='',large=false)=>`<label class="ins-entry"><span>${label}</span>${large?
    `<textarea rows="2" name="${name}" maxlength="1800" placeholder="${placeholder}">${c.esc(draft[name]||'')}</textarea>`:
    `<input name="${name}" value="${c.esc(draft[name]||'')}" placeholder="${placeholder}" maxlength="110" required>`}</label>`
  const form=`<form class="ins-layout" ${c.on(save,'submit')}>
    <div class="between"><strong>${editing?'编辑记录':'新建实验'}</strong><span class="ins-meta">${c.esc(draft.scope||scope)}</span></div>
    <div class="ins-ctrl">
      ${input('实验名称','title','例如，首个修饰模块的提示')}
      <label>当前阶段<select name="status">${['待复测','复测中','保留','继续调整','回退'].map(t=>`<option ${draft.status===t?'selected':''}>${t}</option>`).join('')}</select></label>
    </div>
    <div class="ins-ctrl">${input('待验证的假设','hypothesis','想解决怎样的体验问题？',true)}${input('唯一改动','change','哪些参数改变，哪些保持不动？',true)}</div>
    <div class="ins-ctrl">${input('观察指标','check','目标与不可牺牲的体验',true)}${input('记录与结论','result','复测现象、对局依据和下一步',true)}</div>
    <div class="between">
      <span role="alert" class="negative"></span><div class="ins-actions">
      <button type="button" class="btn small" ${c.on(()=>c.set({draft:null,newNote:false}))}>取消</button>
      <button type="submit" class="btn primary small">${c.icon('check')} 保存记录</button></div>
    </div></form>`
  const recordsHTML=notes.map(n=>`<div class="inset ins-layout"><div class="ins-note-top">
      <div class="row">${c.badge(c.esc(n.status),'blue')}<strong>${c.esc(n.title)}</strong>${c.s.expSaved===n.id?c.badge('已保存','green'):''}</div>
      <div class="row">${c.s.removing===n.id?
        act('取消',()=>c.set({removing:null,removeError:false}))+act('确认删除',()=>removeNote(n.id)):
        act('编辑',()=>c.set({draft:n,expSaved:null,removing:null}))+act('删除',()=>c.set({removing:n.id}))}</div></div>
      <span class="ins-meta">${c.esc(n.scope)} · ${c.esc(n.stamp)} ${c.esc(n.author||"")}</span>
      <div>${[['假设','hypothesis'],['改动','change'],['观察','check'],['结论','result']].filter(([,k])=>n[k]).map(([t,k])=>`<div class="ins-prose"><b>${t}　</b>${c.esc(n[k])}</div>`).join('')}</div>
    </div>`).join('')
  return c.card('实验记录 · '+notes.length,`<div class="ins-layout">
    <span class="ins-meta">${c.shared?'团队共享 · '+act('关联数值改动',()=>c.go('changes')):'仅保存在本浏览器当前数据源'}，记录不会改变游戏配置。</span>
    ${archived.length?`<details><summary>旧版实验档案 · ${archived.length} 条</summary>${archived.map(n=>`<div class="inset ins-prose">${experimentFields.map(k=>c.esc(n[k])).join(' · ')}</div>`).join('')}</details>`:''}
    ${c.s.removeError?'<div class="negative" role="alert">无法更新本地存储。</div>':''}
    ${open?form:recordsHTML||'<div class="inset muted">尚未填写实验记录。用当前对照数据起草，或从空白记录开始。</div>'}
  </div>`,open?'':`<div class="row">${act('用对照数据起草',()=>c.set({draft:defaultExp,expSaved:null}))}
    ${c.btn(c.icon('plus')+' 空白记录',()=>c.set({newNote:true,draft:null,expSaved:null}),'small')}</div>`)
}

function hintStages(c,a,b){
  const group=(x,name,exposed)=>{
    const ls=x.issues.map(e=>e.l).filter(l=>(l.hint!=null)===exposed)
    const n=ls.length
    const count=fn=>ls.filter(fn).length
    const measure=fn=>n?count(fn)+' / '+n+' · '+c.pct(count(fn),n):'—'
    const after=(l,k)=>l[k]!=null&&l[k]>=(exposed?l.hint:l.equip)
    return [name,n,measure(l=>after(l,'fixed')),fmt(median(ls.filter(l=>after(l,'fixed')).map(l=>l.fixed-(exposed?l.hint:l.equip))),' 分'),
      measure(l=>after(l,'cast')),measure(l=>after(l,'active')),measure(l=>l.active==null&&l.removed!=null)]
  }
  return c.card('装错之后 · 提示与自行纠正',`<div class="ins-layout">
    ${c.table(['初次错位','应提示','已改序','至改序中位','合法施法','有效命中','未命中即卸下'],[
      group(a,'A · 无提示',false),group(b,'B · 未曝光',false),group(b,'B · 已曝光',true)
    ])}
    <div class="ins-meta">每行以该组错位数为分母。已曝光组从显示提示开始计时，其余从装入开始。按分钟记录，同分钟先后不可区分。未曝光组可能先自行修正，直接比较两组会混入选择偏差。缺蓝不计入应提示。</div>
  </div>`)
}
function liveVersions(c){
  const source=c.s.allTests?c.all:c.runs
  const labels=[...new Set(source.map(r=>r.version||'未知版本'))]
  const groups=labels.map(key=>{
    const runs=source.filter(r=>(r.version||'未知版本')===key),xs=records(runs)
    return {key,runs,n:xs.length,stats:testData(c,xs),coverage:['chains','casts','feedback','economy'].map(k=>runs.filter(r=>available(r,k)).length)}
  })
  const keys=['quick','cast','formed','incomplete','silent','unmarked','gold']
  const headers=['版本','场次','人局','链路场次','施法场次','原始反馈场次','经济场次',...keys.map(k=>testLabels[k][0])]
  const groupRows=groups.map(x=>[x.key,x.runs.length,x.n,...x.coverage,...keys.map(k=>reportValue(x.stats,k))])
  const rows=source.map(r=>{const a=testData(c,records([r]))
    return [r.id,r.version,r.minutes,a.n,...keys.map(k=>reportValue(a,k))]})
  const runHeads=['场次','版本','末刻（分）','人局',...keys.map(k=>testLabels[k][0])]
  c.exportData([headers,...groupRows,[],runHeads,...rows,[],['指标','口径'],...keys.map(k=>[testLabels[k][0],testLabels[k][2]])])
  const scope='实机 · '+labels.join(' / ')+' · '+source.length+' 场'
  const toggle=`<label class="ins-include"><input type="checkbox" ${c.s.allTests?'checked':''} ${c.on(e=>c.set({allTests:e.target.checked}),'change')}>${c.shared?'本页所有实机场次':'用全部实机场次'}</label>`
  const controls=c.card('实机版本与采集覆盖',`<div class="ins-layout">
    <div class="ins-meta">实机按游戏版本分组。没有分配实验条件或明确匹配种子时不推断 A/B 效果。前两项比率只看修饰器，有效命中不含客户端接触估算。席位号只在单场内有效。各项覆盖数按已采集相应事件的场次计，缺资料用 — 标记。</div>
    ${c.table(headers,groupRows.map(row=>row.map(c.esc)))}
    <details><summary>展开统计口径与缺失处理</summary>${c.table(['指标','口径'],keys.map(k=>[testLabels[k][0],testLabels[k][2]]))}</details></div>`,toggle)
  const editor=experimentEditor(c,scope,'')
  const open=c.s.draft||c.s.newNote||c.s.expSaved
  return css+controls+(open?editor:'')+
    c.card('逐场核对 · '+source.length,pageBox(c,'realPage',rows,xs=>c.table([...runHeads,'查看'],xs.map(row=>[...row.map(c.esc),c.btn('体验',()=>c.go('experience',{rid:row[0]}),'small')]))))+(open?'':editor)
}
function pairDiagnostics(c,pairs,pid,hand,focus){
  const rows=[]
  for(const pair of pairs){
    const [a,b]=['A','B'].map(ver=>pair.find(r=>r.version===ver))
    for(const p of a.players){
      if(pid!=='all'&&pid!==p.id)continue
      const q=playerAt(b,p.id)
      if(!q)continue
      const start=(player,key)=>player.minutes[0]?.[key]?.join(' → ')||''
      for(const [h,key] of [['左手','left'],['右手','right']]){
        if(hand!=='all'&&hand!==h)continue
        const as=testData(c,[{p,r:a}],h),bs=testData(c,[{p:q,r:b}],h)
        const handA=start(p,key),handB=start(q,key)
        const end=Math.min(a.minutes,b.minutes)
        const options=player=>player.loot.filter(l=>l.source==='Boss'&&l.t<=end).map(l=>l.t+'′ '+(l.offers||[]).slice().sort().join('/')).join('|')
        const common=stats=>{
          const items=stats.items.filter(x=>completeWindow(x)&&x.l.equip+5<=end)
          const hits=items.filter(x=>onTime(x.l)).length
          return hits+' / '+items.length+'（'+fmt(ratio(hits,items.length),'%')+'）'
        }
        const x=options(p),y=options(q)
        const delta=as[focus]!=null&&bs[focus]!=null?bs[focus]-as[focus]:null
        rows.push({a,b,p,q,h,delta,handA,handB,end,earlyA:common(as),earlyB:common(bs),offersA:x,offersB:y,same:!!handA&&handA===handB,candidates:x&&y?(x===y?'相同':'不同'):'无成对候选',as:reportValue(as,focus),bs:reportValue(bs,focus)})
      }
    }
  }
  const filter=[['all','所有对照'],['same','仅相同起手'],['opposite','B 值更低'],['higher','B 值更高'],['equal','A/B 相同'],['short','缺有效样本']]
  const view=chosen(c.s.pairLens,filter)
  const chosenRows=rows.filter(x=>view==='all'||view==='same'&&x.same||view==='opposite'&&x.delta!=null&&x.delta<0||view==='higher'&&x.delta>0||view==='equal'&&x.delta===0||view==='short'&&x.delta==null)
  const head=['种子','玩家','手别','起手 A','起手 B','首领候选','A','B','B 减 A','共同观察至','同期 5 分内命中 A','同期 5 分内命中 B']
  const cells=x=>[x.a.seed,x.p.name,x.h,x.handA,x.handB,x.candidates,x.as,x.bs,fmt(x.delta,testLabels[focus][1]==='%'?' 个百分点':testLabels[focus][1]),tm(x.end),x.earlyA,x.earlyB]
  const html=c.card('同一种子 × 玩家 × 手别 · '+testLabels[focus][0],
    `<div class="ins-layout"><div class="ins-meta">同一侧起手相同 ${rows.filter(x=>x.same).length} / ${rows.length}。A / B 与差值为各自全局数据。同期 5 分内命中仅纳入在较短对局结束前装入且能再观察 5 分钟的修饰器。首领候选也只比较同期各次奖励，不比较排序。地图相同不保证起手、掉落、战果或熟练度相同。候选明细见导出。</div>
      ${pageBox(c,'lensPage',chosenRows,xs=>c.table([...head,'核对'],xs.map(x=>[...cells(x).map(c.esc),c.btn('看两场',()=>c.go('compare',{slots:x.a.id+':'+x.p.id+':0,'+x.b.id+':'+x.q.id+':0',align:'start',dt:0}),'small')])))} </div>`,c.sel('pairLens',filter,'all'))
  return {html,csv:[[],['同一种子同人同手',testLabels[focus][0],new Map(filter).get(view)],[...head,'同期候选 A','同期候选 B'],...chosenRows.map(x=>[...cells(x),x.offersA,x.offersB])]}
}
export function versions(c){
  if(c.shared&&!c.runs.length)return css+experimentEditor(c,'团队复测','')
  if(c.isLive)return liveVersions(c)
  const keys=Object.keys(testLabels)
  const focus=keys.includes(c.s.testFocus)?c.s.testFocus:'quick'
  const players=actorOpts(c,c.s.allTests?c.all:c.runs),pid=chosen(c.s.testPid,players)
  const hands=[['all','双手合计'],['左手','左手'],['右手','右手']]
  const hand=chosen(c.s.testHand,hands)
  const source=c.s.allTests?c.all:c.runs
  const seeds=[...new Set(source.map(r=>r.seed))]
  const pairs=seeds.map(seed=>source.filter(r=>r.seed===seed).sort((x,y)=>x.id-y.id)).filter(rs=>new Set(rs.map(r=>r.version)).size===2)
  const scope=c.s.paired?pairs.flat():source
  const A=scope.filter(r=>r.version==='A'),B=scope.filter(r=>r.version==='B')
  const data=(runs,i=pid,h=hand)=>testData(c,records(runs,i==='all'?null:i),h)
  const a=data(A),b=data(B)
  const outcomes=outcomeTable(c,[{title:'A',rows:records(A,pid==='all'?null:pid),items:a.items},{title:'B',rows:records(B,pid==='all'?null:pid),items:b.items}])
  const valid=A.length&&B.length
  const desc=`版本 A ${A.length} 场 · 版本 B ${B.length} 场 · ${pairs.length} 对种子`
  const scopeLabel=[desc,new Map(players).get(pid),new Map(hands).get(hand),sourceLabel(c),scope.map(idText).join(' ')].join(' · ')
  const results=keys.map(k=>compareCell(a,b,k))
  const editorTop=c.s.draft||c.s.newNote||c.s.expSaved
  const summaryText=results.filter((_,i)=>['wrong','fixed','repair','quick','missed'].includes(keys[i])).map(([label,u,v])=>label+' '+u+' → '+v).join('，')
  const opts=keys.map(k=>[k,testLabels[k][0]])
  const handMetric=keys.indexOf(focus)<keys.indexOf('formed')?focus:'quick'
  const matched=c.people.filter((_,i)=>pid==='all'||i===pid).flatMap(n=>{
    const i=c.people.indexOf(n)
    return hands.slice(1).filter(([h])=>hand==='all'||h===hand).map(([h])=>{
      const left=data(A,i,h),right=data(B,i,h)
      const vals=compareCell(left,right,handMetric)
      return [n,h,...vals.slice(1,4),left.items.length+' / '+right.items.length]
    })
  })
  const paired=pairs.map(rs=>{
    const x=rs.find(r=>r.version==='A'),y=rs.find(r=>r.version==='B')
    const left=data([x]),right=data([y])
    const [,l,r,diff]=compareCell(left,right,focus)
    const delta=left[focus]==null||right[focus]==null?null:right[focus]-left[focus]
    const end=Math.min(x.minutes,y.minutes)
    const common=stats=>{
      const eligible=stats.items.filter(o=>completeWindow(o)&&o.l.equip+5<=end)
      return [eligible.filter(o=>onTime(o.l)).length,eligible.length]
    }
    const ca=common(left),cb=common(right)
    return {x,y,delta,ca,cb,values:[x.seed,rs.map(r=>r.version).join(' → '),idText(x)+' · '+l,idText(y)+' · '+r,diff,tm(x.minutes)+' / '+tm(y.minutes),ca.join(' / '),cb.join(' / ')]}
  })
  const pairCount=f=>paired.filter(x=>x.delta!=null&&f(x.delta)).length
  const direction=[['B 值更低',pairCount(d=>d<0),'var(--blue)'],['相同',pairCount(d=>d===0),'var(--muted)'],['B 值更高',pairCount(d=>d>0),'var(--accent)'],['缺有效样本',paired.filter(x=>x.delta==null).length,'var(--line)']]
  const delta=k=>signed(a[k],b[k],testLabels[k][1]==='%'?' 个百分点':testLabels[k][1])
  const waits=[...a.items,...b.items].sort((x,y)=>(wait(y.l)??-1)-(wait(x.l)??-1))
  const seedOpts=[['all','全部种子'],...[...new Set(scope.map(x=>x.seed))].map(n=>[n,'种子 '+n])]
  const seed=chosen(c.s.rawSeed,seedOpts)
  const diagnostics=pairDiagnostics(c,pairs,pid,hand,handMetric)
  const filters=[['all','全部装入'],['wrong','初装错位'],['mana','初装缺蓝'],['exposed','已曝光'],['ignored','曝光未纠正'],['removed','未命中就卸下'],['slow','等待至少 10 分'],['done','已生效'],['never','未命中'],['short','观察不足 5 分'],['complete','完整 5 分钟'],['delayed','首中晚于下一分钟'],['enough','观察满 5 分仍无命中']]
  const filter=chosen(c.s.testFilter,filters)
  const list=waits.filter(({r,l,p})=>(seed==='all'||r.seed===seed)&&({
    all:true,wrong:l.issue==='错位',mana:l.issue==='缺蓝',exposed:l.hint!=null,ignored:l.hint!=null&&l.fixed==null,
    removed:l.active==null&&l.removed!=null,slow:wait(l)>=10,done:l.active!=null,never:l.active==null,
    short:!completeWindow({r,p,l}),complete:completeWindow({r,p,l}),delayed:wait(l)>1,enough:l.active==null&&completeWindow({r,p,l})
  })[filter])
  const toggle=(key,title)=>`<label class="ins-include"><input type="checkbox" ${c.s[key]?'checked':''} ${c.on(e=>c.set({[key]:e.target.checked}),'change')}>${title}</label>`
  const kpi=k=>[testLabels[k][0]+'变化',delta(k),fmt(a[k],testLabels[k][1])+' → '+fmt(b[k],testLabels[k][1])]
  const groupKeys=['玩家','手别','A','B','变化','装入 A / B']
  const pairKeys=['地图种子','试玩顺序','A','B','变化','时长 A / B','同期 5 分内命中 A','同期 5 分内命中 B']
  const pooled=k=>{
    const n=total(paired,x=>x[k][0]),d=total(paired,x=>x[k][1])
    return fmt(ratio(n,d),'%')+'（'+n+' / '+d+'）'
  }
  const focusName=testLabels[focus][0]
  const handName=testLabels[handMetric][0]
  const rawLabel=new Map(filters).get(filter)+' · '+new Map(seedOpts).get(seed)
  const short=waits.filter(({l,r})=>l.equip>r.minutes-5).length
  const rawView=xs=>c.table(['场次','玩家','实例','手别','装入','障碍','曝光','纠正','合法施法','首中','等待','卸下','回看'],xs.map(({r,p,l})=>[
    idText(r)+' · '+r.version,c.who(p.id),c.btn(c.mod(l.name),()=>c.go('life',{uid:l.uid}),'small'),l.hand,tm(l.equip),
    l.issue?c.badge(l.issue,l.issue==='错位'?'orange':'blue'):'—',tm(l.hint),tm(l.fixed),tm(l.cast),tm(l.active),
    l.active==null?c.badge(unmet({r,p,l}),'orange'):fmt(wait(l),' 分'),tm(l.removed),`<div class="row">${linkTo(c,r,p,l.hint??l.equip,l.hint==null?'装入':'提示')}${pins(c,r,p,l.hint??l.equip)}</div>`]))
  c.exportData([['实际对照范围',scopeLabel],['指标','A · '+A.length+' 场','B · '+B.length+' 场','B 减 A','口径'],...results,...outcomes.csv,
    [],['同种子',focusName],...direction.map(([label,n])=>[label,n]),pairKeys,...paired.map(v=>v.values),
    [],['玩家与手别',handName],groupKeys,...matched,...diagnostics.csv,
    [],['实例筛选',rawLabel],['场次','版本','种子','玩家','实例','修饰器','手别','装入','障碍','提示','纠正','合法施法','首次命中','等待','卸下','完整5分钟','未命中状态','首次机会','结果'],
    ...list.map(x=>{
      const {r,p,l}=x,{first,index}=equipOutcome(x)
      return [r.id,r.version,r.seed,p.name,l.uid,l.name,l.hand,l.equip,l.issue,l.hint,l.fixed,l.cast,l.active,wait(l),l.removed,completeWindow(x)?'是':'否',unmet(x),first?.t,outcomeLabels[index]]
    })])
  return css+`<div class="ins-filter ins-layout"><div class="between"><div class="row">${c.badge('A · 原装配提示','blue')}${c.icon('arrow')}${c.badge('B · 增加错位提示','orange')}</div><span class="ins-meta">${desc}</span></div>
    <div class="between"><div class="row">${c.sel('testPid',players,'all')}${c.sel('testHand',hands,'all')}${toggle('paired','只看同种子配对')}</div>
    ${toggle('allTests','用全部场次对照')}</div></div>`+
    (!valid?`<div class="between inset"><span>当前范围没有同时覆盖 A 和 B，变化不可计算。</span>
      ${c.btn('从全部场次补齐对照',()=>c.set({allTests:true}),'small')}</div>`:'')+
    c.stats(['wrong','repair','quick','missed'].map(kpi))+
    (editorTop?experimentEditor(c,scopeLabel,summaryText):'')+
    outcomes.html+hintStages(c,a,b)+
    c.card('版本对照 · A '+a.n+' 人局 / B '+b.n+' 人局',`<div class="ins-layout"><div class="ins-meta">上半表按修饰器装入记录统计。下半表按玩家整局统计，不受手别筛选影响。括号内为分子 / 分母或有效样本数。</div>
      ${c.table(['装配与命中','版本 A','版本 B','B 减 A','统计口径'],results.slice(0,keys.indexOf('formed')))}
      <div class="ins-meta">模拟每分钟先战斗、后装配，通常最快下一分钟命中。主要指标排除 ${short} 次距终局不足 5 分钟的装入，保留提前卸下者。全样本单列对照。等待中位只看额外等待后命中的样本。</div>
      ${c.table(['整局表现','版本 A','版本 B','B 减 A','统计口径'],results.slice(keys.indexOf('formed')))}
      <div class="ins-meta">标记来源 · ${sourceLabel(c)}。同一批人重复试玩，地图相同也无法排除掉落、上手顺序和熟练度的影响。模拟差异仅用于检查分析方法。</div></div>`,
      c.s.draft||c.s.newNote?'':c.btn(c.icon('plus')+' 新建实验',()=>c.set({newNote:true,draft:null,expSaved:null}),'small primary'))+
    (!editorTop?experimentEditor(c,scopeLabel,summaryText):'')+
    c.card('同种子配对 · '+pairs.length+' 对',`<div class="ins-layout">
      ${paired.length?`<div class="ins-layout" style="gap:8px"><div style="display:flex;border-radius:6px;overflow:hidden;height:10px">${direction.map(([,n,color])=>`<i style="width:${100*n/paired.length}%;background:${color}"></i>`).join('')}</div>
        <div class="between">${direction.map(([name,n,color])=>`<span class="row"><i style="height:8px;width:8px;border-radius:50%;background:${color}"></i>${name} <b>${n} 对</b></span>`).join('')}</div></div>`:''}
      <span class="ins-meta">先 A ${pairs.filter(rs=>rs[0].version==='A').length} 对 · 先 B ${pairs.filter(rs=>rs[0].version==='B').length} 对。每个种子权重相同，按原始值判断方向。点击查看该种子的装入记录。</span>
      <span class="ins-meta">其中 ${paired.filter(v=>v.x.minutes!==v.y.minutes).length} 对时长不同。按每对较短场次截断、保留完整 5 分钟后，按装入计的同期命中率为 A ${pooled('ca')}，B ${pooled('cb')}。同一张表的变化列仍按所选指标及两局各自的全程计算。</span>
      ${pageBox(c,'pairPage',paired,entries=>c.table([...pairKeys,''],entries.map(({x,values})=>[...values,
        c.btn('查实例',()=>{c.set({rawSeed:x.seed,testFilter:'all',samplePage:0});globalThis.document?.getElementById('ins-samples')?.scrollIntoView({block:'center'})},'small')])))}
      </div>`,c.sel('testFocus',opts,'quick'))+
    c.card('同一玩家 × 同一只手 · '+handName,(focus===handMetric?'':'<div class="ins-meta">整局指标无法拆到左右手，此处改看 5 分内生效率。</div>')+c.table([...groupKeys,''],matched.map(([n,h,...vals])=>[c.who(c.people.indexOf(n)),h,...vals,
      c.btn('个人档案',()=>c.go('players',{pid:c.people.indexOf(n)}),'small')])) ,c.badge('按选中场次汇总'))+
    diagnostics.html+`<div id="ins-samples">${c.card('修饰器装入记录 · '+list.length,`<div class="ins-layout"><span class="ins-meta">${c.esc(rawLabel)} · 时刻均为局内分钟，首中表示首次有效命中。点击模块名打开该件实物的去向。</span>
      ${pageBox(c,'samplePage',list,rawView,10)}</div>`,
      `<div class="row">${c.sel('rawSeed',seedOpts,'all')}${c.sel('testFilter',filters,'all')}</div>`)}</div>`
}

function chineseNum(n){
  if(n){
    const digit = c => '零一二三四五六七八九'.indexOf(c==='两'?'二':c)
    if(/^\d+$/.test(n)) return Math.max(1, +n)
    const [a,b]=n.split('十')
    if(b!==undefined) return Math.max(1,10*(a?digit(a):1)+(b?digit(b):0))
    return Math.max(1,digit(n))
  }
  return 0
}
function recentCount(q){
  const n=q.match(/(?:最近|近|过去|前)\s*([0-9一二两三四五六七八九十]+)\s*[局场]/)?.[1]
  if(n)return chineseNum(n)
  return /最近一|最后一|昨晚|昨天|最新一/.test(q)?1:0
}

const questions=[
  '最近一场最值得复盘的是什么？','主角光环拿到后多久才生效？','哪种组合少见又值得尝试？','谁帮队友最多？',
  '最常因为什么倒地？','全队的爽点集中在什么时候？','爆金后有多少真正用上？','B 版提示缩短等待了吗？',
  '有多少人局没成型？','哪些时刻属于倒地恢复？','谁最容易拿到金卡却打不出来？','缺钱后多久能买到？','有哪些问卷反馈？','哪次联动改变了首领战结果？'
]
function giftAnswer(c,q,runs,players,named,out){
  if(!named&&/把.{1,14}(?:送|转给|赠)/.test(q))return out('无法确认模块','没有识别到所问模块的名称。','需要目录里的模块名才能核对实物去向，可以使用下方的赠物问题。',[],'team','查看赠物')
  const events=runs.flatMap(r=>r.team.filter(e=>e.type==='赠物'&&(!named||e.mod===named)).map(e=>({r,e})))
  const gifts=events.filter(({e})=>{
    if(!players.length)return true
    if(players.length>1)return players.includes(e.from)&&players.includes(e.to)
    const i=players[0],name=c.people[i]
    if(q.includes('给'+name)||q.includes('给了'+name)||q.includes(name+'收到')||/谁.*(?:送|给|赠)/.test(q))return e.to===i
    if(/给谁|给了谁|送出|转给|送走|送了|把.+送/.test(q))return e.from===i
    return [e.from,e.to].includes(i)
  })
  const title=(named||'赠物')+' · 跨玩家去向'
  if(!gifts.length){
    const held=named?dropsOf(records(runs)).filter(({l})=>l.name===named):[]
    const proof=held.slice(0,3).map(({r,p,l})=>({r,p,t:l.t,text:`${l.name} · ${l.uid} · ${l.source}获得 · ${l.sent==null?'没有转赠':tm(l.sent)+' 转赠'}`}))
    const elsewhere=runs.length===1?runs[0].team.filter(e=>e.type==='赠物'&&(!players.length||players.includes(e.from))).slice(0,3)
      .map(e=>c.people[e.from]+' → '+c.people[e.to]+'（'+e.mod+'）').join('，'):''
    return out(title,`当前范围内没有匹配的${named||''}转赠记录，无法确认接收者。`+(elsewhere?'该场实际赠物示例有 '+elsewhere+'。':''),
      '核对赠出方、接收方与实例编号。下方只列出该模块的持有人记录，不能据此推定转赠。',proof,'team','查看团队')
  }
  const facts=gifts.map(({r,e})=>{
    const from=playerAt(r,e.from),to=playerAt(r,e.to)
    const sent=e.uid&&from?.loot.find(l=>l.uid===e.uid&&l.sent===e.t)
    const got=e.uid&&to?.loot.find(l=>l.uid===e.uid&&l.giftFrom===e.from&&l.t===e.t)
    const route=`${idText(r)} ${e.t}′，${seat(c,r,e.from)}把${e.mod}送给了${seat(c,r,e.to)}`
    const use=got?got.equip==null?'接收后没有装入':tm(got.equip)+' 装入'+got.hand+'，'+(got.active==null?unmet({r,p:to,l:got}):tm(got.active)+' 首次命中'):'缺接收方实例记录，无法判断是否装入'
    return {r,e,from,to,got,sent,route,use}
  })
  const used=facts.filter(x=>x.got?.active!=null).length
  const known=facts.filter(x=>x.got&&x.sent)
  const list=facts.slice(0,3)
  const body=list.map(x=>x.route+'，'+x.use+'。').join('\n')+(facts.length>1?`\n共 ${facts.length} 笔赠物，已核对双方 ${known.length} 笔，接收后有命中记录 ${used} 笔。`:'')
  const evidence=list.flatMap(({r,e,from,to,got,sent,route,use})=>[
    {r,p:from,t:e.t,text:route+(sent?' · '+e.uid:' · 缺赠出方实例')},
    {r,p:to,t:got?.active??got?.equip??e.t,text:use}
  ]).filter(x=>x.p)
  return out(title,body,'按同一场的赠物事件、实例编号和接收记录核对。接收者的命中不能算给赠出者，双方各持有一次也只生成一件实物。',
    evidence,known.length?'life':'team',known.length?'查看首件实物':'查看赠物',known.length?{uid:known[0].e.uid}:{})
}
function bossAnswer(c,q,runs,players,boss,out){
  const tries=runs.flatMap(r=>r.bosses.filter(b=>!boss||b.name===boss).map(b=>({r,b})))
  const losses=tries.filter(x=>x.b.win===false)
  const reasons=keyCount(losses.map(x=>x.b.reason||'缺终止原因'))
  const reasonText=reasons.map(([reason,n])=>reason+' '+n+' 次').join('，')
  const lossOnly=/失败|团灭|没过|没打过|输|超时|翻车/.test(q)
  const wins=tries.filter(x=>x.b.win===true)
  const shown=lossOnly?losses:[...losses,...wins]
  const evidence=shown.slice(0,8).map(({r,b})=>({r,p:playerAt(r,players[0])||r.players[0],t:b.t,text:`${b.name} · ${b.win?'击败':'失败'} · ${b.reason||'缺终止原因'} · ${fmt(b.seconds,' 秒')} · 存活 ${b.alive??'未知'} 人 · 敌方剩余 ${fmt(b.remain,'%')}`}))
  const title=(boss||'首领')+' · 结束原因'
  const answer=tries.length?`按全队结算，共挑战 ${tries.length} 次，击败 ${wins.length} 次，失败 ${losses.length} 次，结局未知 ${tries.length-wins.length-losses.length} 次。`:'没有对应的首领结算。'
  const timeouts=losses.filter(x=>x.b.reason?.includes('超时')&&x.b.alive>0)
  const detail=losses.length?'失败记录包括'+reasonText+'。'+(timeouts.length?'仍有队员存活的超时局为 '+[...new Set(timeouts.map(x=>idText(x.r)))].join('、')+'。':''):''
  return out(title,answer+detail,'以首领战结束原因判断团灭或超时。单人倒地和末段存活人数只能作旁证。回看定位到所选队员或队伍首个席位的结算时刻。',evidence,'monsters','查看关卡')
}
function markAnswer(c,q,rows,players,out){
  const type=/挫败|无聊|难受|卡住/.test(q)?'挫败':/爽/.test(q)?'爽点':markTypes(c).find(t=>q.includes(t))
  const source=sources(c).find(k=>q.includes(k))
  const matches=x=>(!type||x.note.type===type)&&(!source||x.note.source===source)
  const {periods,period,size}=intervals(rows.map(x=>x.r))
  const marks=tagsOf(rows).filter(matches)
  const hidden=rows.flatMap(({r,p})=>c.notesAll(r.id,p.id)).filter(note=>matches({note})).length-marks.length
  const periodsByCount=keyCount(marks.map(x=>period(x.note.t)))
  const top=periodsByCount[0]
  const examples=marks.filter(x=>period(x.note.t)===top?.[0]).slice(0,4)
  const origins=keyCount(marks.map(x=>x.note.source)).map(([n,k])=>n+' '+k+' 条').join('，')
  const result=top?`共 ${marks.length} 条，${origins}。按 ${size} 分钟分段，${periodsByCount.filter(x=>x[1]===top[1]).map(([i])=>periods[i][1]).join('、')}最多，每段 ${top[1]} 条。`:'该范围没有相应标记。'
  return out((type||'全部标记')+'分布 · '+sourceLabel(c),result+(hidden?'来源筛选另排除了 '+hidden+' 条，切换顶部来源可核对。':''),
    '按标记条数统计，一人一场可有多条。推断需玩家核实，缺少标记也不能视为没有感受。',examples.map(x=>({r:x.r,p:x.p,t:x.note.t,text:x.note.source+' · '+x.note.type+' · '+x.note.text})),
    'experience','查看体验分布',{...noteSelectors,rid:new Set(rows.map(x=>x.r.id)).size===1?rows[0].r.id:'all',pid:players.length===1?players[0]:'all',emotion:type||'all'})
}
function traceFacts(c,x){
  const {r,p,l}=x
  const choice=p.choices?.find(v=>v.uid===l.uid),def=c.mods.find(m=>m.name===l.name)
  const budget=l.budget??choice?.budget,price=l.mana??choice?.mana
  const excess=Number.isFinite(budget)&&Number.isFinite(price)&&price>budget
  const blocked=Number.isFinite(budget)&&def?.type==='弹体'&&Number.isFinite(def.cost)&&def.cost>budget
  const span=l.equip==null?0:Math.max(0,(l.removed??r.minutes)-l.equip)
  const horizon=l.equip==null?0:Math.min(span,15)
  const chain=l.equip==null?[]:p.chains.filter(h=>h.t>=l.equip&&h.t<=l.equip+horizon&&h.hand===l.hand)
  const samples=chain.filter(h=>h.uids?.includes(l.uid))
  const other=chain.filter(h=>h.t>l.equip)
  const observed=available(r,'chains')&&horizon>0&&completeWindow(x,horizon)
  const noHand=observed&&!other.length
  const cost=Number.isFinite(budget)?'整链 '+(price??'未知')+' / 法力上限 '+budget:'缺装入时法力上限'
  const tries=l.equip==null?[]:(p.attempts||[]).filter(a=>a.hand===l.hand&&a.t>=l.equip&&a.t<=(l.active??l.removed??r.minutes)&&
    (a.uids?.includes(l.uid)||a.skipped?.includes(l.uid)))
  const setbacks=keyCount(tries.map(a=>{
    const skipped=a.skipped?.indexOf(l.uid)??-1
    if(!a.opportunities)return '无出手机会'
    if(skipped>=0)return a.reasons?.[skipped]||'跳过该件'
    if(!a.count)return a.reason||'未施放'
    if(a.hit===false)return '施放未命中'
    return ''
  }).filter(Boolean))
  const route=l.equip==null?(l.sent!=null?'转赠':'未装入'):l.issue==='错位'?'修饰错位':blocked?'弹体自身超限':excess||l.issue==='缺蓝'?'整链法力不足':l.empty!=null&&l.active==null?'次数耗尽':l.cast!=null&&l.active==null?(available(r,'chains')?'有施放未见命中':'有施放，命中未归属'):!completeWindow(x)&&l.active==null?'观察不足':onTime(l)?'已快速命中':'缺直接证据'
  const anchor=l.equip??l.t,reason=choice?.reason||l.reason
  const parts=[idText(r)+' '+p.name+' · '+l.name+' '+l.uid,
    tm(l.t)+' '+l.source+'获取',l.equip==null?(reason||route):tm(l.equip)+' 装入'+l.hand,
    cost,blocked?'裸弹 '+def.cost+' 超出 '+fmt(def.cost-budget)+' 点':route]
  if(excess&&def?.type==='弹体'&&!blocked&&Number.isFinite(def.cost))parts.push('裸弹 '+def.cost+' 可负担')
  if(tries.length){
    const detail=setbacks.map(([k,n])=>k+' '+n).join('，')
    parts.push('至首击或记录截止，与该件关联的施放记录 '+tries.length+' 条'+(detail?'（'+detail+'）':''))
    if(r.live&&tries.some(a=>a.hits>0))parts.push('客户端估计接触 '+total(tries,a=>a.hits||0)+' 次，未确认有效伤害')
  }
  if(l.hint!=null)parts.push(tm(l.hint)+' 提示')
  if(l.fixed!=null)parts.push(tm(l.fixed)+' 修正')
  if(l.cast!=null)parts.push(tm(l.cast)+' 首次合法施放')
  if(l.active!=null)parts.push(tm(l.active)+' 首次命中'+(wait(l)==null?'':'（装入后 '+wait(l)+' 分钟）'))
  else if(l.equip!=null)parts.push(unmet(x))
  if(l.removed!=null)parts.push(tm(l.removed)+' 卸下')
  if(l.uses!=null)parts.push('初始次数 '+l.uses+'，剩余 '+(l.leftUses??'未知')+(l.empty!=null?'，'+tm(l.empty)+' 耗尽':''))
  if(noHand)parts.push('随后 '+horizon+' 分钟该手无命中记录')
  else if(samples.length)parts.push('实发手序 '+samples[0].names.join(' → '))
  if(!available(r,'chains'))parts.push('本局缺少可归属到实物的命中链')
  return {...x,cost,blocked,excess,anchor,noHand,route,span,setbacks,desc:parts.join(' · ')}
}
function nextTest(f){
  if(!available(f.r,'chains'))return '核对出手和客户端接触记录，后续用双方可归属的实物编号和有效伤害核验首击。接触估算不计入命中率。'
  if(f.l.equip==null)return '固定稀有度和价格，只改一次重选机会，记录保留原搭配、想换但受阻和主动回切。'
  if(f.route==='修饰错位')return '保持起手和法力相同，交替有无方向提示。比较曝光、改序、首个合法施放及放弃，别把首次错位率归给事后提示。'
  if(f.blocked)return '复现相同手牌，只增加裸弹超限预览和保留旧手的选项，核对首次出手、该手空转分钟及玩家是否预料到后果。'
  if(f.excess||f.l.issue==='缺蓝')return '保持弹体、手序和战况一致，分别核对整链预算与真实命中链。部分修饰可能被跳过，不能凭总耗蓝断言整手失效。'
  if(f.route==='次数耗尽')return '对照初始与剩余次数、消耗和返还，核对最后一发与主动留给首领的意图。'
  if(f.route==='观察不足')return '等长观察到装入后第 5 分钟，时间不足单列，提前卸下要记录主动原因。'
  return '回看首次尝试时的法力、目标、消耗次数和手序。只有时间相邻时无法判断因果，需在相同战况下单独改一项。'
}
function moduleAnswer(c,q,items,named,out,all){
  if(!items.length)return out(named+' · 未观察到','当前筛选下找不到对应的获取记录。','核对场次、昵称、实物编号和采集覆盖。',[],'modules','查看模块',{mod:named})
  const age=x=>x.l.equip==null?-1:wait(x.l)??x.span
  const facts=items.map(x=>traceFacts(c,x))
  const threshold=q.match(/等(?:待)?了?\s*(\d+)\s*分/)
  const ranked=facts.slice().sort((a,b)=>age(b)-age(a))
  const target=(threshold&&ranked.find(x=>wait(x.l)===Number(threshold[1])))||ranked[0]
  const mismatch=threshold&&Number(threshold[1])!==wait(target.l)?'问题所述等待与本次选中记录不一致。':''
  const notKnown=!available(target.r,'chains')
  const reason=target.l.equip==null?'该玩家未装入它，备选方案的费用不能证明实战受阻。':target.blocked?'装入时连弹体本身也超过法力上限，修正顺序仍不能解决当时的预算缺口。':
    target.l.issue==='错位'?'初装顺序有误，提示曝光与实际纠正分开记录。':target.excess?'整链超出预算。能否降级出手要看实际手序。':
    target.l.issue==='缺蓝'?'初装记录显示缺蓝，需核实后续每次尝试。':target.route==='缺直接证据'&&!target.setbacks.length?'记录无法解释全部等待，需核对逐次出手。':''
  const compared=all.filter(o=>o.l.uid!==target.l.uid&&o.l.equip!=null&&onTime(o.l))
  const alternate=compared.find(x=>x.l.name===named)||compared.find(x=>x.l.hand===target.l.hand&&x.p===target.p)
  const ev=[{...target,t:target.anchor,text:'观察 · '+target.desc}]
  if(target.l.active!=null&&target.l.active!==target.anchor)ev.push({...target,t:target.l.active,text:'核对首击 · '+target.l.name+' '+tm(target.l.active)+' · '+target.l.hand})
  if(alternate)ev.push({...alternate,t:alternate.l.equip,text:'对照 · '+traceFacts(c,alternate).desc})
  const equip=facts.filter(x=>x.l.equip!=null),hits=facts.filter(x=>x.l.active!=null)
  const boss=all.filter(({l})=>l.source==='Boss'&&l.offers?.includes(named))
  const body=`${mismatch}${new Set(items.map(x=>x.l.uid)).size} 件实物，${items.length} 次持有，${equip.length} 次装入，${notKnown?'命中归属资料不足':hits.length+' 次命中记录'}。${hits.length?'从获得到首次命中的中位时间 '+fmt(median(hits.map(x=>x.l.active-x.l.t)),' 分钟')+'。':''}${boss.length?'首领奖励候选含它 '+boss.length+' 次，选中 '+boss.filter(x=>x.l.name===named).length+' 次。':''}\n${target.desc}。${reason}${alternate?'对照样本采用同范围内快速命中的'+(alternate.l.name===named?'同名实物':'同人同手其他模块')+'，战况和持有时长尚未控制。':'当前范围没有同名或同人同手的快速命中对照。'}`
  return out(named+' · 装配原因复核',body,nextTest(target),ev,'life','追踪 '+target.l.uid,{uid:target.l.uid})
}
function failedGold(c,rows,out){
  const bySeat=rows.map(({r,p})=>({r,p}))
  const seen=new Set(),eligible=[],short=[],unknown=[]
  for(const {r,p} of bySeat){
    for(const l of p.loot.filter(gold)){
      const key=r.id+'/'+l.uid
      if(seen.has(key))continue
      seen.add(key)
      const x={r,p,l}
      const uses=r.players.flatMap(player=>player.loot.filter(m=>m.uid===l.uid).map(m=>({p:player,l:m})))
      const success=uses.find(o=>o.l.active!=null&&o.l.active>=l.t&&o.l.active<=l.t+5)
      const held=uses.find(o=>o.l.equip!=null)
      const recipient=held||uses.find(o=>o.l.giftFrom!=null)||{p,l}
      const missing=l.giftTo!=null&&!uses.some(o=>o.p.id===l.giftTo)
      const z={...x,success,recipient}
      if(r.minutes-l.t<5)short.push(z)
      else if(missing||!available(r,'chains')||r.live&&Array.from({length:5},(_,n)=>recipient.p.minutes[l.t+n+1]).some(m=>!m||m.observed===false))unknown.push(z)
      else eligible.push(z)
    }
  }
  const by=Array.from(new Set(eligible.map(x=>c.isLive?x.r.id+'/'+x.p.id:x.p.id))).map(k=>{
    const xs=eligible.filter(x=>(c.isLive?x.r.id+'/'+x.p.id:x.p.id)===k)
    const {r,p}=xs[0],bad=xs.filter(x=>!x.success)
    return {label:(c.isLive?idText(r)+' ':'')+p.name,count:xs.length,bad,rate:bad.length/xs.length}
  }).sort((a,b)=>b.rate-a.rate||b.count-a.count)
  const body=by.length?by.slice(0,8).map(x=>x.label+' '+x.bad.length+' / '+x.count+'（'+c.pct(x.bad.length,x.count)+'）').join('，')+'。'+(by.length>8?'仅列失败比例最高的 8 组。':''):'没有能完整追踪五分钟的扭蛋传说，无法排序。'
  const cases=[...by.flatMap(x=>x.bad.slice(0,1)).slice(0,3),eligible.find(z=>z.success)].filter(Boolean)
  const ev=cases.map(({r,p,l,recipient,success})=>({r,p:recipient.p,t:success?.l.active??l.t,text:(success?'命中对照':'未在 5 分内命中')+' · 原抽取者 '+p.name+' · '+traceFacts(c,{r,...recipient}).desc}))
  return out('扭蛋传说 · 五分钟内未命中',body+'按原抽取者归组，沿实物编号追到受赠者，未装入也计入分母。有完整窗口 '+eligible.length+' 件，剩余不足 5 分钟 '+short.length+' 件，链路不全 '+unknown.length+' 件。','低样本排名仅用于定位片段。先分开未装入、裸弹超限与主动保留，再固定稀有度和来源比较出手。',ev,'economy','查看传说去向')
}
function moneyAnswer(c,rows,out){
  const segments=[]
  for(const {r,p} of rows){
    let open=null
    for(const z of p.ledger||[]){
      if(z.kind==='余额不足'){
        if(!open){open={r,p,first:z,events:[]};segments.push(open)}
        open.events.push(z)
      }else if(z.kind==='扭蛋'&&open){open.end=z.t;open=null}
    }
  }
  const closed=segments.filter(s=>s.end!=null)
  const longest=segments.slice().sort((a,b)=>b.events.length-a.events.length)
  return out('缺钱与重试',`记录 ${total(segments,s=>s.events.length)} 次余额不足。按同一玩家相邻两次实抽间合并为 ${segments.length} 段，${closed.length} 段随后成功抽取，${segments.length-closed.length} 段截至记录结束未再抽。已完成段从首次不足到实抽中位 ${fmt(median(closed.map(s=>s.end-s.first.t)),' 分钟')}。`,
    '多次重试可能对应一次购买意愿。分别验证价格与可选替代，观察未完成段、等待和玩家自报原因。',
    longest.slice(0,4).map(x=>({...x,t:x.first.t,text:tm(x.first.t)+' 余额 '+x.first.balance+' / '+x.first.price+'，连续 '+x.events.length+' 次不足，'+(x.end==null?'没有后续抽取记录':tm(x.end)+' 买到')})),'experience','查看缺钱附近反馈',{context:'缺钱',...scopeParams(rows)})
}
function scopeParams(rows){
  const ids=new Set(rows.map(x=>x.r.id)),pids=new Set(rows.map(x=>x.p.id))
  return {...(ids.size===1?{rid:rows[0].r.id}:{}),...(pids.size===1?{pid:rows[0].p.id}:{})}
}
function triage(c,rows,out){
  const candidates=[]
  const add=(n,title,body,test,ev,dest,params={})=>{if(n)candidates.push({n,title,body,test,ev,dest,params})}
  const rs=[...new Set(rows.map(x=>x.r))]
  const boss=rs.flatMap(r=>r.bosses.filter(b=>b.win===false).map(b=>({b,r})))
  const losses=rs.filter(r=>r.bosses.length>=2&&r.bosses.every(b=>b.win===false))
  if(losses.length)add(20,'全队首领连续失利',losses.map(r=>idText(r)+' '+r.bosses.length+' 战全败').join('，')+'。先按超时和团灭拆开。','核对末段实战秒数、可攻击时间、伤害分流与团队状态。先对照同地图样本，再决定是否调整生命。',boss.filter(x=>losses.includes(x.r)).slice(0,4).map(({r,b})=>({r,p:r.players[0],t:b.t,text:b.name+' · '+b.reason+' · 剩余 '+fmt(b.remain,'%')})),'monsters',{rid:losses[0].id})
  const facts=dropsOf(rows).filter(x=>x.l.equip!=null).map(x=>traceFacts(c,x))
  for(const route of ['弹体自身超限','修饰错位','整链法力不足']){
    const xs=facts.filter(x=>x.route===route&&completeWindow(x)&&x.span>=5&&!onTime(x.l)).sort((a,b)=>(wait(b.l)??b.span)-(wait(a.l)??a.span))
    if(!xs.length)continue
    const reach=new Set(xs.map(x=>x.r.id+'/'+x.p.id)).size
    const pre=xs.filter(x=>x.p.formed!=null&&x.l.equip+5<=x.p.formed)
    const compare=facts.find(x=>x.route===route&&onTime(x.l))
    add(2+reach/rows.length*10+(xs.some(x=>x.blocked&&x.noHand)?4:0),route,
      `${reach} / ${rows.length} 人局，${xs.length} 件装足 5 分钟仍未命中，${pre.length} 件在成型前已经等满 5 分。${xs.filter(x=>x.noHand).length} 件所在手在首段观察期内未记录命中。`,
      nextTest(xs[0]),[...xs.slice(0,2),compare].filter(Boolean).map(x=>({...x,t:x.anchor,text:(x===compare?'快速命中对照 · ':'')+x.desc})),'life',{uid:xs[0].l.uid})
  }
  const downs=rows.flatMap(x=>x.p.deaths.map(d=>({...x,d})))
  add(downs.length?1:0,'倒地与承伤',rows.length+' 人局共 '+downs.length+' 次倒地。','核对最后一段承伤和场景暴露时长，区分倒地与恢复。',downs.slice(0,3).map(x=>({...x,t:x.d.t,text:x.d.enemy+' · '+x.d.reason})),'monsters')
  const praise=tagsOf(rows).filter(x=>x.note.source!=='推断')
  add(praise.length?1:0,'玩家原话','筛选范围内有 '+praise.length+' 条非推断标记。','先独立询问玩家当时想做什么，再核对同一分钟的换装和战况。',praise.slice(0,3).map(x=>({...x,t:x.note.t,text:x.note.text})),'experience',scopeParams(rows))
  const top=candidates.sort((a,b)=>b.n-a.n)[0]
  if(!top)return out('复盘证据不足','未找到可核对的装配、首领失败、倒地或反馈。','检查采集覆盖和时间窗，补充局后问卷。',[],'experience','补充体验',{...scopeParams(rows),survey:true})
  return out('建议优先回看 · '+top.title,top.body+(candidates[1]?'\n另需核对 · '+candidates[1].title+'，'+candidates[1].body:''),top.test+' 安排顺序参考整队连续失利、覆盖人局和整手空档，不能据此认定失衡。',top.ev,top.dest,'核对记录',top.params)
}
function answer(c,q){
  let runs=c.runs
  const scopeId=q.match(/第\s*([0-9一二两三四五六七八九十]+)\s*[场局]|#(\d+)/)
  const scopeVersion=q.toUpperCase().match(/(?:版本\s*([AB])|([AB])\s*版)/)
  const versions=/对照|两个版本|版本对比|改动|更好|缩短|有没有改善|提示|A.*B|B.*A/i.test(q)
  const n=recentCount(q)
  if(scopeId)runs=runs.filter(r=>r.id===chineseNum(scopeId[1]||scopeId[2]))
  if(scopeVersion&&!versions)runs=runs.filter(r=>r.version===(scopeVersion[1]||scopeVersion[2]))
  if(n)runs=runs.slice(0,n)
  const players=c.people.map((name,i)=>name&&q.replaceAll(' ','').includes(name.replaceAll(' ',''))?i:null).filter(i=>i!=null)
  const rows=records(runs).filter(({p})=>!players.length||players.includes(p.id))
  const loot=dropsOf(rows)
  const picked=c.mods.filter(m=>q.includes(m.name)||m.name==='主角光环'&&q.includes('光环')).sort((a,b)=>b.name.length-a.name.length).filter((m,i,ms)=>!ms.slice(0,i).some(v=>v.name.includes(m.name)))
  const named=picked[0]?.name
  const dates=runs.length>1?runs.at(-1).date+' 至 '+runs[0].date:runs[0]?.date
  const scope=runs.length?`${dates}　·　${runs.length} 场　·　${players.length?players.map(i=>c.people[i]).join('、'):'全队'}　·　${rows.length} 条玩家记录`:'当前范围无匹配对局'
  const out=(topic,body,test,ev=[],dest='',label='',params={})=>({
    scope,topic,body,test,ev:ev.filter(x=>x.p&&x.r&&Number.isFinite(x.t)),dest,label,
    params:{...(runs.length===1&&['experience','monsters','economy','team','growth','contributions'].includes(dest)?{rid:runs[0].id}:{}),...params}
  })
  const evidence=({r,p},t,text)=>({r,p,t,text})
  const fromLoot=({r,p,l})=>evidence({r,p},l.equip??l.t,l.name+' · '+l.source+' '+l.t+'′ 取得'+(l.equip==null?'，未装入':'，'+l.equip+'′ 装入'+(l.active==null?'，'+unmet({r,p,l}):'，'+l.active+'′ 生效')))
  const short=list=>list.slice(0,3).map(([k,n])=>k+' '+n+' 次').join('、')
  if(!runs.length)return out('范围不匹配','指定场次不在当前筛选结果里。','切换顶部版本或场次范围后重新查询。')
  if(!rows.length)return out('没有对应的玩家记录','当前所选玩家在这个范围内没有席位。','检查场次与玩家名称。')
  if(c.isLive&&players.length&&runs.length>1)return out('需要限定场次','实机席位不跨场识别同一玩家。','请加入场次，例如第'+rows[0].r.id+'场'+rows[0].p.name+'的反馈。')
  if(/问卷|自认|主动保留|想换|原始意图|为什么不换/.test(q)){
    const map=surveyMap(c)
    const responses=rows.map(x=>({...x,s:storedFor(map,x)})).filter(x=>x.s)
    const examples=responses.map(({r,p,s})=>({r,p,t:s.formed??p.formed??r.minutes,text:Object.entries(surveyFields).filter(([k])=>s[k]!=null&&s[k]!=='').map(([k,v])=>v+' '+s[k]).join(' · ')}))
    const motives=rows.filter(x=>x.p.intent||x.p.selfBuild).map(({r,p})=>({r,p,t:p.formed??r.minutes,text:'原始意图或自认玩法 · '+[p.intent,p.selfBuild].filter(Boolean).join(' / ')}))
    return out('局后回答与原始意图',responses.length+' / '+rows.length+' 人局已补局后问卷。换装决定有 '+(short(keyCount(responses.map(x=>x.s.switchReason).filter(Boolean)))||'尚无填写')+'。另有 '+motives.length+' 人局包含原始意图或自认玩法。','问卷独立于原始记录，未作答的原因需要询问。', [...examples,...motives].slice(0,5),'experience','查看局后回答',scopeParams(rows))
  }
  if(/关键|联动|逆转|胜负|改变.*结果/.test(q)&&/首领|团队|配合|联动|湿电|集火/.test(q)){
    const items=runs.flatMap(r=>r.bosses.filter(b=>b.win===true&&[b.damage,b.hp,b.bonusApplied].every(Number.isFinite)).map(b=>({r,b})))
    const changes=items.filter(({b})=>b.damage-b.bonusApplied<b.hp)
    const ev=[...changes,items.find(x=>!changes.includes(x))].filter(Boolean).slice(0,4).map(({r,b})=>({r,p:r.players[0],t:b.t,text:b.name+' · 结算 '+b.damage+'，生命 '+b.hp+'，移除直接增益后差值 '+(b.damage-b.bonusApplied-b.hp)}))
    return out('关键联动与胜负线',items.length?'固定其他行动不变，'+items.length+' 次可重算的全队击破里，有 '+changes.length+' 次扣掉联动后不足以击破。':'没有可重算的首领胜利记录，需首领生命、归属到首领的净伤害及同一结算的直接增益。','这里只做固定其他条件的算术核对，无法推断玩家改变打法后的结果。救援、赠物价值另计。',ev,'contributions','查看关键贡献')
  }
  if(/标记|反馈|本机|推断|局后|疑似数值问题/.test(q))return markAnswer(c,q,rows,players,out)
  const need=(k,label)=>c.isLive&&!runs.some(r=>available(r,k))?out('缺少'+label+'数据','所选实机对局未提供可验证的'+label+'记录。','检查采集覆盖和原始事件，不能将缺失当作 0 次。',[],'versions','查看采集覆盖'):null
  const missing=/送|赠|队友|协作|团队|配合|救援|集火|湿电/.test(q)?need('team','协作'):
    /首领|boss|团灭|超时/i.test(q)?need('bosses','首领'):
    /倒地|死亡/.test(q)?need('deaths','倒地'):
    /没钱|缺钱|余额不足|金币|扭蛋|金卡|爆金|抽卡|买不起|重试|攒钱|消费|经济/.test(q)?need('economy','经济'):
    /搭配|同链|连携|组合|稀有度|冷门模块|模块.*弱|哪些模块|哪些卡/.test(q)?need('chains','命中链'):null
  if(missing)return missing
  if(/送|赠|给了谁|给谁|转给|收到|接收|去向/.test(q))return giftAnswer(c,q,runs,players,named,out)
  if(/谁|哪个玩家|按玩家|排名|容易/.test(q)&&/金卡|传说|出金|爆金/.test(q)&&/打不|没用|没打|未命中|闲置|兑现|没生效|用不/.test(q))return failedGold(c,rows,out)
  if(/没钱|余额不足|缺钱|买不起|重试|攒钱/.test(q))return moneyAnswer(c,rows,out)
  const uid=loot.filter(o=>o.l.uid&&q.toLowerCase().includes(o.l.uid.toLowerCase())).sort((a,b)=>b.l.uid.length-a.l.uid.length)[0]?.l.uid
  if(uid)return moduleAnswer(c,q,loot.filter(x=>x.l.uid===uid),loot.find(x=>x.l.uid===uid).l.name,out,loot)
  const boss=c.all.flatMap(r=>r.bosses).find(b=>b.name&&q.includes(b.name))?.name||(/末位|最后一个首领|最终首领/.test(q)?runs[0].bosses.at(-1)?.name:'')
  if(boss||/团灭|超时|打不过|挑战失败/.test(q)||/首领|boss/i.test(q)&&!named)return bossAnswer(c,q,runs,players,boss,out)
  if(/爽|挫败|感受|无聊|体验/.test(q))return markAnswer(c,q,rows,players,out)
  if(versions||/版本/.test(q)&&!scopeVersion){
    if(c.isLive)return out('实机版本记录','实机没有自动分配 A/B 提示实验组。','在版本实验核对各版本采集覆盖，另记有明确干预条件的复测。',[],'versions','查看实机版本')
    const a=testData(c,rows.filter(x=>x.r.version==='A')),b=testData(c,rows.filter(x=>x.r.version==='B'))
    if(!a.n||!b.n)return out('版本对照','当前只包含一个版本，无法比较两种提示。','打开版本实验，勾选“用全部场次对照”。',[],'versions','查看实验')
    const examples=[a,b].map(x=>x.items.filter(o=>wait(o.l)>1).sort((u,v)=>wait(v.l)-wait(u.l))[0]).filter(Boolean)
    return out('错位提示与生效时间',`只看曾延迟生效的修饰器，等待中位从 A 版 ${reportValue(a,'delay')} 变为 B 版 ${reportValue(b,'delay')}。初次错位率 ${reportValue(a,'wrong')} → ${reportValue(b,'wrong')}，B 版曝光 ${reportValue(b,'hinted')}。纠正率 ${reportValue(a,'fixed')} → ${reportValue(b,'fixed')}。完整观察窗口 5 分内命中 ${reportValue(a,'quick')} → ${reportValue(b,'quick')}。`,
      '括号为样本量或分子 / 分母。错位后才出现的提示可能帮助纠正，首次错位率需要单独验证。比对同种子的两局并检查上手顺序。',examples.map(fromLoot),'versions','查看实验',{testPid:players.length===1?players[0]:'all',testHand:'all'})
  }
  const wetZap=q.includes('消防栓')&&q.includes('闪电')&&!/同手|相邻/.test(q)
  if(!wetZap&&!/相邻/.test(q)&&(picked.length>1||/组合|搭配|连携|同链|隐藏玩法/.test(q))){
    const grouped=new Map()
    for(const row of rows){
      const seen=new Set()
      for(const hit of row.p.chains){
        if(hit.names.length<2||!picked.every(m=>hit.names.includes(m.name)))continue
        const names=hit.names.join(' → ')
        if(seen.has(names))continue
        seen.add(names)
        if(!grouped.has(names))grouped.set(names,[])
        grouped.get(names).push(evidence(row,hit.t,names+' · '+hit.hand+' · 本分钟 '+hit.count+' 次'))
      }
    }
    const rare=/冷门|少见|隐藏|意外|稀有/.test(q)
    const ordered=Array.from(grouped).sort((a,b)=>(a[1].length-b[1].length)*(rare?1:-1))
    const topic=rare?'低频同链命中':'同链命中'
    return out(topic,ordered.length?`保留完整出手顺序，每人每局每条链只计一次。共 ${ordered.length} 种。${ordered.slice(0,3).map(([k,xs])=>k+'（'+xs.length+' 人局）').join('、')}。`:'没有符合条件的同链命中记录。',
      '仅统计同次产生伤害的链。建议对照共同持有、实际同手和命中频次，低频组合的收益需要单独复测。',ordered.slice(0,3).map(x=>x[1][0]),'combos','查看组合',named?{mod:named}:{})
  }
  if(!wetZap&&/相邻/.test(q)){
    const combos=new Map()
    for(const row of rows){
      const seen=new Set()
      for(const s of row.p.steps){
        for(const hand of [s.left,s.right])for(let i=0;i<hand.length-1;i++){
          const two=hand.slice(i,i+2)
          if(!picked.every(m=>two.includes(m.name)))continue
          const pair=two.join(' → ')
          if(seen.has(pair))continue
          seen.add(pair)
          if(!combos.has(pair))combos.set(pair,[])
          combos.get(pair).push(evidence(row,s.t,pair+' · 首次相邻快照'))
        }
      }
    }
    const rare=/冷门|少见|隐藏|意外|稀有|没想到/.test(q)
    const ordered=Array.from(combos).sort((a,b)=>(a[1].length-b[1].length)*(rare?1:-1))
    if(!ordered.length)return out('同手相邻组合','当前范围没有找到这样的相邻排列。','放宽筛选范围，或只输入一个模块名。',[],'combos','查看组合')
    return out(rare?'低频排列':'高频排列',`按同手相邻、保留顺序统计，每个玩家每场同一排列只计一次。共有 ${ordered.length} 种，${rare?'低频':'高频'}示例为 ${ordered.slice(0,3).map(([k,xs])=>k+'（'+xs.length+' 条）').join('、')}。`,
      '相邻不代表生效。回到快照核对弹体顺序、法力和实战效果。',ordered.slice(0,3).map(x=>x[1][0]),'combos','查看组合',named?{mod:named}:{})
  }
  if(named&&!wetZap)return moduleAnswer(c,q,loot.filter(o=>o.l.name===named),named,out,loot)
  if(wetZap||/参与感|协作|团队|配合|湿电|赠物|队友|救援|集火|辅助|帮人|支援/.test(q)){
    const specific=wetZap?'湿电':['湿电','赠物','集火','救援'].find(t=>q.includes(t))
    const bucket=rows.map(row=>({...row,es:prep(row.r,row.p.id).filter(e=>!specific||e.type===specific)}))
    const by=(c.isLive?bucket.map(({r,p,es})=>[idText(r)+' '+p.name,es.length]):actorList(c,runs).filter(([i])=>!players.length||players.includes(i)).map(([i,name])=>[name,total(bucket.filter(row=>row.p.id===i),row=>row.es.length)])).sort((a,b)=>b[1]-a[1])
    const examples=bucket.filter(x=>x.es.length).sort((a,b)=>b.es.length-a.es.length).slice(0,3).map(row=>{
      const e=row.es.slice().sort((a,b)=>b.bonus-a.bonus)[0]
      return evidence(row,e.t,e.type+' → '+c.people[e.to]+(e.bonus?' · 加成 '+c.num(e.bonus):e.mod?' · '+e.mod:''))
    })
    return out('团队贡献 · '+(specific||'发起方'),`${specific||'救援、赠物、湿电和集火'}共发起 ${total(by,x=>x[1])} 次。按${c.isLive?'本局席位':'玩家'}统计${by.length>8?'，前 8 组':''}为 ${by.slice(0,8).map(([n,t])=>n+' '+t+' 次').join('、')}。`,
      '参与感要结合玩家主动评价。核对谁负责铺垫、谁完成触发，联动加成不能重复加到总伤害中。',examples,'team','查看配合')
  }
  if(/倒地恢复|回升|持续提升|爆发|涨幅/.test(q)){
    const kind=/恢复|回升/.test(q)?'倒地恢复':/爆发/.test(q)?'短暂爆发':'持续提升'
    const movements=rows.flatMap(row=>c.growth(row.p,20).map(x=>({...row,...x}))).filter(x=>x.kind===kind).sort((a,b)=>b.delta-a.delta)
    return out(kind,`按 5 分钟相邻战斗窗口分类，${rows.length} 人局中有 ${movements.length} 次${kind}。`,
      '增长门槛取 20%。前窗倒地后的回升优先标作恢复。持续提升要求同区、同首领状态、没有倒地且后窗仍达到门槛。',movements.slice(0,4).map(x=>evidence(x,x.t,x.kind+' · 秒伤 +'+x.delta)),'growth','查看成长')
  }
  if(/缺蓝|法力|次数耗尽|用尽|降级|空转|跳过修饰/.test(q)&&!/倒地|死/.test(q)){
    const dry=loot.filter(x=>x.l.issue==='缺蓝')
    const attempts=rows.flatMap(x=>(x.p.attempts||[]).map(a=>({...x,a})))
    const failures=attempts.filter(x=>/缺蓝|耗尽|用尽|受阻|降级/.test(x.a.reason||''))
    const groups=keyCount(failures.map(x=>x.a.reason))
    const blocked=dry.map(x=>traceFacts(c,x)).filter(x=>x.blocked)
    const exhausted=loot.filter(x=>x.l.empty!=null)
    if(!attempts.length&&!dry.length)return out('缺少逐手施放记录','当前范围无法核实缺蓝、降级或次数耗尽。','检查每手预算、尝试和实际出手，再比较命中。',[],'versions','查看采集覆盖')
    if(attempts.length)return out('法力、降级与可用次数',`共 ${attempts.length} 条逐手施放记录，其中 ${failures.length} 条出现障碍。${groups.map(([name,n])=>name+' '+n+' 条').join('，')}。${c.isLive?'实机记录可能合并等待和缺蓝，不能据此判定整手超限。':'初装缺蓝 '+dry.length+' 次，其中仅弹体本身就超上限 '+blocked.length+' 次。记录到次数耗尽 '+exhausted.length+' 件。'}`,
      '按记录条数统计。同一件可多次受阻。先比较有出手机会时的整手预算、被跳过的模块和实际手序，再核对次数与玩家意图。',[...blocked.slice(0,1).map(x=>({...x,t:x.anchor,text:x.desc})),...groups.slice(0,3).map(([name])=>{const x=failures.find(x=>x.a.reason===name);return evidence(x,x.a.t,x.a.hand+' · '+name+' · 施放 '+x.a.count+' / 机会 '+x.a.opportunities+' · 预算 '+fmt(x.a.budget))})],'modules','查看模块')
    return out('法力不足',`已装模块中 ${dry.length} 次初装缺蓝，${dry.filter(x=>x.l.fixed!=null).length} 次得到修正，${dry.filter(x=>x.l.active!=null).length} 次最终命中。`,
      '按初装障碍统计。回看手牌预算与首个有效命中，避免把每一次施法失败都归因于缺蓝。',dry.slice(0,3).map(fromLoot),'modules','查看模块')
  }
  if(/倒地|死|难度|暴毙|Boss|怪物|关卡|法力|缺蓝/i.test(q)){
    let downs=rows.flatMap(row=>row.p.deaths.map(d=>({...row,d})))
    if(/缺蓝|法力/.test(q))downs=downs.filter(o=>o.d.last?.some(f=>f.mana===0))
    const why=keyCount(downs.map(o=>o.d.reason)),who=keyCount(downs.map(o=>o.d.enemy))
    const ev=downs.filter(x=>x.d.reason===why[0]?.[0]).slice(0,3).map(x=>evidence(x,x.d.t,x.d.enemy+' · '+x.d.zone+' · '+x.d.reason+' · 末 15 秒法力 '+(x.d.last?.map(f=>fmt(f.mana,'%')).join(' → ')||'缺少记录')))
    return out('倒地原因',downs.length?`匹配 ${downs.length} 次倒地。常见原因有 ${short(why)}。关联敌人包括 ${short(who)}。`:'没有找到对应倒地记录。',
      (/缺蓝|法力/.test(q)?'按末 15 秒出现零法力筛选，不能确定倒地由缺蓝导致。':'')+'同一怪物遇见得越多，关联倒地也可能越多。先核对遭遇次数和战斗时长。',ev,'monsters','查看关卡')
  }

  if(/稀有度|冷门模块|模块.*弱|哪些模块|哪些卡/.test(q)){
    const grouped=c.mods.map(m=>{
      const xs=loot.filter(o=>o.l.name===m.name&&o.l.source!=='初始')
      return {...m,xs,used:xs.filter(o=>o.l.active!=null).length}
    }).filter(m=>m.xs.length&&['稀有','史诗','传说'].includes(m.rarity))
    const top=grouped.sort((a,b)=>a.used/a.xs.length-b.used/b.xs.length||b.xs.length-a.xs.length).slice(0,3)
    return out('高稀有度模块的使用',top.length?'排除初始模块，稀有及以上模块中，获得后生效占比较低的有 '+top.map(m=>m.name+'（'+m.used+' / '+m.xs.length+'）').join('、')+'。':'没有可比较的高稀有度模块。',
      '闲置可能是构筑不适配，不能直接推断模块偏弱。比较同稀有度、同阶段、同类构筑。',top.map(m=>fromLoot(m.xs.find(x=>x.l.active==null)||m.xs[0])),'modules','查看模块',top.length?{mod:top[0].name}:{})
  }
  if(/爆金|传说|欧气|金卡|出金|扭蛋|抽卡|运气|金币|消费|经济|花钱/.test(q)){
    const draws=loot.filter(x=>pull(x.l)),leg=draws.filter(x=>gold(x.l))
    const allMoney=sumKnown(rows,x=>x.p.income),paid=sumKnown(rows,x=>x.p.spent)
    const usable=rows.every(x=>available(x.r,'chains'))
    const extra=leg.filter(({r,l})=>l.giftTo!=null&&playerAt(r,l.giftTo)?.loot.some(x=>x.uid===l.uid&&x.active!=null))
    return out('扭蛋与消费',`${rows.filter(x=>!x.p.loot.some(gold)).length} / ${rows.length} 人局未抽中传说。${draws.length} 抽里有 ${leg.length} 个传说，抽取者自己装上 ${leg.filter(x=>x.l.equip!=null).length} 个。${usable?'实际生效 '+leg.filter(x=>x.l.active!=null).length+' 个，另有 '+extra.length+' 个被赠给队友后命中。':'缺少可核对的有效命中链，无法判断实际兑现。'}总收入 ${fmt(allMoney)} 金币，总支出 ${fmt(paid)} 金币。`,
      '抽取结果受样本量和等级影响。检查传说到手后的装配顺序与配套模块，区分抽到的惊喜与实际使用。',(leg.length?leg:draws).slice(0,3).map(fromLoot),'economy','查看经济')
  }
  if(/秒伤|伤害|杀敌|输出|最强|dps/i.test(q)){
    const all=rows.map(row=>({...row,s:row.p.steps.filter(s=>s.t>=5&&s.t%5===0&&s.fight>0&&s.observed!==false).sort((a,b)=>b.dps-a.dps)[0]})).filter(x=>x.s).sort((a,b)=>b.s.dps-a.s.dps)
    if(!all.length)return out('缺少完整战斗窗口','没有包含有效战斗的完整五分钟片段。','检查实战时长及伤害记录。',[],'growth','查看成长')
    const best=all[0]
    return out('五分钟战斗秒伤',`最高片段来自 ${best.p.name} 的 ${idText(best.r)}，第 ${best.s.t-5} 至 ${best.s.t} 分钟有效秒伤 ${best.s.dps}。所有玩家记录的单场峰值中位数为 ${fmt(median(all.map(o=>o.s.dps)))}。`,
      '峰值会受敌人数量影响。建议分开比较清群和单体战斗。',all.slice(0,3).map(o=>evidence(o,o.s.t,o.s.zone+' · 秒伤 '+o.s.dps)),'growth','查看曲线')
  }
  if(/成型|成形|成长|玩法|流派|构筑|停滞|偏好|用过|用了什么/.test(q)){
    const slow=rows.filter(x=>x.p.formed!=null).sort((a,b)=>b.p.formed-a.p.formed)
    const requestedStatus=/没成型|未成型|没成形/.test(q)?statusNames[1]:/未评价/.test(q)?statusNames[3]:''
    const incomplete=rows.filter(x=>requestedStatus?formation(c,x.r,x.p)===requestedStatus:x.p.formed==null)
    const counts=statusNames.map(k=>[k,rows.filter(x=>formation(c,x.r,x.p)===k).length])
    const by=keyCount(rows.map(o=>o.p.selfBuild||o.p.build).filter(x=>x&&!['未评价','未记录','暂缺'].includes(x)))
    const examples=requestedStatus||!slow.length?incomplete:slow
    return out('构筑节奏',counts.map(([k,n])=>k+' '+n+' 人局').join('，')+'。'+(by.length?'自认或终局标签共 '+by.length+' 种，最多为'+by[0][0]+'（'+by[0][1]+' 人局）。':'')+(slow.length?'自报时间中位 '+fmt(median(slow.map(o=>o.p.formed)),' 分钟')+'，最晚为 '+slow[0].p.name+' 的第 '+slow[0].p.formed+' 分钟。':''),
      '先区分配件到手晚、装入晚和装上后等待生效。成型时间采用玩家自己报告的时点。没有原始评价时不能认定失败。',examples.slice(0,4).map(o=>evidence(o,o.p.formed??o.r.minutes,[o.p.selfBuild||o.p.build,formation(c,o.r,o.p)].filter(Boolean).join(' · '))),'experience','查看成型与反馈',scopeParams(rows))
  }
  if(/分析|复盘|报告|优先|问题|调整|数值|装错|等待|生效|错位|概览|怎么样|建议|总结/.test(q))return triage(c,rows,out)
  return out('暂无匹配的查询','本地规则支持玩家昵称、场次、模块名，以及构筑、抽卡、配合、倒地、体验、伤害与版本主题。','可以试着问“最近三场谁成型最慢？”或点选下方问题。')
}


export function assistant(c){
  const start=questions[0]
  const q=typeof c.s.query==='string'&&c.s.query.trim()?c.s.query.slice(0,250):start
  const history=Array.isArray(c.s.history)?c.s.history.filter(s=>typeof s==='string').slice(0,8):[]
  const gift=c.runs.flatMap(r=>r.team.filter(e=>e.type==='赠物').map(e=>({r,e})))
  const sample=gift.find(({r,e})=>playerAt(r,e.to)?.loot.some(l=>l.uid===e.uid&&l.active!=null))||gift[0]
  const allLoot=dropsOf(records(c.runs))
  const blocked=allLoot.find(x=>x.l.equip!=null&&x.l.issue==='缺蓝'&&!onTime(x.l)&&traceFacts(c,x).blocked)
  const loss=c.runs.flatMap(r=>r.bosses).find(b=>b.win===false&&b.name)
  const examples=[...(blocked?[idText(blocked.r)+blocked.p.name+'的'+blocked.l.name+'为什么没有立刻生效？']:[]),...(sample?[`第${sample.r.id}场${c.people[sample.e.from]}把${sample.e.mod}送给谁了？`]:[]),
    ...(loss?[loss.name+'失败都是团灭吗？']:[]),c.shared?'团队补写了哪些标记？':'本机补写了哪些标记？']
  const ask=str=>{
    const text=str.trim().slice(0,250)
    if(!text)return
    c.set({query:text,history:[text,...history.filter(h=>h!==text)].slice(0,8)})
  }
  const submit=e=>{
    e.preventDefault()
    const field=e.target.elements.query
    if(!field.value.trim()){field.focus();return}
    ask(field.value)
  }
  const info=answer(c,q)
  const esc=c.esc
  const note=()=>c.go('versions',{draft:{title:info.topic.slice(0,100),hypothesis:q,change:'',check:info.test,status:'待复测',
    result:info.body+' '+info.ev.map(({r,p,t})=>idText(r)+' '+p.name+' '+t+'′').join('，'),scope:info.scope}})
  c.exportData([['问题','范围','主题','观察','复测建议'],[q,info.scope,info.topic,info.body,info.test],
    [],['场次','玩家','分钟','记录'],...info.ev.map(({r,p,t,text})=>[r.id,p.name,t,text])])
  const prompt=s=>c.btn(`<span>${esc(s)}</span> ${c.icon('arrow')}`,()=>ask(s),'ins-prompt')
  const ev=info.ev.length?`<div class="ins-layout"><div class="ins-kpi-label">回看依据 ${c.badge(info.ev.length+' 条示例')}</div>
      <div class="ins-list">${info.ev.map(({r,p,t,text})=>`<div class="between"><div class="row">${c.who(p.id)}<span class="ins-prose">${esc(text)}</span></div><div class="row">${linkTo(c,r,p,t)}${pins(c,r,p,t)}</div></div>`).join('')}</div></div>`:''
  const result=c.card('试玩问答',`<div class="ins-layout ins-thread">
    <div class="ins-question">${esc(q)}</div>
    <div class="ins-reply ins-layout" aria-live="polite">
      <div><div class="ins-q-title">${c.icon('bolt')} ${esc(info.topic)}</div>
        <div class="ins-meta">${esc(info.scope)}</div></div>
      <div class="ins-prose">${esc(info.body)}</div>
      <div class="inset ins-prose">${esc(info.test)}</div>${ev}
      <div class="row">
        ${info.dest?c.btn(esc(info.label)+' '+c.icon('arrow'),()=>c.go(info.dest,info.params),'small'):''}
        ${info.ev.length?c.btn(c.icon('plus')+' 转为实验草稿',note,'small'):''}
      </div>
    </div>
    <form class="ins-layout" style="gap:9px" ${c.on(submit,'submit')}>
      <label class="ins-entry"><span class="bold">查询${c.isLive?'实机':'模拟'}对局</span>
        <input name="query" placeholder="输入问题，例如最近三场谁成型最慢？" maxlength="250" required autocomplete="off">
      </label>
      <div class="between"><span class="ins-meta">可带场次、玩家昵称或模块名</span><button type="submit" class="btn primary">${c.icon('send')} 提问</button></div>
    </form>
    </div>`,c.badge('本地证据分析','orange'))
  const trail=history.length?c.card('本次提问',`<div class="ins-qs">${history.map(prompt).join('')}</div>`,
    c.btn('清空',()=>c.set({query:null,history:[]}),'small')):''
  return css+`<div class="ins-ai stack">
    <div class="inset between"><span>回答由本地规则按当前筛选重新计算，未连接大模型。${c.shared&&c.isLive?c.btn('跨页汇总与 AI 接入',()=>c.go('reports'),'small'):''}</span><span class="ins-meta">${c.isLive?'实机':'模拟'}对局 ${c.runs.length} 场 · 标记来源 ${sourceLabel(c)}</span></div>
    <div class="split">${result}<div class="ins-layout">
      ${c.card('查证具体事件',`<div class="ins-layout" style="gap:8px">${examples.map(prompt).join('')}</div>`)}
      ${c.card('常用问题',`<div class="ins-layout" style="gap:8px">${questions.map(prompt).join('')}</div>`)}
      ${c.card('按玩家提问',`<div class="row">${actorList(c,c.runs).map(([i,name])=>c.btn(c.who(i),()=>ask(c.isLive?idText(c.runs.find(r=>playerAt(r,i)))+name+'的构筑节奏如何？':name+'最近三场的构筑节奏如何？'),'small')).join('')}</div>`)}
    </div></div>${trail}
    </div>`
}
