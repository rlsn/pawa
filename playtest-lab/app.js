import * as sim from './data.js'
const {colors}=sim
let all=sim.all,people=sim.people,mods=sim.mods,originKey='sim',status={},loadId=0
const modes={sim:'模拟数据',test:'联机测试房',live:'普通联机房'}
const local=location.protocol!=='file:'
const hosted=local&&/^\/lab\/(?:index\.html)?$/.test(location.pathname)
let workspace,range={},booted=false
const collaborating=()=>!!workspace&&!workspace.viewer
const workspacePages=new Set()
function archive(next={},source=originKey,destination='archive',state={}){
 if(!workspace?.active||workspace.busy)return toast('正在保存团队记录，请稍后切换。')
 const args=new URLSearchParams({dataset:source})
 workspace.appendArchive(args,next)
 for(const [k,v] of Object.entries(state))args.set(k==='rid'?'run':k==='pid'?'player':k,String(v))
 history.pushState(null,'','#'+destination+'?'+args)
 loadState()
}
function marks(){
 if(!collaborating())return readList(markerKey)
 return (workspace.document?.docs.markers||[]).map(n=>({...n,source:'团队'}))
}
async function updateMarks(list,form){
 if(!collaborating())return saveList(markerKey,list)
 const el=form.querySelector('[role=alert]')
 try{await workspace.shared().save({markers:list});return true}
 catch(err){el.textContent=err.message;return false}
}
function changeSource(key){
 if(!Object.hasOwn(modes,key))return
 if(workspace)return archive({},key,workspacePages.has(page)?page:'overview')
 history.pushState(null,'','#overview'+(key==='sim'?'':'?dataset='+key))
 loadState()
}
async function dataset(key,force=false,next=range){
 const id=++loadId
 if(!force&&originKey===key&&status.loaded&&JSON.stringify(next)===JSON.stringify(range)&&!status.error)return true
 let payload={},sharedData
 if(workspace){
  const result=await workspace.fetchSource(key,next)
  sharedData=result.sharedData
  payload=result.records
  if(!workspace.active)return false
 }else if(key!=='sim'){
  try{
   if(!local)throw Error()
   const res=await fetch('/api/runs?source='+key,{cache:'no-store'})
   if(!res.ok)throw Error()
   payload=await res.json()
   if(!Array.isArray(payload.runs))throw Error()
  }catch{payload={runs:[],error:true}}
 }
 if(id!==loadId)return false
 workspace?.activate(sharedData)
 range=next
 originKey=key
 status={...payload,loaded:true,at:new Date().toLocaleTimeString('zh-CN')}
 all=key==='sim'?sim.all:payload.runs
 people=key==='sim'?sim.people:Array.from({length:Math.max(0,...all.map(r=>r.players.length))},(_,i)=>'席位 '+(i+1))
 mods=key==='sim'?sim.mods:sim.registry
 ui.setRoster(people)
 markerKey='pawa.test.markers.3.'+key
 pinKey='pawa.test.pins.3.'+key+(workspace?'.'+(workspace.shared()?.username||''):'')
 return true
}
import * as ui from './ui.js'
import {overview,replay,compare,anomalies} from './review.js'
import {builds,modules,life,combos} from './build.js'
import {growth,economy,team,contributions,monsters,classify} from './observe.js'
import {players,experience,versions,assistant} from './insight.js'
const pages={overview,replay,compare,anomalies,builds,modules,life,combos,growth,economy,team,contributions,monsters,players,experience,versions,assistant}
const menu=[
 ['overview','数据总览','LayoutDashboard','总览','跟踪试玩表现，从关键事件回到当时的构筑。'],
 ['replay','对局复盘','CirclePlay','总览','同步查看各位玩家的战斗、装配和体验标记。'],
 ['compare','多场对比','ChartSpline','总览','对齐开局、成型、换区或指定时刻，核对差距是从哪里开始的。'],
 ['anomalies','异常中心','CircleAlert','总览','从可调整的观察阈值出发，回看事件，再决定是否需要复测。'],
 ['builds','构筑分析','Route','玩法分析','从起手到成型，寻找相似开局下的不同玩法。'],
 ['modules','模块分析','Blocks','玩法分析','追踪每个模块被获得、装入、生效和替换的过程。'],
 ['life','实例追踪','Search','玩法分析','沿着同一件模块，查看来源、装配、修正、首次命中和转赠去向。'],
 ['combos','组合分析','Combine','玩法分析','查看共同使用的模块和双手排列，探索潜在搭配。'],
 ['growth','成长曲线','ChartSpline','玩法分析','比较成长节奏、构筑成型时间与战斗表现。'],
 ['economy','抽卡与经济','Coins','玩法分析','查看抽取分布、传说去向和金币收支。'],
 ['team','团队配合','Users','玩法分析','追踪联动、赠送、集火和救援的双方。'],
 ['contributions','协作明细','Zap','玩法分析','按目标、实物和救援事件核对联动与首领战结果。'],
 ['monsters','怪物与关卡','Swords','玩法分析','定位首领战耗时、倒地热点和受挫时刻。'],
 ['players','玩家分析','UserRound','玩家与调优','对照各位测试者的构筑偏好与试玩经历。'],
 ['experience','体验标记','HeartPulse','玩家与调优','区分当时的感受、事后回忆、分析推断和自己的观察。'],
 ['versions','版本实验','FlaskConical','玩家与调优','比较版本表现，保存假设与下一轮复测计划。'],
 ['assistant','AI 分析助手','Bot','玩家与调优','用中文提问，查看当前样本中的证据和可复测的建议。']
]
const {icon,esc,mod,who,badge}=ui
const $=s=>document.querySelector(s)
const dialog=$('#dialog')
const filters={v:'',recent:32,notes:'反馈'}
let page,cleanup,activeRuns,rows,current={}
let timer
function toast(msg){
 clearTimeout(timer)
 $('#toast').hidden=false
 $('#toast').textContent=msg
 timer=setTimeout(()=>$('#toast').hidden=true,2800)
}
function download(data,file,type){
 const a=document.createElement('a')
 a.href=URL.createObjectURL(new Blob([data],{type}));a.download=file;a.click()
 setTimeout(()=>URL.revokeObjectURL(a.href),1500)
}
function csv(rowsToExport,filename){
 const output=rowsToExport||rows
 if(!output||output.length<=1)return toast('当前没有可导出的数据')
 const escape=v=>{
   let s=String(v??'')
   if(typeof v==='string'&&/^\s*[=+@-]/.test(s))s="'"+s
   return '"'+s.replaceAll('"','""')+'"'
 }
 const scope=modes[originKey]+' · '+(filters.v||'全部版本')+' · '+activeRuns.length+' 场 · 标记 '+filters.notes
 const link=route(page,current)
 const str=output.map((r,i)=>[...r,...(i? [scope,link]:['全局筛选','视图定位'])].map(escape).join(',')).join('\r\n')
 download('\ufeff'+str,(filename?(filename.endsWith('.csv')?filename:filename+'.csv'):null)||'PAWA-'+modes[originKey]+'-'+menu.find(m=>m[0]===page)[1]+'-'+(filters.v||'全部')+'-'+activeRuns.length+'场-'+filters.notes+'.csv','text/csv;charset=utf-8')
 toast('已生成 CSV · '+(output.length-1)+' 条记录')
}
function modal(title,content){
 dialog.innerHTML=`<div class="cardhead"><h2>${title}</h2><button type="button" class="iconbtn" id="dismiss" aria-label="关闭">${icon('close')}</button></div>${content}`
 $('#dismiss').onclick=()=>dialog.close()
 dialog.showModal()
 return dialog
}
dialog.onclick=e=>{if(e.target===dialog){const b=dialog.getBoundingClientRect();if(e.clientX<b.left||e.clientX>b.right||e.clientY<b.top||e.clientY>b.bottom)dialog.close()}}
function about(){
 modal('数据与口径',`<div class="stack">
 ${originKey!=='sim'?'<div class="inset"><b>'+modes[originKey]+'</b>　'+(workspace?'全部历史按页读取，当前分析只统计所选页。':'仅本机读取最近 32 场匿名记录。')+'席位按每场重新编号。普通房与全卡测试房各自独立。</div><p>客户端按约 5 秒批次发送。命中链是本机施法轨迹和预估伤害，汇总扣血按游戏统计。副本身份由装配变化推断，同名重复件可能无法区分。仅房主记录首领结果，中途离线或关闭统计可能丢失尾段。空白不代表失败。</p>':`
 <div class="inset">${badge('模拟环境','orange')}　固定生成 32 场 · 四人 · 最长 120 分钟，团灭提前结束。模拟池含 ${sim.mods.length} 件常用模块，实机可识别 ${sim.registry.length} 件。沿用游戏模块费用、次数、起手上限和扭蛋公式。双手按单核心简化，区域、首领、金币流入、战斗与反馈为模拟。</div>
 <p><b>筛选范围</b><br>先按版本过滤，再取最近的场次。一场四人试玩计为 4 人局。版本 A 与 B 按 16 组相同地图种子配对，B 模拟增加修饰器错位提示。</p>
 <p><b>数据精度</b><br>装配与掉落按分钟记录。每分钟先结算战斗，再更新装配和资源。曲线按分钟或五分钟汇总。有效秒伤按期间有效伤害除以实际战斗秒数计算。构筑成型来自玩家标记。</p>
 <p><b>分析边界</b><br>模拟了部分模块和简化的奖励选择，不复刻完整战斗公式。相同玩家的多次试玩存在相关性，不能据此直接调整正式数值。</p>`}
 ${collaborating()?'<p><b>团队共享</b><br>同一数据集的复盘标记、问卷、核对状态、数值改动与实验保存在服务器。团队成员均可查看和编辑。导出可能包含补写内容。对比栏保留在当前浏览器。</p>':'<p><b>本机保存</b><br>新增复盘标记和实验记录保存在本浏览器的当前站点。“原始反馈”仅含即时和局后，默认另含本机补写。成型时点单独记录。导出采用所选范围，视图链接不携带本机内容。旧版标记独立保留。</p>'}
 <button id="rawdata" class="btn">${icon('FileJson')} 下载筛选后明细 JSON</button>${!workspace&&readList('pawa.test.markers.1').length?'<button class="btn" id="oldmarks">导出旧版标记</button>':''}</div>`)
 if($('#oldmarks'))$('#oldmarks').onclick=()=>download(JSON.stringify(readList('pawa.test.markers.1')),'PAWA-旧版标记.json','application/json')
 $('#rawdata').onclick=()=>download(JSON.stringify(activeRuns),'PAWA-'+originKey+'-runs.json','application/json')
}
function search(){
 modal('快速查找',`<div class="stack"><input id="query" placeholder="搜索页面、玩家、模块或场次编号" autocomplete="off" aria-label="快速查找"><div class="searchitems"></div></div>`)
 const q=$('#query'),results=dialog.querySelector('.searchitems')
 const data=[
 ...menu.map(([key,title,ic])=>({name:title,text:icon(ic)+title,type:'页面',fn:()=>go(key)})),
 ...people.map((name,i)=>({name,text:who(i),type:'玩家',fn:()=>go('players',{pid:i})})),
 ...mods.map(({name})=>({name,text:mod(name),type:'模块',fn:()=>go('modules',{mod:name})})),
 ...activeRuns.map(r=>({name:'第 '+r.id+' 场 '+r.date,text:icon('play')+'第 '+r.id+' 场 · '+r.date,type:'对局',fn:()=>jump(r.id,0,0)}))]
 const render=()=>{
   const list=data.filter(d=>d.name.toLowerCase().includes(q.value.toLowerCase().trim()))
   results.innerHTML=list.map(d=>`<button>${d.text}<span class="muted tiny" style="margin-left:auto">${d.type}</span></button>`).join('')||'<div class="empty">没有匹配项</div>'
   results.querySelectorAll('button').forEach((b,i)=>b.onclick=()=>{dialog.close();list[i].fn()})
 }
 q.oninput=render
 q.onkeydown=e=>{if(e.key==='Enter')results.querySelector('button')?.click()}
 render();q.focus()
}
const sources=()=>[['反馈',collaborating()?'反馈含团队':'反馈含本机'],['原始','原始反馈'],['即时','即时反馈'],['局后','局后回忆'],[collaborating()?'团队':'本机',collaborating()?'团队标记':'本机标记'],['推断','自动推断'],['全部','全部含推断']]
let markerKey,pinKey
function readList(k){
 try{const a=JSON.parse(localStorage.getItem(k));return Array.isArray(a)?a:[]}catch{return []}
}
const rawPlayer=(rid,pid)=>all.find(r=>r.id===rid)?.players[pid]
function notesAll(rid,pid){
 return [...(rawPlayer(rid,pid)?.notes||[]),...marks().filter(n=>n.rid===rid&&n.pid===pid)].sort((a,b)=>a.t-b.t)
}
function setNotes(label){
 filters.notes=label
 refresh()
}
function refresh(patch={}){
 current={...current,...patch}
 history.replaceState(viewHistory(),'',route(page,current))
 render()
}
function saveList(k,list){
 try{localStorage.setItem(k,JSON.stringify(list));return true}catch{toast('浏览器存储不可用，本次修改未保存');return false}
}
function removeMark(key){
 const d=modal(collaborating()?'删除团队标记':'删除本机标记','<p>删除后无法恢复，原始记录不会改变。</p><div role="alert" class="negative"></div><div class="row" style="margin-top:16px"><button class="btn" id="cancel">取消</button><button class="btn primary" id="remove">删除标记</button></div>')
 d.querySelector('#cancel').onclick=()=>d.close()
 d.querySelector('#remove').onclick=async()=>{
  if(await updateMarks(marks().filter(n=>n.key!==key),d)){d.close();refresh();toast(collaborating()?'已删除团队标记':'已删除本机标记')}
 }
}
function mark(rid,pid,t){
 const d=modal('新增体验标记',`<form class="stack">
  <div class="row">第  ${rid} 场<select aria-label="标记玩家" name="pid">${all.find(r=>r.id===rid).players.map(({name},i)=>'<option value="'+i+'" '+(i===pid?'selected':'')+'>'+name+'</option>').join('')}</select>
  <input name="t" type="number" required style="width:85px" min="0" max="${all.find(r=>r.id===rid).minutes}" value="${t}" aria-label="标记分钟">分钟</div>
  <label class="row">体验类型 <select name="type">${['爽点','挫败','发现','配合','疑似数值问题'].map(s=>'<option>'+s+'</option>').join('')}</select></label>
  <textarea name="text" maxlength="280" rows="4" placeholder="当时拿到了什么，想试什么，为什么改变选择？" aria-label="体验详情" required></textarea>
  <div class="between"><span class="muted tiny">${collaborating()?'团队可见':'仅本机可见'} · 纳入反馈统计</span><button type="submit" class="btn primary">保存标记</button></div>
 <div role="alert" class="negative"></div></form>`)
 d.querySelector('form').onsubmit=async e=>{
   e.preventDefault()
   const f=new FormData(e.target),text=f.get('text').trim()
   if(!text)return toast('请填写标记内容')
   const row={rid,pid:+f.get('pid'),t:+f.get('t'),type:f.get('type'),key:Date.now(),text,source:collaborating()?'团队':'本机'}
   if(!await updateMarks([...marks(),row],d))return
   if(!['反馈','全部',row.source].includes(filters.notes))filters.notes='反馈'
   d.close()
   refresh(page==='replay'?{rid,pid:row.pid,t:row.t,filter:'标记',listPage:0}:{})
   toast(collaborating()?'标记已同步到团队':'已保存本机标记')
 }
}
const pins=()=>readList(pinKey).filter(x=>rawPlayer(x.rid,x.pid)&&Number.isInteger(x.t)&&x.t>=0&&x.t<rawPlayer(x.rid,x.pid).minutes.length).slice(0,4)
const same=(e,rid,pid,t)=>e.rid===rid&&e.pid===pid&&e.t===t
function pin(rid,pid,t){
 const a=pins(),i=a.findIndex(e=>same(e,rid,pid,t))
 if(i>=0)a.splice(i,1)
 else if(a.length<4)a.push({rid,pid,t})
 else return toast('最多保留 4 条，请在多场对比中移除一条')
 if(saveList(pinKey,a)){refresh();toast(i<0?'已加入对比 · '+a.length+' / 4':'已移出对比')}
}
function route(name,s){
 const args=new URLSearchParams()
 if(workspace||originKey!=='sim')args.set('dataset',originKey)
 if(workspace&&originKey!=='sim')workspace.appendArchive(args,range)
 if(filters.v)args.set('version',filters.v)
 if(filters.recent!==32)args.set('recent',filters.recent)
 if(filters.notes!=='反馈')args.set('notes',filters.notes)
 for(const [k,v] of Object.entries(s)){
   if(!publicField(k,v))continue
   if(k==='pairView'&&v==='graph'){args.set('view','graph');continue}
   const key=k==='rid'?'run':k==='pid'?'player':k
   args.set(key,typeof v==='string'&&/^(?:-?[\d.]+|true|false)$/.test(v)?'~'+v:v)
 }
 return '#'+name+(args.size?'?'+args:'')
}
function publicField(k,v){
 if(k==='view')return false
 return /^[a-zA-Z][a-zA-Z0-9]*$/.test(k)&&!/query|draft|note|^text$|remov|history|saved|error|editing|delet|answer|constructor|prototype|^toString$/i.test(k)&&['number','string','boolean'].includes(typeof v)&&String(v).length<220&&!/[<>"'&\\]/.test(v)
}
// Only public view parameters in the URL survive on shared browsers.
function viewHistory(y=window.scrollY){
 return workspace?{y}:{page,s:current,y,filters:{...filters}}
}
async function copyView(){
 const url=location.href.split('#')[0]+route(page,current)
 try{await navigator.clipboard.writeText(url);toast(workspace?.viewer?'已复制视图定位，不含查看权限。':workspace?'已复制视图链接 · 团队成员登录后可查看':'已复制当前视图链接 · 不含本机备注和实验内容')}
 catch{const d=modal('复制视图链接','<input readonly value="'+esc(url)+'" style="width:100%">');d.querySelector('input').select()}
}
function go(name,s={}){
 if(!pages[name]||workspace?.busy)return
 dialog.close()
 document.body.classList.remove('open')
 history.replaceState(viewHistory(),'')
 page=name;current=s
 const targets=page==='compare'&&s.slots?s.slots.split(',').map(x=>+x.split(':')[0]):[page==='life'&&s.uid?+s.uid.slice(1).split('-')[0]:s.rid]
 if(targets.some(id=>id&&!activeRuns.some(r=>r.id===id))){
   toast(workspace?'已清除本页的二次筛选':'已切换至全部场次，以显示筛选范围外的样本')
   filters.v='';filters.recent=32
 }
 history.pushState(viewHistory(0),'',route(name,s))
 render();window.scrollTo(0,0)
}
function jump(rid,pid,t){go('replay',{rid,pid,t})}
function render(){
 cleanup?.()
 rows=null
 const [key,title,,group,subtitle]=menu.find(m=>m[0]===page)
 document.title=title+' · PAWA 试玩实验室'
 const markers=marks()
 const sample=all.map(r=>({...r,players:r.players.map(p=>({...p,notes:[...p.notes,...markers.filter(n=>n.rid===r.id&&n.pid===p.id)].filter(n=>filters.notes==='全部'||(filters.notes==='反馈'?n.source!=='推断':filters.notes==='原始'?['即时','局后'].includes(n.source):n.source===filters.notes)).sort((a,b)=>a.t-b.t)}))}))
 if(filters.v&&!sample.some(r=>r.version===filters.v))filters.v=''
 activeRuns=sample.filter(r=>!filters.v||filters.v===r.version).slice(0,filters.recent)
 const extraPage=workspacePages.has(page)
 const c={...ui,archive,range,status,versions:status.versions||[...new Set(sample.map(r=>r.version))],shared:workspace?.shared(),isLive:originKey!=='sim',sourceKey:originKey,exportCSV:csv,runs:activeRuns,all:sample,people,colors,mods,s:current,go,jump,toast,modal,download,
  pins:pins(),pin,notesAll,mark,setNotes,removeMark,growth:classify,noteFilter:filters.notes,
  pinBtn(rid,pid,t){
    const has=c.pins.some(x=>same(x,rid,pid,t))
    return c.btn(icon(has?'check':'plus',14)+(has?'已固定':'对比'),()=>pin(rid,pid,t),'small '+(has?'accent':''))
  },
  clearPins(){if(saveList(pinKey,[]))refresh()},
  exportData:r=>{rows=r},
  set(patch){
    const scrub=document.activeElement?.id==='scrub'
    const jumpUp=page==='replay'&&patch.t!=null&&window.scrollY>450
    current={...current,...patch}
    if(patch.listPage==null&&page==='replay'&&(patch.filter!=null||patch.rid!=null))current.listPage=0
    if(page==='anomalies'&&patch.offset==null)current.offset=0
    if(page==='replay'&&activeRuns.length)current.rid??=activeRuns[0].id
    history.replaceState(viewHistory(),'',route(page,current))
    render()
    if(scrub)$('#scrub')?.focus({preventScroll:true})
    if(jumpUp)$('#view .grid2')?.scrollIntoView({block:'center'})
    if(page==='builds'&&patch.branchSeat)$('#view .bl-row')?.closest('.panel')?.scrollIntoView({block:'start'})
    if(page==='versions'&&(patch.draft||patch.newNote||patch.expSaved))window.scrollTo(0,0)
  }
 }
 const bind=ui.controls(c)
 const html=collaborating()&&!c.shared&&!['members','reports','archive'].includes(page)?
   c.card('暂时无法读取协作记录','<p>请点上方同步重试，避免覆盖其他成员的修改。</p>'):
   extraPage||activeRuns.length||c.shared&&page==='versions'?pages[page](c):c.card(status.error?'暂时无法读取记录':'还没有这类联机记录',`<div class="stack"><p>${status.error?esc(status.errorText||'请检查后台服务并刷新。'):originKey==='live'?'在大厅创建普通联机房并进入地图，保持匿名试玩记录开启。':'从测试房进入后，约 5 秒发送一批数据。'}数据写入后请${workspace?'同步':'刷新'}。</p><div class="row"><a class="btn primary" href="${workspace?'https://pawa.dev/':'http://127.0.0.1:18768/'+(originKey==='live'?'?play':'')}" target="_blank" rel="noopener">${workspace?'打开线上游戏':originKey==='live'?'进入普通联机房':'进入测试房'}</a>${c.btn('查看模拟样本',()=>changeSource('sim'))}</div></div>`)
 if(c.viewState){current={...current,...c.viewState};history.replaceState(viewHistory(),'',route(page,current))}
 const extra=page==='overview'&&c.report?'<button type="button" id="report" class="btn primary">'+icon('FileText',16)+' 试玩报告</button>':''
 const sideY=$('#side')?.scrollTop||0
 $('#stage').innerHTML=`
 <div class="veil"></div><aside id="side"><a class="brand" href="#overview"><img src="./mark.svg" alt=""><strong>PAWA</strong><small>LAB</small></a>
 <nav id="nav" aria-label="页面导航">${menu.map(([id,label,ic,g],i)=>`${!i||menu[i-1][3]!==g?'<h3>'+g+'</h3>':''}<a href="#${id}" class="${key===id?'active':''}" ${key===id?'aria-current="page"':''}>${icon(ic,18)}${label}${id==='assistant'?'<small>本机</small>':id==='compare'&&c.pins.length?'<small>'+c.pins.length+'</small>':''}</a>`).join('')}</nav>
 <div class="sidefoot"><button class="about"><span class="ticon orange">${icon('Gamepad2',19)}</span><div class="flex1"><strong>试玩工作区</strong><div class="muted tiny">${modes[originKey]} · ${activeRuns.length} 场</div></div>${icon('help',16)}</button></div></aside>
 <main id="main">
 <div class="top between">
 <div class="row breadcrumb"><button class="iconbtn menu" aria-label="打开导航">${icon('menu',21)}</button><span class="desk muted">试玩实验室</span><span class="desk muted">${icon('chevron',14)}</span><b>${title}</b></div>
 <div class="row" style="gap:14px"><button type="button" class="iconbtn" id="copyview" title="复制当前视图链接" aria-label="复制当前视图链接">${icon('link')}</button><button class="searchbar" id="finder" aria-label="查找">${icon('search',16)}<span>搜索模块、玩家…</span><kbd>Ctrl K</kbd></button><select class="dataset" aria-label="数据集" id="dataset">${Object.entries(modes).filter(([k])=>local||k==='sim').map(([k,v])=>`<option value="${k}" ${k===originKey?'selected':''}>${v}</option>`).join('')}</select><button class="iconbtn about desk" aria-label="数据与口径">${icon('CircleHelp',19)}</button></div>
 </div>
 <div class="content">
 <div class="between titlebar">
 <div><h1>${title}</h1><p class="muted">${page==='overview'&&activeRuns.length?activeRuns.at(-1).date.replaceAll('-','.')+' – '+activeRuns[0].date.replaceAll('-','.')+'　·　'+activeRuns.length+' 场试玩　·　'+activeRuns.reduce((n,r)=>n+r.players.length,0)+' 人局':subtitle}</p></div>
 <div class="row tools" ${extraPage?'hidden':''}>
 <label>${icon('Layers3',16)}<select id="version" aria-label="版本筛选">${['',...new Set(all.map(r=>r.version).sort())].map(v=>`<option value="${v}" ${filters.v===v?'selected':''}>${v?'版本 '+v:'全部版本'}</option>`).join('')}</select></label>
 <label>${icon('calendar',16)}<select id="recent" aria-label="场次筛选">${[32,16,8,4,1].map(t=>`<option value="${t}" ${t===filters.recent?'selected':''}>${t===32?(originKey==='sim'?'全部场次':workspace?'本页全部场次':'最近 32 场'):'最近 '+t+' 场'}</option>`).join('')}</select></label>
 <label>${icon('note',15)}<select id="source-filter" aria-label="标记来源">${sources().map(([v,label])=>`<option value="${v}" ${filters.notes===v?'selected':''}>${label}</option>`).join('')}</select></label>
 <button type="button" class="btn" id="csv">${icon('download',16)} 导出 CSV</button>
 ${extra}
 </div></div>
 ${workspace?workspace.bar(originKey,status,range,page):''}
 ${c.isLive&&!extraPage?`<div class="inset between capture"><span>${badge(modes[originKey],originKey==='test'?'orange':'green')}　${all.length} / ${status.total||0} 场 · ${status.at} 读取　${status.warnings?status.warnings+' 份记录需检查 · ':''}席位仅在本局有效 · 实物按装配推定 · 命中链为客户端估算</span><div class="row">${workspace?'':`<button id="reload" class="btn small">${icon('refresh',14)} 刷新记录</button>`}<button class="btn small about">采集口径</button></div></div>`:''}
 <div id="view" class="stack">${html}</div>
 </div></main>`
 $('#side').scrollTop=sideY
 $('#stage').querySelectorAll('a[href^="#"]').forEach(a=>{const pageKey=a.hash.slice(1);if(c.isLive||workspace)a.href=route(pageKey,{})
 a.onclick=e=>{if(!e.ctrlKey&&!e.metaKey){e.preventDefault();go(pageKey)}}})
 $('.menu').onclick=()=>document.body.classList.add('open')
 $('.veil').onclick=()=>document.body.classList.remove('open')
 $('#finder').onclick=search
 $('#stage').querySelectorAll('.about').forEach(b=>b.onclick=about)
 $('#copyview').onclick=copyView
 $('#source-filter').onchange=e=>setNotes(e.target.value)
 $('#csv').onclick=()=>csv()
 $('#csv').disabled=!rows||rows.length<=1
 $('#csv').title=rows?.length>1?'导出当前视图 '+(rows.length-1)+' 行':'当前筛选没有可导出的记录'
 if(rows?.length>1)$('#csv').insertAdjacentText('beforeend',' · '+(rows.length-1)+' 行')
 $('#dataset').onchange=e=>changeSource(e.target.value)
 if($('#reload'))$('#reload').onclick=async e=>{e.currentTarget.disabled=true;if(await dataset(originKey,true)){render();toast(status.error?'读取失败':'已刷新联机记录')}}
 if(workspace){
   if($('#team-member'))$('#team-member').onclick=()=>go('members')
   if($('#team-copy'))$('#team-copy').onclick=()=>workspace.copyTeam(route(page,current))
   $('#team-out').onclick=workspace.logout
   $('#team-archive').onclick=()=>go('archive')
   if($('#team-reset'))$('#team-reset').onclick=()=>archive({},originKey,page)
   $('#team-sync').onclick=async e=>{
    if(workspace.busy)return
    e.currentTarget.disabled=true
    if(await dataset(originKey,true)){
     render()
     toast(status.error||collaborating()&&!workspace.shared()?'部分记录暂时无法读取':'已同步最新记录')
    }
   }
   if(extraPage&&rows?.length>1){
    const csvButton=$('#csv')
    $('.titlebar').append(csvButton)
   }
 }
 if(extra)$('#report').onclick=c.report
 $('#version').onchange=$('#recent').onchange=()=>{
  filters.v=$('#version').value
  filters.recent=Number($('#recent').value)
  current={}
  history.replaceState(viewHistory(0),'',route(page,current))
  render()
 }
 const unbind=bind($('#view'))
 const disconnect=workspace?.bind($('#view'),c,page)
 cleanup=()=>{unbind?.();disconnect?.()}
}
async function loadState(){
 if(!booted||hosted&&!workspace?.active)return
 const [key,query]=location.hash.slice(1).split('?')
 const params=new URLSearchParams(query)
 const s=history.state
 const keyData=params.get('dataset')
 const source=hosted?(['sim','test','live'].includes(keyData)?keyData:'live'):local&&['test','live'].includes(keyData)?keyData:'sim'
 const next=hosted&&source!=='sim'?workspace.archiveParams(params):{}
 if(!await dataset(source,false,next))return
 const target=params.get('run')||params.get('uid')?.match(/^S(\d+)-/)?.[1]
 if(workspace&&source!=='sim'&&/^\d+$/.test(target)&&!all.some(r=>r.id===+target)&&!next.id&&!workspacePages.has(key)){
   if(!await dataset(source,true,{id:target,page:1,limit:16}))return
 }
 page=Object.hasOwn(pages,key)?key:'overview'
 current=s?.page===page?s.s||{}:{}
 if(s?.filters)Object.assign(filters,s.filters)
 else{
   filters.v=all.some(r=>r.version===params.get('version'))?params.get('version'):''
   filters.recent=[1,4,8,16,32].includes(+params.get('recent'))?+params.get('recent'):32
   filters.notes=sources().find(x=>x[0]===params.get('notes'))?.[0]||'反馈'
   for(const [key,val] of params){
     if(!publicField(key,val)||['view','version','recent','dataset','aPage','aLimit','aFrom','aTo','aVersion','aId','aQ'].includes(key))continue
     const k=key==='run'?'rid':key==='player'?'pid':key
     current[k]=val.startsWith('~')?val.slice(1):val==='true'?true:val==='false'?false:/^-?\d+(\.\d+)?$/.test(val)&&Math.abs(+val)<Number.MAX_SAFE_INTEGER?+val:val
   }
   if(page==='combos'&&params.get('view')==='graph'){current.pairView='graph';delete current.view}
 }
 dialog.close()
 document.body.classList.remove('open')
 render()
 window.scrollTo(0,s?.y||0)
}
history.scrollRestoration='manual'
window.addEventListener('popstate',()=>{if(!workspace?.hasLink)loadState()})
window.addEventListener('hashchange',()=>{if(workspace?.hasLink)boot().catch(()=>toast('无法打开团队查看链接，请重试。'))})
window.addEventListener('keydown',e=>{
 if(!booted||hosted&&!workspace?.active)return
 if(e.key==='Escape')document.body.classList.remove('open')
 if((e.ctrlKey||e.metaKey)&&e.key.toLowerCase()==='k'){e.preventDefault();if(!dialog.open)search()}
})
async function boot(){
 if(hosted){
   if(!workspace){
     const {createTeam}=await import('./team.js')
     workspace=createTeam(ui,{toast,modal,download})
   }
   if(!await workspace.start())return
   if(!booted)for(const [key,label,ic,description,fn] of workspace.pages){
     workspacePages.add(key)
     menu.push([key,label,ic,'团队研发',description])
     pages[key]=fn
   }
 }
 booted=true
 await loadState()
}
boot().catch(()=>{$('#stage').innerHTML='<div class="empty">无法加载试玩后台，请刷新页面重试。</div>'})
