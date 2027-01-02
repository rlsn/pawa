'use strict'
// What an admin writes in the dashboard: marks, surveys, experiments and balance changes. Kept as files next to the records on this computer.
const crypto = require('node:crypto')
const fs = require('node:fs')
const path = require('node:path')
const iso = /^\d{4}-\d{2}-\d{2}$/
const limit = 2*1024*1024

function check(ok,message='请求内容无效。',statusCode=400,extra){
  if(!ok)throw Object.assign(new Error(message),{statusCode,extra})
}
const object = v=>v!==null && typeof v==='object' && !Array.isArray(v)
const validText = (v,max)=>typeof v==='string' && v.length<=max && !v.includes('\0')
const integer = x=>Number.isSafeInteger(x) && x>=0
const sources = ['sim','live']
async function body(req){
  check(/^application\/json(?:\s*;|$)/i.test(req.headers['content-type']||''),'仅接受 JSON。',415)
  check(!(Number(req.headers['content-length'])>limit),'提交内容过大。',413)
  const chunks=[]
  let bytes=0
  for await (const data of req){
    bytes+=data.length
    check(bytes<=limit,'提交内容过大。',413)
    chunks.push(data)
  }
  let obj
  try{obj=JSON.parse(Buffer.concat(chunks).toString('utf8'))}catch{}
  check(object(obj))
  return obj
}

// Authoritative files are replaced only after a complete, flushed write.
function atomic(file,data){
  const tmp=file+'.'+crypto.randomUUID()+'.tmp'
  const fd=fs.openSync(tmp,'wx',0o600)
  try{
    try{fs.writeFileSync(fd,data);fs.fsyncSync(fd)}finally{fs.closeSync(fd)}
    fs.renameSync(tmp,file)
  }catch(error){
    try{fs.unlinkSync(tmp)}catch{}
    throw error
  }
}
function readJson(file,initial){
  try{return JSON.parse(fs.readFileSync(file,'utf8'))}
  catch(error){if(error.code==='ENOENT')return initial;throw error}
}
function recent(file){
  let fd
  try{
    fd=fs.openSync(file,'r')
    const size=fs.fstatSync(fd).size
    const buf=Buffer.alloc(Math.min(size,128*1024))
    fs.readSync(fd,buf,0,buf.length,size-buf.length)
    return buf.toString('utf8').trim().split('\n').slice(-200).reverse().flatMap(line=>{
      try{return [JSON.parse(line)]}catch{return []}
    })
  }catch(error){if(error.code==='ENOENT')return [];throw error}
  finally{if(fd!=null)fs.closeSync(fd)}
}

const emptyDocs=()=>({markers:[],surveys:{},checked:[],checkedRaw:[],experiments:[],changes:[]})
const fields={
  markers:['rid','pid','t','type','key','text','source'],
  surveys:['rid','pid','stamp','formed','status','selfBuild','intent','switchReason','block','joy','team','teammate','comment'],
  experiments:['id','title','hypothesis','change','status','check','result','scope','stamp'],
  changes:['id','date','version','priorVersion','parameter','before','after','reason','experimentId']
}
function validateRow(key,row){
  check(object(row))
  for(const [k,v] of Object.entries(row)){
    check(fields[key].includes(k)||k==='author','不支持该文档字段。')
    if(['rid','pid','t','key'].includes(k))check(integer(v))
    else if(k==='formed')check(v===null||integer(v)&&v<=1440)
    else check(validText(v,4096),'文档文字字段无效或过长。')
  }
  if(key==='markers'||key==='surveys'){
    check(integer(row.rid)&&integer(row.pid)&&row.pid<6,'场次或玩家编号无效。')
    if(key==='markers'){
      check(integer(row.key)&&integer(row.t)&&row.t<=1440&&validText(row.text,280)&&row.text.trim())
      check(['爽点','挫败','发现','配合','疑似数值问题'].includes(row.type))
      check(row.source==='本机'||row.source==='团队')
    }else{
      check(['已成型','未成型','未评价'].includes(row.status))
      check(row.formed==null||row.status==='已成型')
    }
  }else{
    check(validText(row.id,100)&&/^[\w.-]+$/.test(row.id),'文档编号无效。')
    if(key==='changes')check(iso.test(row.date)&&row.version?.trim()&&row.parameter?.trim(),'请填写改动日期、版本和涉及的参数。')
    else check(row.title?.trim(),'请填写实验名称。')
  }
}
function documentEdit(key,value){
  if(key==='checked'||key==='checkedRaw'){
    check(Array.isArray(value)&&value.every(x=>validText(x,512)))
    return [...new Set(value)]
  }
  const survey=key==='surveys'
  check(survey?object(value):Array.isArray(value))
  const rowId=r=>survey?r.rid+'/'+r.pid:key==='markers'?r.key:r.id
  const seen=new Set()
  const rows=Object.entries(value).map(([k,row])=>{
    validateRow(key,row)
    const id=rowId(row)
    check(!seen.has(id)&&(!survey||k===id),'文档编号重复或不匹配。')
    seen.add(id)
    return row
  })
  return survey?Object.fromEntries(rows.map(r=>[rowId(r),r])):rows
}

function createNotes(home){
  fs.mkdirSync(home,{recursive:true})
  const file=(kind,source,ext)=>path.join(home,kind+'-'+source+ext)
  function read(source){
    if(source===undefined)return Object.fromEntries(sources.map(k=>[k,read(k)]))
    check(sources.includes(source),'数据源无效。')
    return readJson(file('team',source,'.json'),{source,version:0,docs:emptyDocs(),updatedAt:null})
  }
  // version is the one the page has seen. Two open tabs cannot overwrite each other unnoticed.
  function write({source,version,docs}){
    check(sources.includes(source)&&integer(version)&&object(docs)&&Object.keys(docs).length)
    const previous=read(source)
    check(version===previous.version,'另一个窗口已更新记录，请核对后重新保存。',409,{latest:previous})
    const next={...previous,version:version+1,updatedAt:new Date().toISOString()},keys=Object.keys(docs)
    for(const k of keys){
      check(Object.hasOwn(next.docs,k),'文档类型无效。')
      next.docs[k]=documentEdit(k,docs[k])
    }
    const data=JSON.stringify(next)
    check(Buffer.byteLength(data)<=limit,'此来源的记录已达容量上限，请先归档。',413)
    atomic(file('team',source,'.json'),data)
    fs.appendFileSync(file('history',source,'.ndjson'),JSON.stringify({version:next.version,updatedAt:next.updatedAt,keys})+'\n')
    return next
  }
  function history(source){
    check(sources.includes(source),'请选择数据源。')
    return recent(file('history',source,'.ndjson'))
  }
  return {read,write,history,body}
}
module.exports={createNotes}
