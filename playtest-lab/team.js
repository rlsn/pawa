// A shared link carries its invitation in the fragment only. Consume it before
// any routing, export or navigation and keep it out of persistent storage.
const viewToken=/^[A-Za-z0-9_-]{43}$/
function viewLink(consume=false){
 const [page,query]=location.hash.split('?')
 const params=new URLSearchParams(query),values=params.getAll('view')
 // Older combination-graph links use the same field for their display mode.
 if(!values.some(v=>v!=='graph'))return null
 if(consume){
   params.delete('view')
   if(values.includes('graph'))params.set('view','graph')
   history.replaceState(null,'',page+(params.size?'?'+params:''))
 }
 return values.find(v=>viewToken.test(v))||''
}
const $=(root,selector)=>root.querySelector(selector)
const labels={markers:'体验标记',surveys:'局后问卷',experiments:'实验记录',checked:'异常核对',checkedRaw:'逐条核对',changes:'数值改动'}
const scopeName={live:'普通联机房',test:'联机测试房',sim:'模拟数据'}
const release=/^(?:dev|\d{1,8}(?:\.\d{1,8}){0,3})$/
const validDate=value=>/^\d{4}-\d{2}-\d{2}$/.test(value||'')&&Number.isFinite(Date.parse(value))
const ymd=(offset=0)=>new Date(Date.now()+8*3600000+offset*86400000).toISOString().slice(0,10)
const dateTime=t=>t&&Number.isFinite(+new Date(t))?new Date(t).toLocaleString('zh-CN',{hour12:false,timeZone:'Asia/Shanghai'}):'—'
const same=(a,b)=>JSON.stringify(a)===JSON.stringify(b)
const accountField=`<label>账号<input name="username" minlength="2" maxlength="40" autocomplete="username" placeholder="开发者账号" required></label>`
const passwordField=(label='新密码',name='password',newPassword=true)=>`<label>${label}<input name="${name}" type="password" autocomplete="${newPassword?'new-password':'current-password'}" minlength="${newPassword?12:1}" maxlength="256" required placeholder="${newPassword?'至少 12 个字符':'输入密码'}"></label>`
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
// Preserve simultaneous edits to distinct records without overwriting a colleague's answer.
export function mergeDocs(base,patch,remote){
 const merged={}
 for(const [key,changed] of Object.entries(patch)){
  if(!(Object.hasOwn(labels,key)))throw Error('未知协作类型')
  const old=new Map(normalize(key,base[key])),next=new Map(normalize(key,changed)),latest=new Map(normalize(key,remote[key]))
  const inserted=[]
  for(const id of new Set([...next.keys(),...old.keys()])){
   if(same(old.get(id),next.get(id)))continue
   if(!same(old.get(id),latest.get(id))&&!same(next.get(id),latest.get(id)))throw Error('这条记录已被其他成员修改。请先复制你的内容，刷新团队记录后核对两份修改。')
   if(!next.has(id))latest.delete(id)
   else if(!latest.has(id))inserted.push([id,next.get(id)])
   else latest.set(id,next.get(id))
  }
  const rows=[...inserted,...latest]
  merged[key]=key==='surveys'?Object.fromEntries(rows):rows.map(([,x])=>x)
 }
 return merged
}
export function createTeam(ui,actions){
 const {icon,esc,badge,card,table,num,pct}=ui
 const {toast,modal,download}=actions
 const stage=document.querySelector('#stage')
 const bus=typeof BroadcastChannel==='function'?new BroadcastChannel('pawa-team-session'):null
 const apiUrl=(path,args={})=>{
   const url=new URL('./api/'+path,location.href)
   for(const [k,v] of Object.entries(args))if(v!=null&&v!=='')url.searchParams.set(k,v)
   return url.href
 }
 let session,locked=false,doc,writing=false,invitation='',generation=0
 const username=()=>session?.user?.username
 const viewer=()=>session?.user?.role==='viewer'
 async function api(path,options={}){
   let res,data
   const {body,method=body?'POST':'GET',query,signal}=options
   try{
     res=await fetch(apiUrl(path,query),{method,cache:'no-store',credentials:'same-origin',signal,redirect:'error',
       headers:{Accept:'application/json',...(body?{'Content-Type':'application/json',...(session?.csrf&&path!=='view'?{'X-CSRF-Token':session.csrf}:{})}:{})},
       body:body?JSON.stringify(body):undefined})
     data=await res.json()
   }catch(err){if(err.name==='AbortError')throw err;throw Error('连接失败，请检查服务器后重试。')}
   if(!res.ok){
    if(res.status===401&&username()&&path!=='view')lock()
    throw Object.assign(Error(data?.error||'请求失败，请重试。'),{status:res.status,latest:data?.latest})
   }
   return data
 }
 function lock(){
   if(locked)return
   locked=true;session=doc=null;invitation=''
   document.querySelector('#dialog')?.close()
   stage.replaceChildren()
   // Never leave another account's dashboard or draft in a visible tab.
   history.replaceState(null,'',location.href)
   location.reload()
 }
 if(bus)bus.onmessage=e=>{
   if(e.data==='logout'||e.data==='account'&&username())lock()
   if(e.data==='sharing'){
     invitation=''
     if(viewer())lock()
     else document.querySelectorAll('[data-copy-team]').forEach(b=>b.remove())
   }
   if(doc&&e.data?.source===doc.source&&e.data.version>doc.version)toast('其他成员更新了协作记录，可点击同步查看。')
 }
 function showLogin(error=''){
  const init=session?.setupRequired
  const admin=session?.adminName
  const title=init?'创建首个管理员':'登录团队后台'
  stage.innerHTML=`<div class="team-login"><div class="panel">
   <div class="brand"><img src="./mark.svg" alt=""><strong>PAWA</strong><small>LAB</small></div>
   <h1>${title}</h1>
   <p class="muted">${init?'首次使用需要服务器提供的一次性初始化口令。':'使用管理员分配的账号查看联机数据和团队记录。'}</p>
   ${error?`<p role="alert" class="negative">${esc(error)}</p><button id="retry-team" class="btn primary">重试连接</button>`:`<form class="team-form">
   ${init?'<label>初始化口令<input name="code" required type="password" autocomplete="off"></label>':''}
   ${accountField}${passwordField(init?'管理员密码':'密码','password',!!init)}${notice}
   <button class="btn primary" type="submit">${init?'创建并登录':'登录'} ${icon('arrow')}</button></form>`}
  </div></div>`
  if(error){$(stage,'#retry-team').onclick=()=>location.reload();return}
  const f=$(stage,'form')
  if(init&&admin){f.elements.username.value=admin;f.elements.username.readOnly=true}
  handle(f,async data=>{
    const result=await api(init?'setup':'login',{body:data})
    if(!result.user)throw Error('登录尚未生效，请刷新后重试。')
    bus?.postMessage('account')
    history.replaceState(null,'',location.href)
    location.reload()
  })
 }
 async function start(){
   const token=viewLink(true),id=++generation
   const current=session?.user
   try{
     if(token==='')throw Error('团队查看链接不完整，请重新打开原链接。')
     const next=token?await api('view',{body:{token}}):await api('session')
     if(id!==generation||locked)return false
     if(current&&(next.user?.username!==current.username||next.user?.role!==current.role)){lock();return false}
     session=next
     if(token&&username())invitation=token
   }catch(e){
     if(id!==generation)return false
     const message=token&&[400,401,403,404].includes(e.status)?'团队查看链接已失效，请向管理员索取新链接。':e.message
     if(current)toast(message)
     else showLogin(message)
     return false
   }
   if(!username()){showLogin();return false}
   if(current)return true
   const verify=async()=>{
    if(document.hidden||locked)return
    try{
     const current=await api('session')
     if(current.user?.username!==username()||current.user?.role!==session.user.role||current.csrf!==session.csrf)lock()
    }catch{}
   }
   setInterval(verify,60000)
   document.addEventListener('visibilitychange',verify)
   window.addEventListener('pageshow',e=>{if(e.persisted)lock()})
   return true
 }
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
   return {username:username(),docs:base.docs,save:patch=>save(base,patch)}
 }
 const changeLog=(key)=>labels[key]||'更新'
 function logout(){
   const d=modal('退出团队后台',`<form class="team-form"><p>${viewer()?'退出后需重新打开团队查看链接。':esc(username())+' 退出后，此浏览器将重新要求登录。'}未保存的表单将丢失。</p>${notice}<button type="submit" class="btn primary">确认退出</button></form>`)
   handle($(d,'form'),async()=>{await api('logout',{body:{}});bus?.postMessage('logout');lock()})
 }
 function account(c){
   const admin=session.user.role==='admin'
   const changePassword=()=>{
     const d=modal('修改我的密码',`<form class="team-form"><input name="username" autocomplete="username" hidden value="${esc(username())}">${passwordField('当前密码','currentPassword',false)}${passwordField()}${notice}<button class="btn primary" type="submit">保存密码</button></form>`)
     handle($(d,'form'),async({password,currentPassword})=>{
       session=await api('password',{body:{password,currentPassword}})
       d.close();toast('密码已更新');bus?.postMessage('account');if(!username())lock()
     })
   }
   return card('当前账号',`<div class="between"><div class="row"><b>${esc(username())}</b>${badge(admin?'管理员':'开发者','blue')}</div><div class="row">${c.btn('修改我的密码',changePassword,'small')}${c.btn('退出登录',logout,'small')}</div></div>`)+
    (admin?card('团队查看链接','<div data-sharing class="team-stack">正在读取分享状态…</div>'):'')+
    (admin?card('开发者账号','<div data-users class="muted">正在读取成员…</div>',c.btn('添加开发者',()=>editUser('create'),'small primary')):'')+
    card('日报与自动备份','<div data-status class="muted">正在获取备份状态…</div>')+
    card('协作记录 · '+scopeName[c.sourceKey],`<div class="stack"><p class="tiny muted">团队共享本数据集的体验标记、问卷、实验、参数调整和异常核对。对比栏保留在当前浏览器。</p><div data-history>正在读取协作记录…</div></div>`)
 }
 function editUser(action,name=''){
   const title={create:'添加开发者',reset:'重置密码',disable:'停用账号',enable:'启用账号'}[action]
   const f=modal(title,`<form class="team-form">${action==='create'?accountField+'<label>权限<select name="role"><option value="developer">开发者</option><option value="admin">管理员</option></select></label>':'<p>账号　<b>'+esc(name)+'</b></p>'}
    ${['create','reset'].includes(action)?passwordField()+'<p class="muted tiny">请通过可信方式告知成员，并提醒对方登录后更换密码。</p>':action==='disable'?'<p>确认后，该成员将无法再访问后台。</p>':''}${notice}<button class="btn primary" type="submit">${title}</button></form>`)
   handle($(f,'form'),async data=>{
     const payload=await api('users',{body:{action,...data,username:name||data.username}})
     f.close();toast(title+'成功')
     const host=$(stage,'[data-users]')
     if(host)renderUsers(host,payload.users)
   })
 }
 function renderUsers(host,users){
   const op=(i,key,title)=>`<button type="button" class="btn small" data-key="${key}" data-i="${i}">${title}</button>`
   host.innerHTML=table(['账号','权限','状态','最近更新 · 北京时间','操作'],users.map((u,i)=>[esc(u.username),u.role==='admin'?'管理员':'开发者',badge(u.disabled?'已停用':'正常',u.disabled?'red':'green'),dateTime(u.updatedAt),u.username===username()?'当前账号':'<div class="row">'+op(i,'reset','重置密码')+op(i,u.disabled?'enable':'disable',u.disabled?'启用':'停用')+'</div>']))
   host.querySelectorAll('[data-key]').forEach(b=>b.onclick=()=>editUser(b.dataset.key,users[+b.dataset.i].username))
 }
 async function copyTeam(hash='#overview?dataset=live'){
   if(!invitation)return toast('请向管理员索取最新查看链接。')
   const [page,query]=hash.split('?')
   const params=new URLSearchParams(query)
   if(params.get('view')==='graph')params.set('pairView','graph')
   params.set('view',invitation)
   const url=location.origin+'/lab/'+page+'?'+params
   try{await navigator.clipboard.writeText(url);toast('已复制团队查看链接，请勿外传。')}
   catch{
     const d=modal('复制团队查看链接','<p>持有链接的人可查看全部匿名对局，请勿外传。</p><input aria-label="团队查看链接" readonly style="width:100%">')
     const field=$(d,'input')
     field.value=url;field.select()
     d.addEventListener('close',()=>{field.value=''},{once:true})
   }
 }
 function renderSharing(host,{enabled,createdAt,token}){
   if(!enabled)invitation=''
   if(token&&viewToken.test(token))invitation=token
   host.innerHTML=`<div class="between"><div class="row">${badge(enabled?'已启用':'未启用',enabled?'green':'')}
     <span class="muted tiny">${enabled?'生成于 '+dateTime(createdAt)+'（北京时间）':''}</span></div>
     <div class="row">
      ${enabled&&invitation?'<button class="btn small primary" data-copy-team>复制团队查看链接</button>':''}
      <button class="btn small" data-share="rotate">${enabled?'更换链接':'生成查看链接'}</button>
      ${enabled?'<button class="btn small ghost" data-share="revoke">撤销链接</button>':''}
     </div></div>
     <p>持有链接的人无需登录即可查看全部匿名对局、历史和日报。仅限团队内部使用，请勿外传。</p>
     <p class="muted tiny">${enabled&&invitation?'请现在复制并妥善保存，刷新页面后无法再次取回。':enabled?'如未保存原链接，请更换链接。':''}更换或撤销后，旧链接和已打开的查看会话均会失效。</p>`
   const copy=$(host,'[data-copy-team]')
   if(copy)copy.onclick=()=>copyTeam()
   host.querySelectorAll('[data-share]').forEach(button=>button.onclick=()=>{
     const action=button.dataset.share,title=button.textContent
     const d=modal(title,`<form class="team-form"><p>${enabled?'原链接和已打开的查看会话将失效。':''}${action==='rotate'?'新链接可查看全部匿名对局，请生成后立即复制。':'成员仍可通过个人账号登录。'}</p>${notice}<button class="btn primary" type="submit">确认${title}</button></form>`)
     handle($(d,'form'),async()=>{
       const result=await api('sharing',{body:{action}})
       bus?.postMessage('sharing')
       invitation=''
       d.close()
       const target=$(stage,'[data-sharing]')
       if(target)renderSharing(target,result)
       toast(result.enabled?'链接已生成，请立即复制。':'团队查看链接已撤销。')
     })
   })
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
       const n={...values,id:record.id||String(Date.now()),author:username()}
       await c.shared.save({changes:[n,...notes.filter(x=>x.id!==n.id)]})
       d.close();c.set({changeVersion:n.version,changePage:0});toast('已同步到团队')
     })
   }
   function remove(n){
     const d=modal('删除改动记录',`<form class="team-form"><p>删除 ${esc(n.version)} 中「${esc(n.parameter)}」的团队记录？</p>${notice}<button type="submit" class="btn primary">确认删除</button></form>`)
     handle($(d,'form'),async()=>{await c.shared.save({changes:notes.filter(x=>x.id!==n.id)});d.close();c.set({})})
   }
   const page=Math.min(Math.floor(Math.max(rows.length-1,0)/10),Math.max(0,Math.trunc(c.s.changePage)||0))
   c.exportData([['日期',...fields.map(x=>x[1]),'实验','记录人'],...rows.map(n=>[n.date,...fields.map(([k])=>n[k]),experiment(n)?.title,n.author])])
   const list=rows.slice(page*10,page*10+10).map(n=>{
     const x=experiment(n)
     return `<div class="team-change"><div class="between"><span class="row">${badge(esc(n.version),'blue')}<b>${esc(n.parameter)}</b></span>
      <span class="tiny muted">${esc(n.date)} · ${esc(n.author)}</span></div>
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
   if(!c.isLive)return card('全部历史',`<div class="stack"><p>历史记录按联机来源单独保存。模拟数据的 32 场始终在本机生成。</p><div class="row">${['live','test'].map(k=>c.btn(scopeName[k],()=>c.archive({},k))).join('')}</div></div>`)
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
   if(!c.isLive)return card('联机日报',`<div class="stack"><p>切换至联机样本后，可读取团队日报和历史汇总。</p><div class="row">${['live','test'].map(k=>c.btn(scopeName[k],()=>c.archive({},k,'reports'))).join('')}</div></div>`)
   const source=c.sourceKey,a=c.range
   const scope={source,from:a.from,to:a.to,version:a.version,id:a.id,q:a.q}
   const cmd='node playtest-lab/ai.cjs'
   const connect=card('让 AI 读取数据',`<div class="team-stack">
     <p>在已取得项目的电脑上，用个人开发者账号登录命令行。支持 MCP 的 AI 客户端可通过本机标准输入输出调用只读工具。</p>
     <pre class="team-code">${cmd} login\n${cmd} summary --source ${source}\n${cmd} mcp</pre>
     <p class="muted tiny">请在终端自行输入账号密码，不要把密码、登录态或私人信息发给 AI 或写入链接。下方链接要求在当前浏览器登录。汇总和明细沿用「全部历史」筛选。</p>
     <div class="row">${[['summary','结构化汇总'],['runs','对局明细'],['daily','昨日日报']].map(([k,label])=>`<a href="${esc(apiUrl(k,k==='daily'?{source}:scope))}" rel="noopener" target="_blank" class="btn small">${label} ${icon('link',14)}</a>`).join('')}</div></div>`)
   const summary=card('跨页分析 · '+scopeName[source],`<div class="team-stack">
    <form data-summary class="team-form">
     <div class="team-fields"><label>起始日期<input type="date" name="from" value="${esc(a.from)}"></label><label>结束日期<input type="date" name="to" value="${esc(a.to)}"></label>
       <label>版本<input maxlength="40" name="version" value="${esc(a.version)}" placeholder="全部版本"></label>
       <label>${a.id?'精确场次编号':'查找'}<input maxlength="64" name="${a.id?'id':'q'}" value="${esc(a.id||a.q)}" placeholder="${a.id?'清空后选全部场次':'场次编号、版本或日期'}"></label></div>
     <label>关注的问题<input name="question" maxlength="500" placeholder="例如，哪些模块经常因预算不足而被跳过？"></label>
     <div class="between"><span class="tiny muted">按上方条件读取所有页，服务器按规则汇总。问题会随查询发送，请勿填写私人信息。</span><button class="btn primary" type="submit">读取汇总</button></div>${notice}
    </form><div data-results class="team-stack"></div></div>`)
   const report=card('试玩日报',`<div class="team-stack"><form class="team-filter" data-daily><label>北京时间<input type="date" name="date" value="${ymd(-1)}" required max="${ymd()}"></label><button type="submit" class="btn primary">查看日报</button>${notice}</form>
    <div data-report-list class="row tiny muted"></div><div data-report class="team-stack">正在读取昨日记录…</div></div>`)
   return report+summary+(viewer()?'':connect)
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
     const t=data.totals,shared=!viewer()&&data.collaboration
     target.innerHTML=ui.stats([['对局',num(t.runs),'席位 '+num(t.players)+' 人局'],['战斗施放',num(t.casts),'受阻 '+num(t.blocked)+' 次'],['首领胜率',pct(t.wins,t.bosses),num(t.bosses)+' 次结算'],['抽取次数',num(t.draws),'传说 '+num(t.gold)+' 件']])+
      (data.answer?'<p class="inset">'+esc(data.answer)+'</p>':'')+
      '<p class="muted tiny">人秒覆盖 '+pct(t.observedSeconds,t.expectedSeconds)+' · 记录中 '+num(t.active)+' 场 · 缺失或不完整 '+num(t.partial)+' 场 · 漏批 '+num(t.missing)+' · 客户端丢弃 '+num(t.lost)+' 条</p>'+
      (shared?'<p class="muted tiny">团队补写 '+num(shared.markers)+' 条 · 问卷 '+num(shared.surveys)+' 份 · 自评成型 '+num(shared.formed)+' / '+num(shared.formed+shared.unformed)+' 份明确回答 · 数值改动 '+num(shared.changes)+' 条</p>':'')+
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
  if(page==='members'&&!viewer()){
   const sharing=$(root,'[data-sharing]')
   if(sharing)api('sharing',{signal}).then(data=>renderSharing(sharing,data)).catch(e=>sharing.textContent=e.message)
   const users=$(root,'[data-users]'),activity=$(root,'[data-history]'),status=$(root,'[data-status]')
   api('status',{signal}).then(({lastBackup:b,schedule})=>{
    status.textContent='每日 '+schedule+' · '+(b?'上次备份 '+dateTime(b.createdAt)+' · '+num(b.files)+' 份文件 · '+num(b.bytes/1024)+' KB':'暂无已完成的备份')
   }).catch(e=>status.textContent=e.message)
   if(users)api('users',{signal}).then(data=>renderUsers(users,data.users)).catch(e=>users.textContent=e.message)
   api('history',{query:{source:c.sourceKey},signal}).then(data=>{
     activity.innerHTML=table(['版本','成员','改动','北京时间'],data.history.map(x=>[num(x.version),esc(x.author),esc(x.keys.map(changeLog).join('、')),dateTime(x.updatedAt)]))
   }).catch(e=>activity.textContent=e.message)
  }
  return ()=>ctl.abort()
 }
 function bar(source,status,range,page){
  const content=source==='sim'?'模拟样本':status.error?'数据读取失败':`${num(status.page||1)} / ${num(status.pages||1)} 页 · 共 ${num(status.total||0)} 场`
  const rangeText=[range.from&&range.from+' 起',range.to&&range.to+' 止',range.version&&'版本 '+range.version,range.id||range.q].filter(Boolean).join(' · ')
  return `<div class="between team-bar"><div class="row">
     <button class="btn small" id="team-archive">${icon('calendar',14)} 全部历史</button>
     <span>${content} ${esc(rangeText)}</span>
     ${source!=='sim'&&(rangeText||range.page>1)?'<button class="btn small ghost" id="team-reset">最新场次</button>':''}
    </div>
    <div class="row"><span class="muted">${viewer()?'团队只读 · 标记、问卷与实验仅存本机':doc?'协作版本 '+num(doc.version):'协作记录不可用'}</span>
     <button id="team-sync" class="btn small">${icon('refresh',14)} 同步</button>
     ${invitation&&!['members','changes'].includes(page)?'<button id="team-copy" data-copy-team class="btn small">复制团队查看链接</button>':''}
     ${viewer()?'':'<button id="team-member" class="btn small">'+icon('user',14)+' '+esc(username())+'</button>'}
     <button id="team-out" class="btn small ghost">退出</button></div></div>`
 }
 return {
   start,bind,bar,logout,shared,appendArchive,archiveParams,copyTeam,
   get hasLink(){return viewLink()!==null},
   get viewer(){return viewer()},
   get active(){return !!username()&&!locked},
   get document(){return doc},
   get busy(){return writing},
   async fetchSource(source,range){
     const jobs=[viewer()?null:api('team',{query:{source}}),source==='sim'?{}:api('runs',{query:{source,...range}})]
     const [sharedData,records]=await Promise.allSettled(jobs)
     return {sharedData:sharedData.status==='fulfilled'?sharedData.value:null,
       records:records.status==='fulfilled'?records.value:{runs:[],error:true,errorText:records.reason.message}}
   },
   activate(sharedData){doc=sharedData},
   get pages(){return [
    ['archive','全部历史','calendar','按日期、版本和场次编号查询联机记录。',archive],
    ['changes','数值改动','edit','按版本记录参数调整，关联复测实验与实际对局。',changes],
    ['reports','日报与 AI','FileText','查看按北京时间汇总的日报，或让 AI 读取已授权的联机数据。',reports],
    ['members','账号与协作','Users','管理登录和团队成员，查看协作记录。',account]
   ].filter(([key])=>!viewer()||['archive','reports'].includes(key))}
 }
}
