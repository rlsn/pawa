'use strict'
// Copies new playtest records from the room server to this computer, over SSH and nothing else.
// Where to log in stays out of the repository: tools-local/lab/ssh.json holds {"to":"user@host","key":"path of the private key"}.
// The server answers two requests, both with gzip:
//   lab                    a line "<id>.ndjson <bytes>" for every record, then "ok"
//   lab <id>:<from> ...    for each a line "<id> <from> <bytes>" and those bytes, then "ok"
// Records only ever grow, so a copy is brought up to date by appending what came after it. Nothing on the server changes.
const fs=require('node:fs'),path=require('node:path'),os=require('node:os'),zlib=require('node:zlib'),{spawn}=require('node:child_process')
const MB=1024*1024,MAX_FILE=33*MB,BATCH=24*MB,FILES=150
function settings(file){
 let s
 try{s=JSON.parse(fs.readFileSync(file,'utf8'))}catch(e){if(e.code==='ENOENT')return null;throw Error(file+' 无法读取：'+e.message)}
 if(typeof s?.to!=='string'||!/^[\w.-]+@[\w.-]+$/.test(s.to)||s.to.startsWith('-')||typeof s.key!=='string'||!s.key)throw Error(file+' 需要 {"to":"用户@主机","key":"私钥路径"}')
 return {to:s.to,key:s.key.replace(/^~(?=[/\\])/,os.homedir())}
}
function ssh({to,key,command=['ssh']},words){
 return new Promise((ok,bad)=>{
  const p=spawn(command[0],[...command.slice(1),'-i',key,'-o','IdentitiesOnly=yes','-o','BatchMode=yes','-o','ConnectTimeout=10','-o','StrictHostKeyChecking=accept-new',to,words],{stdio:['ignore','pipe','pipe'],windowsHide:true,timeout:180000})
  const out=[];let n=0,err=''
  p.stdout.on('data',d=>{n+=d.length;if(n>BATCH+MAX_FILE)p.kill();else out.push(d)})
  p.stderr.on('data',d=>{err=(err+d).slice(-600)})
  p.on('error',e=>bad(Error('无法运行 ssh：'+e.message)))
  p.on('close',code=>{
   const raw=Buffer.concat(out)
   if(code)return bad(Error(raw[0]!==31&&/^allowed:/.test(raw)?'服务器上的管理脚本还不认识 lab，请先更新它':'SSH 失败（'+code+'）'+(err.trim()?'：'+err.trim().split('\n').at(-1):'')))
   zlib.gunzip(raw,{maxOutputLength:BATCH+2*MAX_FILE},(e,body)=>e||body.subarray(-3).toString()!=='ok\n'?bad(Error('服务器的回答不完整')):ok(body.subarray(0,-3)))
  })
 })
}
function createPull({folder,login,run=ssh}){
 const stuck=new Map()      // a record that ends in half a line, by the size it had: not worth asking for again until it grows
 const state={at:null,error:login?null:'未配置 SSH',files:0,added:0}
 let busy=null
 const local=id=>{try{return fs.statSync(path.join(folder,id+'.ndjson')).size}catch{return 0}}
 async function work(){
  fs.mkdirSync(folder,{recursive:true})
  const list=(await run(login,'lab')).toString().split('\n').filter(Boolean).map(l=>{
   const m=/^(\d{1,16})\.ndjson (\d{1,12})$/.exec(l)
   if(!m)throw Error('服务器的列表无法识别')
   return {id:m[1],size:+m[2],have:local(m[1])}
  }).sort((a,b)=>b.id-a.id)
  const want=list.filter(f=>f.size>f.have&&f.size<=MAX_FILE&&stuck.get(f.id)!==f.size)
  let added=0
  while(want.length){
   const part=[];let bytes=0
   while(want.length&&part.length<FILES&&(!part.length||bytes+want[0].size-want[0].have<=BATCH)){bytes+=want[0].size-want[0].have;part.push(want.shift())}
   const body=await run(login,'lab '+part.map(f=>f.id+':'+f.have).join(' '))
   for(let at=0;at<body.length;){
    const end=body.indexOf(10,at),m=end<0?null:/^(\d{1,16}) (\d{1,12}) (\d{1,12})$/.exec(body.toString('latin1',at,end)),f=m&&part.find(f=>f.id===m[1]&&f.have===+m[2])
    if(!f||end+1+ +m[3]>body.length)throw Error('服务器的记录无法识别')
    const data=body.subarray(end+1,at=end+1+ +m[3]),whole=data.lastIndexOf(10)+1      // whole lines only: a run may be writing right now
    if(whole){fs.appendFileSync(path.join(folder,f.id+'.ndjson'),data.subarray(0,whole));added++}
    if(whole<data.length)stuck.set(f.id,f.have+data.length);else stuck.delete(f.id)
   }
  }
  Object.assign(state,{at:Date.now(),error:null,files:list.length,added})
 }
 return {
  state,
  // Everybody who asks while one is running gets that one. It never throws: what is already here stays readable without the server.
  pull:()=>login?busy??=work().catch(e=>{state.error=e.message;console.warn(new Date().toLocaleTimeString(),e.message)}).finally(()=>{busy=null}):Promise.resolve()
 }
}
module.exports={createPull,settings}
