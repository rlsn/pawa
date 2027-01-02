const $=(root,selector)=>root.querySelector(selector)
const labels={markers:'体验标记',surveys:'局后问卷',experiments:'实验记录',checked:'异常核对',checkedRaw:'逐条核对',changes:'数值改动'}
const scopeName={live:'联机记录',sim:'模拟数据'}
const release=/^(?:dev|\d{1,8}(?:\.\d{1,8}){0,3})$/
const validDate=value=>/^\d{4}-\d{2}-\d{2}$/.test(value||'')&&Number.isFinite(Date.parse(value))
const ymd=(offset=0)=>new Date(Date.now()+8*3600000+offset*86400000).toISOString().slice(0,10)
const dateTime=t=>t&&Number.isFinite(+new Date(t))?new Date(t).toLocaleString('zh-CN',{hour12:false,timeZone:'Asia/Shanghai'}):'—'
const same=(a,b)=>JSON.stringify(a)===JSON.stringify(b)
const notice='<div role="alert" class="negative tiny" aria-live="polite"></div>'
function fields(f){return Object.fromEntries(new FormData(f))}
function handle(f,fn){
 f.onsubmit=async e=>{
  e.preventDefault()
  const alert=$(f,'[role=alert]'),button=$(f,'button[type=submit]')
  if(button?.disabled)return
  if(alert)alert.textContent=''
  if(button)button.disabled=true
  try{await fn(fields(f),f)}
  catch(e){if(alert)alert.textContent=e.message}
  finally{if(button)button.disabled=false}
 }
}
const positive=(v,d)=>Number.isSafeInteger(+v)&&+v>0?+v:d
export function archiveParams(params){
 const data={page:positive(params.get('aPage'),1),limit:[8,16,32].includes(+params.get('aLimit'))?+params.get('aLimit'):16}
 for(const [k,p] of [['from','aFrom'],['to','aTo'],['version','aVersion'],['q','aQ'],['id','aId']]){
  const s=params.get(p)
  if(!s||s.length>64)continue
  if(k==='from'||k==='to'){if(validDate(s))data[k]=s}
  else if(k==='id'){if(positive(s,0))data[k]=String(+s)}
  else data[k]=s
 }
 return data
}
export function appendArchive(params,archive){
 for(const [k,v] of Object.entries(archive))if(v!==''&&v!=null&&(k!=='page'||+v!==1)&&(k!=='limit'||+v!==16))params.set('a'+k[0].toUpperCase()+k.slice(1),v)
}
function normalize(key,data){
 if(key==='surveys')return Object.entries(data)
 return data.map(x=>[String(key==='markers'?x.key:key.startsWith('checked')?x:x.id),x])
}
// Preserve simultaneous edits to distinct records from two open tabs without losing either.
export function mergeDocs(base,patch,remote){
 const merged={}
 for(const [key,changed] of Object.entries(patch)){
  if(!(Object.hasOwn(labels,key)))throw Error('未知协作类型')
  const old=new Map(normalize(key,base[key])),next=new Map(normalize(key,changed)),latest=new Map(normalize(key,remote[key]))
  const inserted=[]
  for(const id of new Set([...next.keys(),...old.keys()])){
   if(same(old.get(id),next.get(id)))continue
   if(!same(old.get(id),latest.get(id))&&!same(next.get(id),latest.get(id)))throw Error('这条记录已在另一个窗口修改。请先复制你的内容，刷新后核对两份修改。')
   if(!next.has(id))latest.delete(id)
   else if(!latest.has(id))inserted.push([id,next.get(id)])
   else latest.set(id,next.get(id))
  }
  const rows=[...inserted,...latest]
  merged[key]=key==='surveys'?Object.fromEntries(rows):rows.map(([,x])=>x)
 }
 return merged
}
export function createWorkspace(ui,actions){
 const {icon,esc,badge,card,table,num,pct}=ui
 const {toast,modal,download}=actions
 const bus=typeof BroadcastChannel==='function'?new BroadcastChannel('pawa-labs'):null
 const apiUrl=(path,args={})=>{
   const url=new URL('./api/'+path,location.href)
   for(const [k,v] of Object.entries(args))if(v!=null&&v!=='')url.searchParams.set(k,v)
   return url.href
 }
 let doc,writing=false,source=null
 async function api(path,options={}){
   let res,data
   const {body,method=body?'POST':'GET',query,signal}=options
   try{
     res=await fetch(apiUrl(path,query),{method,cache:'no-store',credentials:'same-origin',signal,redirect:'error',
       headers:{Accept:'application/json',...(body?{'Content-Type':'application/json'}:{})},
       body:body?JSON.stringify(body):undefined})
     data=await res.json()
   }catch(err){if(err.name==='AbortError')throw err;throw Error('后台没有回答，请检查运行它的终端。')}
   if(!res.ok)throw Object.assign(Error(data?.error||'请求失败，请重试。'),{status:res.status,latest:data?.latest})
   return data
 }
 if(bus)bus.onmessage=e=>{if(doc&&e.data?.source===doc.source&&e.data.version>doc.version)toast('另一个窗口更新了记录，可点击同步查看。')}
 async function save(base,docs){
   if(writing)throw Error('上一条记录正在同步，请稍后重试。')
   if(doc!==base)throw Error('数据已切换，请刷新页面后核对。')
   writing=true
   async function put(version,patch){return api('team',{method:'PUT',body:{source:base.source,version,docs:patch}})}
   try{
     let updated
     try{updated=await put(base.version,docs)}
     catch(e){
       if(e.status!==409||!e.latest?.docs)throw e
       updated=await put(e.latest.version,mergeDocs(base.docs,docs,e.latest.docs))
     }
     bus?.postMessage({source:updated.source,version:updated.version})
     if(doc!==base)throw Error('记录已保存，刷新后可查看最新内容。')
     doc=updated
   }finally{writing=false}
 }
 function shared(){
   if(!doc)return null
   const base=doc
   return {docs:base.docs,save:patch=>save(base,patch)}
 }
 const changeLog=(key)=>labels[key]||'更新'
 const ago=t=>t?dateTime(t)+'（北京时间）':'还没有'
 function origin(c){
   return card('数据来源','<div data-status class="muted">正在读取…</div>')+
    card('本机记录 · '+scopeName[c.sourceKey],`<div class="stack"><p class="tiny muted">体验标记、问卷、实验、数值改动和异常核对保存在这台电脑的 tools-local/lab 文件夹，不会上传。对比栏保留在当前浏览器。</p><div data-history>正在读取…</div></div>`)
 }
 function showStatus(host,{pull,lastBackup:b,schedule}){
   host.innerHTML=ui.table(['项目','状态'],[
    ['来源',pull.from==='ssh'?'房间服务器，经 SSH，每 '+num(pull.every)+' 秒取一次':'本机文件夹'],
    ['最近一次取回',esc(pull.at?ago(pull.at):'还没有')],
    ['服务器上的记录',pull.at?num(pull.files)+' 份':'—'],
    ...(pull.error&&pull.from==='ssh'||pull.error&&!pull.at?[['提示','<span class="negative">'+esc(pull.error)+'</span>']]:[]),
    ['日报与本机备份','每日 '+esc(schedule)+' · '+(b?'上次 '+dateTime(b.createdAt)+' · '+num(b.files)+' 份文件 · '+num(b.bytes/1024)+' KB':'还没有备份')]])
 }
 function changes(c){
   const notes=c.shared.docs.changes,experiments=c.shared.docs.experiments
   const fields=[['version','目标版本'],['priorVersion','原版本'],['parameter','参数或规则'],['before','调整前'],['after','调整后'],['reason','调整原因 / 验证结果']]
   const versions=[...new Set([...c.versions,...notes.map(n=>n.version)])]
   const choice=versions.includes(c.s.changeVersion)?c.s.changeVersion:''
   const rows=notes.filter(n=>!choice||n.version===choice)
   const experiment=n=>experiments.find(x=>x.id===n.experimentId)
   const edit=(record={})=>{
     const d=modal(record.id?'编辑数值改动':'记录数值改动',`<form class="team-form">
       <label>改动日期<input type="date" name="date" required value="${esc(record.date||ymd())}"></label>
       <div class="team-fields">${fields.map(([k,label])=>`<label>${label}<input name="${k}" ${['version','parameter','before','after'].includes(k)?'required':''} value="${esc(record[k]??(k==='version'?(choice||c.versions[0]||''):''))}" maxlength="${k==='reason'?700:k.includes('ersion')?40:160}" ${k.toLowerCase().includes('version')?'list="build-tags"':''}></label>`).join('')}</div>
       <datalist id="build-tags">${versions.map(v=>`<option value="${esc(v)}"></option>`).join('')}</datalist>
       <label>关联实验<select name="experimentId"><option value="">暂不关联</option>${experiments.map(x=>`<option value="${esc(x.id)}" ${x.id===record.experimentId?'selected':''}>${esc(x.title)}</option>`).join('')}</select></label>
       <p class="muted tiny">本记录用于版本追踪，不会更改游戏配置。</p>${notice}<button type="submit" class="btn primary">保存改动记录</button></form>`)
     handle($(d,'form'),async values=>{
       for(const k in values)values[k]=values[k].trim()
       if(!values.version||!values.parameter||!values.before||!values.after)throw Error('请填写目标版本、参数和前后数值。')
       const n={...values,id:record.id||String(Date.now())}
       await c.shared.save({changes:[n,...notes.filter(x=>x.id!==n.id)]})
       d.close();c.set({changeVersion:n.version,changePage:0});toast('已保存')
     })
   }
   function remove(n){
     const d=modal('删除改动记录',`<form class="team-form"><p>删除 ${esc(n.version)} 中「${esc(n.parameter)}」的记录？</p>${notice}<button type="submit" class="btn primary">确认删除</button></form>`)
     handle($(d,'form'),async()=>{await c.shared.save({changes:notes.filter(x=>x.id!==n.id)});d.close();c.set({})})
   }
   const page=Math.min(Math.floor(Math.max(rows.length-1,0)/10),Math.max(0,Math.trunc(c.s.changePage)||0))
   c.exportData([['日期',...fields.map(x=>x[1]),'实验'],...rows.map(n=>[n.date,...fields.map(([k])=>n[k]),experiment(n)?.title])])
   const list=rows.slice(page*10,page*10+10).map(n=>{
     const x=experiment(n)
     return `<div class="team-change"><div class="between"><span class="row">${badge(esc(n.version),'blue')}<b>${esc(n.parameter)}</b></span>
      <span class="tiny muted">${esc(n.date)}${n.author?' · '+esc(n.author):''}</span></div>
      <div class="team-values"><span class="muted">${esc(n.priorVersion||'原值')}　${esc(n.before)}</span> ${icon('arrow',15)} <b>${esc(n.after)}</b></div>
      ${n.reason?'<p>'+esc(n.reason)+'</p>':''}
      <div class="between"><div class="row">${x?c.btn('关联实验 · '+esc(x.title),()=>c.go('versions',{draft:x}),'small'):n.experimentId?'实验已删除':''}
      ${c.isLive&&release.test(n.version)?c.btn('查看该版本对局',()=>c.archive({version:n.version}),'small'):''}</div><div class="row">${c.btn('编辑',()=>edit(n),'small')}${c.btn('删除',()=>remove(n),'small ghost')}</div></div></div>`
   }).join('')
   return card('参数调整 · '+rows.length+' 条',`<div class="stack">${list||'<div class="empty">暂时没有调整记录。可按版本填写参数值和复测依据。</div>'}
    <div class="row">${page?c.btn('上一页',()=>c.set({changePage:page-1}),'small'):''}${(page+1)*10<rows.length?c.btn('下一页',()=>c.set({changePage:page+1}),'small'):''}</div></div>`,
    `<div class="row">${c.sel('changeVersion',[['','所有目标版本'],...versions.map(v=>[v,v])],'')}${c.btn('记录改动',()=>edit(),'primary small')}</div>`)
 }
 function archive(c){
   if(!c.isLive)return card('全部历史',`<div class="stack"><p>联机记录从房间服务器取回。模拟数据的 32 场始终在本机生成。</p><div class="row">${c.btn('查看联机记录',()=>c.archive({},'live'))}</div></div>`)
   const {page=1,pages=1,limit=16,total,hasMore}=c.status,query=c.range
   const show=data=>{
    if(data.from&&data.to&&data.from>data.to)throw Error('开始日期不可晚于结束日期。')
    data.version=data.version.trim()
    if(data.version&&!release.test(data.version))throw Error('请使用实际版本号，例如 0.23.1 或 dev。')
    c.archive(data)
   }
   const form=`<form class="team-filter" ${c.on(e=>{e.preventDefault();try{show(fields(e.target))}catch(err){c.toast(err.message)}},'submit')}>
    <label>起始日期<input type="date" name="from" value="${esc(query.from)}"></label>
    <label>结束日期<input type="date" name="to" value="${esc(query.to)}"></label>
    <label>版本<input type="text" name="version" maxlength="40" value="${esc(query.version)}" list="archive-tags" placeholder="全部版本"></label><datalist id="archive-tags">${c.versions.map(v=>`<option value="${esc(v)}"></option>`).join('')}</datalist>
    <label class="team-search">查找<input name="q" maxlength="64" placeholder="场次编号、版本或日期" value="${esc(query.q||query.id)}"></label>
    <label>每页<select name="limit">${[8,16,32].map(n=>`<option ${n===limit?'selected':''}>${n}</option>`).join('')}</select></label>
    <button class="btn primary" type="submit">查询</button>${c.btn('重置',()=>c.archive({}),'ghost')}</form>`
   const stamp=r=>r.capture.active?'记录中':r.capture.ended?'已结束':'尾段未确认'
   const head=['开局 · 北京时间','版本','席位','时长','事件','人秒覆盖','状态']
   const data=r=>[dateTime(r.id),esc(r.version),r.players.length,num(r.capture.seconds)+' 秒',num(r.capture.events),pct(r.capture.observedSeconds,r.capture.expectedSeconds),stamp(r)]
   c.exportData([['场次',...head],...c.all.map(r=>[r.id,...data(r)])])
   const rows=c.all.map(r=>{
    const d=data(r)
    return [c.btn(d[0],()=>c.jump(r.id,0,0),'small ghost'),...d.slice(1,-1),badge(stamp(r),r.capture.active?'green':r.capture.ended?'blue':'orange'),
      c.btn('复盘',()=>c.jump(r.id,0,0),'small')+' '+c.btn('标记',()=>c.go('experience',{rid:r.id}),'small')]
   })
   const prev=page>1?c.btn('上一页',()=>c.archive({...query,page:page-1}),'small'):''
   const next=hasMore||page<pages?c.btn('下一页',()=>c.archive({...query,page:page+1}),'small'):''
   const paging=`<div class="between"><p class="muted tiny">共 ${num(total||0)} 场 · 已加载 ${c.all.length} 场 · 其他分析页使用当前页样本</p><div class="row">${prev}
    <form class="row" ${c.on(e=>{e.preventDefault();c.archive({...query,page:+e.target.elements.page.value})},'submit')}><input name="page" aria-label="历史页码" type="number" min="1" max="${Math.max(1,pages)}" value="${page}" required> / ${Math.max(1,pages)} 页 <button type="submit" class="btn small">跳转</button></form>${next}</div></div>`
   const warning=c.status.warnings?'<p class="negative tiny">读取时发现 '+num(c.status.warnings)+' 项警告，缺失的记录无法纳入分析。</p>':''
   return card('筛选全部历史',form)+card(scopeName[c.sourceKey],`<div class="stack">${paging}${warning}${c.status.error?'<p class="negative">'+esc(c.status.errorText||'历史记录读取失败，请重试。')+'</p>':table([...head,'操作'],rows)}</div>`,
    '<div class="row">'+c.btn('跨页分析',()=>c.go('reports'),'small')+c.btn('分析本页',()=>c.go('overview'),'small')+'</div>')
 }
 function reports(c){
   if(!c.isLive)return card('联机日报',`<div class="stack"><p>切换至联机记录后，可读取日报和历史汇总。</p><div class="row">${c.btn('查看联机记录',()=>c.archive({},'live','reports'))}</div></div>`)
   const source=c.sourceKey,a=c.range
   const scope={source,from:a.from,to:a.to,version:a.version,id:a.id,q:a.q}
   const cmd='node playtest-lab/ai.cjs'
   const connect=card('让 AI 读取数据',`<div class="team-stack">
     <p>后台运行时，这台电脑上的 AI 可直接使用下列命令。支持 MCP 的客户端可通过本机标准输入输出调用只读工具。</p>
     <pre class="team-code">${cmd} summary --source ${source}\n${cmd} mcp</pre>
     <p class="muted tiny">汇总和明细沿用「全部历史」筛选。</p>
     <div class="row">${[['summary','结构化汇总'],['runs','对局明细'],['daily','昨日日报']].map(([k,label])=>`<a href="${esc(apiUrl(k,k==='daily'?{source}:scope))}" rel="noopener" target="_blank" class="btn small">${label} ${icon('link',14)}</a>`).join('')}</div></div>`)
   const summary=card('跨页分析 · '+scopeName[source],`<div class="team-stack">
    <form data-summary class="team-form">
     <div class="team-fields"><label>起始日期<input type="date" name="from" value="${esc(a.from)}"></label><label>结束日期<input type="date" name="to" value="${esc(a.to)}"></label>
       <label>版本<input maxlength="40" name="version" value="${esc(a.version)}" placeholder="全部版本"></label>
       <label>${a.id?'精确场次编号':'查找'}<input maxlength="64" name="${a.id?'id':'q'}" value="${esc(a.id||a.q)}" placeholder="${a.id?'清空后选全部场次':'场次编号、版本或日期'}"></label></div>
     <label>关注的问题<input name="question" maxlength="500" placeholder="例如，哪些模块经常因预算不足而被跳过？"></label>
     <div class="between"><span class="tiny muted">按上方条件读取所有页，由本机按规则汇总。</span><button class="btn primary" type="submit">读取汇总</button></div>${notice}
    </form><div data-results class="team-stack"></div></div>`)
   const report=card('试玩日报',`<div class="team-stack"><form class="team-filter" data-daily><label>北京时间<input type="date" name="date" value="${ymd(-1)}" required max="${ymd()}"></label><button type="submit" class="btn primary">查看日报</button>${notice}</form>
    <div data-report-list class="row tiny muted"></div><div data-report class="team-stack">正在读取昨日记录…</div></div>`)
   return report+summary+connect
 }
 function bindReports(root,c,signal){
   if(!c.isLive)return
   const source=c.sourceKey,summary=$(root,'[data-summary]'),daily=$(root,'[data-daily]'),list=$(root,'[data-report-list]')
   const save=(host,title,filename,content,type)=>{
    const b=document.createElement('button')
    b.className='btn small';b.textContent=title
    b.onclick=()=>download(content,filename,type+';charset=utf-8')
    host.append(b)
   }
   handle(summary,async fields=>{
    if(fields.from&&fields.to&&fields.from>fields.to)throw Error('请检查日期顺序。')
    const target=$(root,'[data-results]')
    target.textContent='正在统计各页的记录…'
    try{
     const data=await api('summary',{query:{source,...fields},signal})
     const t=data.totals,shared=data.collaboration
     target.innerHTML=ui.stats([['对局',num(t.runs),'席位 '+num(t.players)+' 人局'],['战斗施放',num(t.casts),'受阻 '+num(t.blocked)+' 次'],['首领胜率',pct(t.wins,t.bosses),num(t.bosses)+' 次结算'],['抽取次数',num(t.draws),'传说 '+num(t.gold)+' 件']])+
      (data.answer?'<p class="inset">'+esc(data.answer)+'</p>':'')+
      '<p class="muted tiny">人秒覆盖 '+pct(t.observedSeconds,t.expectedSeconds)+' · 记录中 '+num(t.active)+' 场 · 缺失或不完整 '+num(t.partial)+' 场 · 漏批 '+num(t.missing)+' · 客户端丢弃 '+num(t.lost)+' 条</p>'+
      (shared?'<p class="muted tiny">本机补写 '+num(shared.markers)+' 条 · 问卷 '+num(shared.surveys)+' 份 · 自评成型 '+num(shared.formed)+' / '+num(shared.formed+shared.unformed)+' 份明确回答 · 数值改动 '+num(shared.changes)+' 条</p>':'')+
      (data.issues?.length?table(['观察项','出现次数','分母','说明'],data.issues.map(x=>[esc(x.title),num(x.count),num(x.denominator),esc(x.detail)])):'')+
      (data.versions?.length?'<details><summary>各版本对照 · '+num(data.versions.length)+' 个版本</summary>'+table(['版本','场次','人局','施放','受阻','首领胜率','抽取','传说','倒地','救援'],data.versions.map(x=>[esc(x.version),num(x.runs),num(x.players),num(x.casts),num(x.blocked),pct(x.wins,x.bosses),num(x.draws),num(x.gold),num(x.deaths),num(x.rescues)]))+'</details>':'')+
      (data.modules?.length?'<details><summary>模块明细 · 显示 '+num(data.modules.length)+' 件</summary>'+table(['模块','持有','装入','可归属施放','预算跳过','抽到','传说'],data.modules.map(x=>[esc(x.name),num(x.held),num(x.equipped),num(x.cast),num(x.blocked),num(x.draws),num(x.legendary)]))+'</details>':'')+
      (data.evidence?.length?table(['场次','席位','时间','证据'],data.evidence.slice(0,12).map(x=>[`<button class="btn small" type="button" data-run="${esc(x.id)}" data-player="${esc(x.pid)}" data-t="${esc(x.t)}">${dateTime(x.id)}</button>`,x.pid!=null?'席位 '+(+x.pid+1):'—',x.t!=null?num(x.t)+'′':'—',esc(x.text)])):'')+
      `<p class="muted tiny">${esc((data.limitations||[]).join(' '))} ${data.warnings?esc(data.warnings)+' 份记录需检查':''}</p>`
     target.querySelectorAll('[data-run]').forEach(b=>b.onclick=()=>c.archive({id:b.dataset.run},source,'replay',{rid:+b.dataset.run,pid:+b.dataset.player||0,t:+b.dataset.t||0}))
     save(target,'下载分析数据 JSON','PAWA-'+source+'-summary.json',JSON.stringify(data,null,2),'application/json')
    }catch(e){target.textContent='';throw e}
   })
   handle(daily,async({date})=>{
    const target=$(root,'[data-report]')
    target.textContent='正在读取日报…'
    try{
     const result=await api('daily',{query:{date,source},signal})
     target.innerHTML=`<div class="between"><span class="muted tiny">${esc(scopeName[source])} · ${esc(result.date)} · 生成于 ${dateTime(result.generatedAt)}</span><div data-downloads class="row"></div></div>
       <pre class="team-report">${esc(result.markdown)}</pre>`
     const links=$(target,'[data-downloads]')
     save(links,'下载 Markdown','PAWA-'+source+'-'+date+'.md',result.markdown,'text/markdown')
     save(links,'下载 JSON','PAWA-'+source+'-'+date+'.json',JSON.stringify(result,null,2),'application/json')
    }catch(e){target.textContent='';throw e}
   })
   daily.requestSubmit()
   api('reports',{signal}).then(({reports})=>{
    const items=reports.filter(x=>x.source===source).slice(0,8)
    if(!items.length)return
    list.textContent='近期日报'
    for(const {date} of items){
     const b=document.createElement('button')
     b.className='btn small';b.textContent=date
     b.onclick=()=>{if(!$(daily,'button').disabled){daily.elements.date.value=date;daily.requestSubmit()}}
     list.append(b)
    }
   }).catch(e=>{list.textContent=e.message})
 }
 function bind(root,c,page){
  const ctl=new AbortController(),signal=ctl.signal
  if(page==='reports')bindReports(root,c,signal)
  if(page==='source'){
   const status=$(root,'[data-status]'),activity=$(root,'[data-history]')
   api('status',{signal}).then(data=>showStatus(status,data)).catch(e=>status.textContent=e.message)
   api('history',{query:{source:c.sourceKey},signal}).then(data=>{
     activity.innerHTML=table(['版本','改动','北京时间'],data.history.map(x=>[num(x.version),esc(x.keys.map(changeLog).join('、')),dateTime(x.updatedAt)]))
   }).catch(e=>activity.textContent=e.message)
  }
  return ()=>ctl.abort()
 }
 function bar(key,status,range){
  const content=key==='sim'?'模拟样本':status.error?'数据读取失败':`${num(status.page||1)} / ${num(status.pages||1)} 页 · 共 ${num(status.total||0)} 场`
  const rangeText=[range.from&&range.from+' 起',range.to&&range.to+' 止',range.version&&'版本 '+range.version,range.id||range.q].filter(Boolean).join(' · ')
  return `<div class="between team-bar"><div class="row">
     <button class="btn small" id="team-archive">${icon('calendar',14)} 全部历史</button>
     <span>${content} ${esc(rangeText)}</span>
     ${key!=='sim'&&(rangeText||range.page>1)?'<button class="btn small ghost" id="team-reset">最新场次</button>':''}
    </div>
    <div class="row"><span class="${source?.error?'negative':'muted'}">${esc(!source?'':source.error&&(source.from==='ssh'||!source.at)?source.error+(source.at?' · 显示 '+dateTime(source.at)+' 的副本':''):source.from==='ssh'?source.at?'取回于 '+dateTime(source.at):'正在取回':'本机文件夹')}</span>
     <button id="lab-sync" class="btn small">${icon('refresh',14)} 同步</button>
     <button id="lab-source" class="btn small">数据来源</button></div></div>`
 }
 return {
   bind,bar,shared,appendArchive,archiveParams,
   get document(){return doc},
   get busy(){return writing},
   get problem(){return source?.from==='ssh'&&source.error||''},
   // fresh: fetch from the room server first, otherwise show what is here already
   async fetchSource(key,range,fresh){
     source=key==='sim'?null:(await api(fresh?'pull':'status',fresh?{method:'POST'}:{}).catch(e=>({pull:{error:e.message,from:'ssh'}}))).pull
     const [sharedData,records]=await Promise.allSettled([api('team',{query:{source:key}}),key==='sim'?{}:api('runs',{query:{source:key,...range}})])
     return {sharedData:sharedData.status==='fulfilled'?sharedData.value:null,
       records:records.status==='fulfilled'?records.value:{runs:[],error:true,errorText:records.reason.message}}
   },
   activate(sharedData){doc=sharedData},
   pages:[
    ['archive','全部历史','calendar','按日期、版本和场次编号查询联机记录。',archive],
    ['changes','数值改动','edit','按版本记录参数调整，关联复测实验与实际对局。',changes],
    ['reports','日报与 AI','FileText','查看按北京时间汇总的日报，或让 AI 读取联机数据。',reports],
    ['source','数据来源','FileText','查看记录从哪里来、何时取回，以及本机保存的内容。',origin]
   ]
 }
}
