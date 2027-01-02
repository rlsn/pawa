'use strict'
// Private service library. Authentication is enforced at the HTTP boundary.
// Query identifiers never form a path. Only regular files from the index are read.
const fs = require('node:fs/promises')
const {constants} = require('node:fs')
const path = require('node:path')
const {createHash,randomUUID} = require('node:crypto')
const {promisify} = require('node:util')
const {gzip,gunzip} = require('node:zlib')
const compress=promisify(gzip), decompress=promisify(gunzip)
const {fold}=require('./live.cjs')
const MB=1024*1024,MAX_FILE=33*MB,DAY=86400000
const filename=/^[0-9]{1,16}\.ndjson$/
const release=/^(?:dev|\d{1,8}(?:\.\d{1,8}){0,3})$/
const safeOpen=constants.O_RDONLY|(constants.O_NOFOLLOW||0)
const stamp=n=>new Date(n+8*3600000).toISOString().slice(0,10)
const pct=(a,b)=>b?Math.round(1000*a/b)/10+'%':'无分母'
const invalid=(message,status=400)=>{throw Object.assign(new Error(message),{status,statusCode:status})}
const mkdir=dir=>fs.mkdir(dir,{mode:0o700,recursive:true})
function bounded(value,n){
  if(value==null)return ''
  if(!['string','number'].includes(typeof value)||String(value).length>n)invalid('查询字段过长或格式不正确')
  return String(value).trim()
}
function positive(value,max,def){
  if(value==null||value==='')return def
  if(!/^[1-9]\d{0,15}$/.test(String(value))||!Number.isSafeInteger(+value)||+value>max)invalid('编号或分页范围不正确')
  return +value
}
function date(value){
  if(!value)return ''
  if(typeof value!=='string'||!/^\d{4}-\d{2}-\d{2}$/.test(value)||!Number.isFinite(Date.parse(value))||
    new Date(value).toISOString().slice(0,10)!==value)invalid('日期必须为有效的 YYYY-MM-DD')
  return value
}
function filters(p={}){
  const source=p.source??'live', version=bounded(p.version,40)
  const from=date(p.date||p.from),to=date(p.date||p.to)
  if(!['live','test'].includes(source))invalid('数据源无效')
  if(to&&from>to)invalid('起始日不能晚于结束日')
  if(version&&!release.test(version))invalid('版本格式无效')
  return {source,version,from,to,question:bounded(p.question,500),q:bounded(p.q,64),
    id:positive(p.id??p.run,Number.MAX_SAFE_INTEGER,null),page:positive(p.page,1e9,1),
    limit:positive(p.limit??p.pageSize,32,32),recent:positive(p.recent,1000000,null)}
}
async function logFiles(folder){
  const entries=await fs.readdir(folder,{withFileTypes:true}).catch(e=>{
    if(e.code==='ENOENT')return []
    throw e
  })
  return entries.filter(f=>f.isFile()&&filename.test(f.name)).map(f=>f.name)
    .sort((a,b)=>parseInt(b,10)-parseInt(a,10))
}
async function header(file,name){
  const f=await fs.open(file,safeOpen)
  try{
    const {size}=await f.stat()
    if(!size||size>MAX_FILE)throw Error('bad size')
    const prefix=Buffer.alloc(Math.min(1024,size))
    await f.read(prefix,0,prefix.length,0)
    const h=JSON.parse(prefix.toString().split('\n')[0])
    if(!h||h.format!==3||!Number.isSafeInteger(h.id)||h.id+'.ndjson'!==name||
       !Number.isSafeInteger(h.start)||h.start<0||h.start>8e15||typeof h.test!=='boolean'||
       typeof h.version!=='string'||!release.test(h.version)||!Number.isSafeInteger(h.asc)||h.asc<0)
       throw Error('bad header')
    return {file,id:h.id,date:stamp(h.start),version:h.version,test:h.test,size}
  }finally{await f.close()}
}
async function index(folder,p){
  const found=[], versions=new Set()
  let warnings=0
  for(const name of await logFiles(folder)){
    if(p.id&&name!==p.id+'.ndjson')continue
    let h
    try{h=await header(path.join(folder,name),name)}catch{warnings++;continue}
    if(h.test!==(p.source==='test'))continue
    versions.add(h.version)
    if((p.version&&p.version!==h.version)||(p.from&&h.date<p.from)||(p.to&&h.date>p.to))continue
    if(p.q&&![String(h.id),h.version,h.date].some(v=>v.includes(p.q)))continue
    if(!p.recent||found.length<p.recent)found.push(h)
  }
  return {found,versions:[...versions],warnings}
}
// Capture the original byte range even if a room is currently appending to it.
async function readPrefix(file,size){
  if(!Number.isSafeInteger(size)||size<0||size>MAX_FILE)throw Error('file size out of range')
  const f=await fs.open(file,safeOpen)
  try{
    const bytes=Buffer.allocUnsafe(size)
    let off=0
    while(off<size){
      const read=await f.read(bytes,off,size-off,off)
      if(!read.bytesRead)throw Error('truncated')
      off+=read.bytesRead
    }
    return bytes
  }finally{await f.close()}
}
async function readRun(h){
  try{
    const run=fold((await readPrefix(h.file,h.size)).toString())
    if(!run||run.id!==h.id||run.version!==h.version||run.date!==h.date)return null
    return run
  }catch{return null}
}
async function readPage(folder,p){
  const {found,versions,warnings}=await index(folder,p)
  // Never skip over a large file. Give it its own page. The advertised page
  // count follows the same packing pass as the selected page.
  let pages=0,length=0,bytes=0
  const selected=[]
  for(const file of found){
    if(!length||length===p.limit||bytes+file.size>12*MB){pages++;length=0;bytes=0}
    bytes+=file.size;length++
    if(pages===p.page)selected.push(file)
  }
  const out={source:p.source,page:p.page,pages,limit:p.limit,total:found.length,
    hasMore:p.page<pages,versions,warnings,runs:[]}
  for(const file of selected){
    const run=await readRun(file)
    if(run){out.runs.push(run);out.warnings+=run.capture.warnings}
    else out.warnings++
  }
  return out
}

const keys=('runs players seconds events observedSeconds expectedSeconds missing lost active partial ended '+
  'casts blocked deaths rescues gifts bosses wins draws gold unknownRarity marks formed frustration damage kills '+
  'shortages measured manaFailures downgraded waitingPolls exhausted mismatched').split(' ')
const empty=()=>Object.fromEntries(keys.map(k=>[k,0]))
const topics=[
  ['boss',/首领|boss|击破|通关/i],['draw',/抽|金卡|爆金|扭蛋|传说/],
  ['death',/倒地|死亡|团灭/],['coop',/配合|协作|赠|救援/],
  ['mark',/标记|挫败|体验|成型|爽点/],['budget',/预算|降级|耗尽|次数|缺蓝|法力|施法|放不出|打不出/],
  ['cost',/购买|花费|余额|缺钱|经济|金币/],['gear',/模块|构筑|装配|卡牌/],
  ['quality',/采集|缺批|丢失|完整/]
]
function aggregate(r,p,modules,examples,topic){
  const a=empty(), c=r.capture
  const add=(kind,event,pid,text)=>{
    const score=(kind==='match'?20:kind===topic?10:0)+(kind==='gear'?0:1)
    const list=examples[score]??=[]
    if(list.length<24)list.push({id:r.id,date:r.date,version:r.version,pid,t:event.t??0,ms:event.ms??0,kind,text})
  }
  const mod=name=>{
    if(!modules.has(name)){
      if(modules.size>=1000)name='其他未识别模块'
      if(!modules.has(name))modules.set(name,{name,held:0,equipped:0,cast:0,blocked:0,draws:0,legendary:0})
    }
    return modules.get(name)
  }
  Object.assign(a,{runs:1,players:r.players.length,bosses:r.bosses.length,mismatched:Number(!c.catalogMatch)})
  for(const key of ['seconds','events','observedSeconds','expectedSeconds','missing','lost','active','partial','ended'])a[key]=Number(c[key])
  if(c.partial||!c.ended)add('quality',{},null,'缺批 '+c.missing+'，客户端丢弃 '+c.lost+'，'+(c.active?'进行中':c.ended?'已结束':'尾段未确认'))
  for(const b of r.bosses){
    a.wins+=Number(b.win)
    add('boss',b,null,b.name+' · '+b.reason+' · '+b.seconds+' 秒，剩余 '+b.remain+'%')
  }
  for(const e of r.team){
    if(e.type==='救援')a.rescues++
    if(e.type==='赠物')a.gifts++
    add('coop',e,e.to,e.type+' · 席位 '+(e.from+1)+' → 席位 '+(e.to+1)+(e.mod?' · '+e.mod:''))
  }
  for(const player of r.players){
    const {id,damage,kills,deaths,notes,loot,ledger,blockers}=player
    if(damage!=null){a.measured++;a.damage+=damage;a.kills+=kills}
    for(const m of player.minutes){a.casts+=m.casts??0;a.blocked+=m.blocked??0}
    a.deaths+=deaths.length
    a.marks+=notes.length
    a.formed+=Number(player.formed!=null)
    for(const e of deaths)add('death',e,id,e.zone+' · 倒地 · '+e.enemy)
    for(const e of notes){
      a.frustration+=Number(e.type==='挫败')
      add('mark',e,id,'即时标记 · '+e.text)
    }
    for(const e of loot){
      const row=mod(e.name)
      // A rolled capsule may still be on the ground. Its owner can be
      // different from the seat that picks it up.
      if(e.source!=='扭蛋'||e.picked!=null||e.equip!=null)row.held++
      row.equipped+=Number(e.equip!=null);row.cast+=Number(e.cast!=null)
      if(e.source==='扭蛋'){
        row.draws++;a.draws++
        if(e.rarity==='传说'){row.legendary++;a.gold++}
        if(e.rarity==='未知')a.unknownRarity++
        add('draw',e,id,e.name+' · '+e.rarity+' · '+e.cost+' 金币')
      }
      if(p.question.includes(e.name))add('match',e,id,e.name+' · '+e.source+' · '+(e.equip==null?'未见装入':e.hand+'装入 '+e.equip+'′')+' · '+(e.cast==null?'无可归属施放':e.cast+'′ 首次施放'))
      else if(e.equip!=null)add('gear',e,id,e.hand+'装入 '+e.name+' · '+e.equip+'′')
    }
    for(const e of ledger)if(e.kind==='余额不足'){
      a.shortages++;add('cost',e,id,e.purpose+' · 余额 '+e.balance+' / 需要 '+e.price)
    }
    for(const e of blockers){
      if(e.status===1){a.waitingPolls+=e.count;continue}
      if(e.status===2)a.manaFailures+=e.count
      if(e.status===3)a.downgraded+=e.count
      if(e.status===4)a.exhausted+=e.count
      if(e.status===2||e.status===3)for(const name of new Set(e.names))mod(name).blocked+=e.count
      const label=['','','预算超限','降级施放','次数用尽','空手或条件不足'][e.status]
      add('budget',e,id,e.hand+' · '+label+' '+e.count+' 次'+(e.needed==null?'':' · 需要 '+e.needed+' / 可用 '+e.mana)+(e.names.length?' · '+e.names.join('、'):''))
    }
  }
  return a
}

const limitations=[
 '按北京时间开局日期归组。普通房与测试房独立，重开采集或更换席位可能形成新记录段。',
 '席位只在当场有效。未填问卷或未标记成型不视为未成型。',
 '每个模块按各持有者分别统计，装配和施放身份由快照推定。一次施放可包含多个模块，各模块跳过次数不可相加。',
 '伤害取已采样的游戏有效扣血。逐链命中、个人净增伤及配合贡献无法从碰撞估计反推。',
 '分母仅覆盖已记录事件。时间不足、掉线、版本不匹配和配置变化可能影响比较。'
]
function insights(t){
  return [
    ['quality','覆盖不足',t.partial,t.runs,'段','采样覆盖 '+pct(t.observedSeconds,t.expectedSeconds)+'，缺 '+t.missing+' 批，丢弃 '+t.lost+' 条，未确认结束 '+(t.runs-t.ended)+' 段。'],
    ['budget','施放受阻',t.blocked,t.blocked+t.casts,'次','超预算失败 '+t.manaFailures+' 次，次数用尽 '+t.exhausted+' 次，降级成功 '+t.downgraded+' 次。回蓝轮询 '+t.waitingPolls+' 次另计。'],
    ['draw','扭蛋出金',t.gold,t.draws-t.unknownRarity,'抽','抽取 '+t.draws+' 次，稀有度未知 '+t.unknownRarity+' 次，出金率 '+pct(t.gold,t.draws-t.unknownRarity)+'。'],
    ['cost','余额不足',t.shortages,null,'次','包含商店、开箱等用途，不能直接推断扭蛋过贵。'],
    ['boss','首领未击破',t.bosses-t.wins,t.bosses,'次','首领结算 '+t.bosses+' 次，击破 '+t.wins+' 次，击破率 '+pct(t.wins,t.bosses)+'。'],
    ['death','倒地',t.deaths,null,'次','已记录 '+t.deaths+' 次倒地，'+t.rescues+' 次救援。'],
    ['coop','救援和赠物',t.rescues+t.gifts,null,'次','救援 '+t.rescues+' 次，赠物 '+t.gifts+' 次。'],
    ['mark','挫败标记',t.frustration,t.marks,'条','即时标记 '+t.marks+' 条，'+t.formed+' / '+t.players+' 人局标记成型。']
  ].map(([kind,title,count,denominator,unit,detail])=>({kind,title,count,denominator,unit,detail}))
}
async function summarize(folder,p,team){
  const indexed=await index(folder,p)
  const totals=empty(),versions=new Map(),modules=new Map(),examples=[],ids=new Set()
  const topic=topics.find(([,re])=>re.test(p.question))?.[0]
  let warnings=indexed.warnings
  const samples=[],players=[]
  for(const file of indexed.found){
    const r=await readRun(file)
    if(!r){warnings++;continue}
    warnings+=r.capture.warnings
    ids.add(r.id)
    if(!versions.has(r.version))versions.set(r.version,{version:r.version,...empty()})
    const item=aggregate(r,p,modules,examples,topic)
    if(samples.length<32)samples.push({id:r.id,date:r.date,version:r.version,...item})
    if(indexed.found.length===1)for(const row of r.players){
      players.push({pid:row.id,name:row.name,damage:row.damage,kills:row.kills,
        observedSeconds:row.capture.observedSeconds,expectedSeconds:row.capture.expectedSeconds,
        formed:row.formed,deaths:row.deaths.length,marks:row.notes.length,spent:row.spent,
        casts:row.minutes.reduce((n,m)=>n+(m.casts??0),0),
        blocked:row.minutes.reduce((n,m)=>n+(m.blocked??0),0)})
    }
    for(const key of keys){
      totals[key]+=item[key]
      versions.get(r.version)[key]+=item[key]
    }
  }
  for(const t of [totals,...versions.values()])for(const k of ['seconds','expectedSeconds','observedSeconds'])t[k]=Math.round(t[k]*10)/10
  const issues=insights(totals).sort((a,b)=>Number(b.kind===topic)-Number(a.kind===topic))
  const matched=m=>p.question.includes(m.name)
  const rows=[...modules.values()].sort((a,b)=>Number(matched(b))-Number(matched(a))||b.held-a.held)
  const selected=rows.filter(matched).sort((a,b)=>b.name.length-a.name.length)[0]
  const summary=totals.runs+' 段记录，'+totals.players+' 人局，'+totals.events+' 条事件。'
  let answer=summary
  if(!totals.runs)answer+='本范围暂无可分析记录。'
  else if(selected)answer+=selected.name+' · '+selected.held+' 条持有记录，'+selected.equipped+' 条装入，'+selected.cast+' 条有可归属施放，涉及 '+selected.blocked+' 次预算跳过。'
  else if(topic&&topic!=='gear')answer+=issues[0].detail
  else answer+=(totals.measured?'成功施放 '+totals.casts+' 次':'缺少战斗采样')+'，倒地 '+totals.deaths+' 次，'+
    (totals.bosses?'首领击破 '+totals.wins+' / '+totals.bosses+' 次。':'未记录首领结算。')+(p.question?'未识别具体问题，请结合下列指标与证据判断。':'')
  const docs=team?.[p.source]?.docs||{}
  const inScope=x=>ids.has(Number(x.rid))
  const surveys=Object.values(docs.surveys||{}).filter(inScope)
  const changes=(docs.changes||[]).filter(ch=>(!p.from||ch.date>=p.from)&&(!p.to||ch.date<=p.to)&&(!p.version||ch.version===p.version))
  // Keep custom text, author identifiers and credentials out of AI evidence.
  const collaboration=team===null?undefined:{surveys:surveys.length,formed:surveys.filter(x=>x.status==='已成型').length,
    unformed:surveys.filter(x=>x.status==='未成型').length,
    markers:(docs.markers||[]).filter(inScope).length,changes:changes.length}
  const {page,limit,...scope}=p
  return {...scope,generatedAt:new Date().toISOString(),totals,answer,collaboration,issues,
    samples,samplesTruncated:totals.runs>samples.length,players,
    modules:rows.slice(0,60),versions:[...versions.values()],warnings,limitations,
    evidence:examples.reverse().flat().slice(0,24)}
}
function markdown(date,source,s){
  const t=s.totals
  return ['# PAWA '+date+' · '+(source==='live'?'普通联机':'测试房')+'日报',s.answer,
    '开局日期按北京时间计算。进行中 '+t.active+' 段，确认结束 '+t.ended+' 段，读取警告 '+s.warnings+' 项。',
    '## 分析指标',...s.issues.map(x=>'- '+x.title+'　'+x.count+(x.denominator==null?'':' / '+x.denominator)+' '+x.unit+'。'+x.detail),
    '## 版本与协作',...s.versions.map(v=>'- '+v.version+'　'+v.runs+' 段，'+v.players+' 人局，击破首领 '+v.wins+' / '+v.bosses+' 次。'),
    ...(s.collaboration?['问卷 '+s.collaboration.surveys+' 份，补写标记 '+s.collaboration.markers+' 条，版本调整 '+s.collaboration.changes+' 条。']:[]),
    '## 持有较多的模块',...s.modules.slice(0,10).map(x=>'- '+x.name+'　持有 '+x.held+'，装入 '+x.equipped+'，可归属施放 '+x.cast+'。'),
    '## 回看线索',...s.evidence.slice(0,10).map(e=>'- '+e.id+' · '+(e.pid==null?'全队':'席位 '+(e.pid+1))+' · '+e.t+'′　'+e.text),
    '## 统计口径',...s.limitations.map(x=>'- '+x)].join('\n\n')
}
async function atomic(file,data){
  const temp=file+'.'+randomUUID()+'.tmp'
  try{
    await fs.writeFile(temp,data,{mode:0o600,flag:'wx'})
    await fs.rename(temp,file)
  }finally{await fs.unlink(temp).catch(()=>{})}
}
const hash=buf=>createHash('sha256').update(buf).digest('hex')
const allowed=/^(?:records\/\d{1,16}\.ndjson|team-(?:sim|test|live)\.json|history-(?:sim|test|live)\.ndjson)$/
async function backup({home,folder,readTeam,backupFolder}){
  const objects=path.join(backupFolder,'objects')
  await mkdir(objects)
  await mkdir(path.join(backupFolder,'snapshots'))
  const createdAt=new Date().toISOString(),id=Date.now()+'-'+randomUUID()
  const entries=[]
  async function add(name,content){
    const sha256=hash(content),object=path.join(objects,sha256+'.gz')
    if(content.length>MAX_FILE)throw Error('Backup member too large')
    const exists=await fs.stat(object).catch(e=>{if(e.code!=='ENOENT')throw e})
    if(!exists)await atomic(object,await compress(content,{level:3}))
    const entry={name,sha256,bytes:content.length}
    await verifyObject(backupFolder,entry)
    entries.push(entry)
  }
  const files=[]
  for(const name of await logFiles(folder)){
    const file=path.join(folder,name)
    files.push({file,name:'records/'+name,size:(await fs.stat(file)).size})
  }
  // readTeam() on the workspace service is synchronous, so all three sources
  // are serialized together. Histories and game logs use complete lines only.
  const team=await readTeam()
  for(const source of ['live','test','sim']){
    if(!team?.[source])continue
    const name='history-'+source+'.ndjson',file=path.join(home,name)
    const stat=await fs.lstat(file).catch(e=>{if(e.code!=='ENOENT')throw e})
    if(stat?.isFile())files.push({file,name,size:stat.size,teamVersion:team[source].version})
    await add('team-'+source+'.json',Buffer.from(JSON.stringify(team[source])))
  }
  for(const {file,name,size,teamVersion} of files){
    const buf=await readPrefix(file,size)
    const end=buf.lastIndexOf(10)+1
    if(!end&&size)throw Error('No committed line in '+name)
    if(!end)continue
    const complete=buf.subarray(0,end)
    // Ignore journal entries written after readTeam captured this version.
    if(teamVersion!=null){
      const lines=complete.toString().trimEnd().split('\n').filter(row=>JSON.parse(row).version<=teamVersion)
      if(lines.length)await add(name,Buffer.from(lines.join('\n')+'\n'))
    }else await add(name,complete)
  }
  const status={id,createdAt,files:entries.length,bytes:entries.reduce((s,x)=>s+x.bytes,0)}
  await atomic(path.join(backupFolder,'snapshots',id+'.json'),JSON.stringify({format:1,...status,entries}))
  return status
}
async function verifyObject(base,entry){
  if(!allowed.test(entry.name)||!/^[a-f0-9]{64}$/.test(entry.sha256))throw Error('Invalid backup member')
  const file=path.join(base,'objects',entry.sha256+'.gz')
  const stat=await fs.lstat(file)
  if(!stat.isFile()||stat.size>MAX_FILE+MB)throw Error('Invalid backup object')
  const data=await decompress(await fs.readFile(file),{maxOutputLength:MAX_FILE})
  if(data.length!==entry.bytes||hash(data)!==entry.sha256)throw Error('Backup checksum mismatch')
  return data
}
// Restore only to a brand-new directory. Existing team and account files
// remain untouched. Authentication secrets are intentionally never archived.
async function verifyBackup(base,id,target){
  if(!/^\d{1,16}-[0-9a-f-]{36}$/.test(id))invalid('快照编号无效')
  const file=path.join(base,'snapshots',id+'.json')
  const manifest=JSON.parse(await readPrefix(file,(await fs.stat(file)).size))
  if(manifest.format!==1||manifest.id!==id||!Array.isArray(manifest.entries)||manifest.files!==manifest.entries.length)throw Error('Invalid manifest')
  let bytes=0
  for(const entry of manifest.entries)bytes+=(await verifyObject(base,entry)).length
  if(bytes!==manifest.bytes)throw Error('Invalid manifest total')
  if(target){
    await fs.mkdir(target,{mode:0o700})
    await mkdir(path.join(target,'records'))
    for(const entry of manifest.entries)await fs.writeFile(path.join(target,entry.name),await verifyObject(base,entry),{mode:0o600,flag:'wx'})
  }
  return {id,files:manifest.files,bytes,createdAt:manifest.createdAt}
}

function createAnalytics({folder,home,readTeam=()=>({}),backupFolder=path.join(home,'backups'),now=Date.now}){
  const reports=path.join(home,'reports')
  const options={folder,home,readTeam,backupFolder}
  // One fold at a time. Bound queued operations even if clients hold connections.
  let tail=Promise.resolve(),pending=0
  async function queue(fn){
    if(pending>=12)invalid('后台分析繁忙，请稍后重试',429)
    pending++
    const result=tail.then(fn)
    tail=result.catch(()=>{}).finally(()=>{pending--})
    return result
  }
  async function daily(params={},includeTeam=true){
    const {source,from:day}=filters({source:params.source,date:params.date||stamp(now()-DAY)})
    const summary=await summarize(folder,filters({source,date:day}),includeTeam?await readTeam():null)
    const report={source,date:day,summary,generatedAt:summary.generatedAt,markdown:markdown(day,source,summary)}
    if(!includeTeam)return report
    await mkdir(reports)
    await atomic(path.join(reports,day+'-'+source+'.json'),JSON.stringify(report))
    return report
  }
  async function listReports(){
    await mkdir(reports)
    const items=[]
    for(const name of (await fs.readdir(reports)).sort().reverse()){
      const match=/^(\d{4}-\d{2}-\d{2})-(live|test)\.json$/.exec(name)
      if(!match)continue
      const stat=await fs.lstat(path.join(reports,name))
      if(stat.isFile())items.push({source:match[2],date:match[1],generatedAt:stat.mtime.toISOString()})
    }
    return {reports:items}
  }
  function schedule(){
    let stopped=false,job='',running=false
    const run=async()=>{
      const today=stamp(now()),yesterday=stamp(now()-DAY)
      if(stopped||running||today===job||((now()+8*3600000)%DAY<600000))return
      running=true
      try{
        await queue(async()=>{
          const done=path.join(home,'scheduled.json')
          const previous=await fs.readFile(done,'utf8').then(JSON.parse).catch(()=>null)
          if(previous?.day===today)return
          const snapshot=await backup(options)
          await daily({date:yesterday,source:'live'})
          await daily({date:yesterday,source:'test'})
          await atomic(done,JSON.stringify({day:today,snapshot}))
        })
        job=today
      }catch(e){console.error('Playtest daily job failed',e.code||e.message)}
      finally{running=false}
    }
    const timer=setInterval(run,60000)
    timer.unref()
    const stop=()=>{stopped=true;clearInterval(timer)}
    stop.ready=run()
    return stop
  }
  return {
    runs:p=>queue(()=>readPage(folder,filters(p))),
    summary:(p,includeTeam=true)=>queue(async()=>summarize(folder,filters(p),includeTeam?await readTeam():null)),
    daily:(p,includeTeam)=>queue(()=>daily(p,includeTeam)),listReports:()=>queue(listReports),
    backup:()=>queue(()=>backup(options)),schedule
  }
}
module.exports={createAnalytics,verifyBackup}
if(require.main===module){
  const [cmd,base,id,target]=process.argv.slice(2)
  if(!base||!id||!(cmd==='verify'&&!target||cmd==='restore'&&target)){
    console.error('node analytics.cjs verify <backup-root> <id> | restore <backup-root> <id> <new-directory>')
    process.exitCode=1
  }else verifyBackup(base,id,target).then(console.log).catch(e=>{console.error(e.message);process.exitCode=1})
}
