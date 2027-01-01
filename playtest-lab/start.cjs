// Local two-port start. Separate shells/processes keep analysis off the game event loop.
'use strict'
const fs=require('node:fs'),path=require('node:path'),{spawn}=require('node:child_process')
const cwd=path.resolve(__dirname,'..')
const home=path.join(cwd,'tools-local','lab-v3')
const env={...process.env,PAWA_WEB:process.env.PAWA_WEB||path.join(home,'web'),
 PAWA_LAB_DIR:process.env.PAWA_LAB_DIR||path.join(home,'records'),
 PAWA_STATS:path.join(home,'stats.json'),PAWA_BOARD:path.join(home,'board.json'),
 BIND:'127.0.0.1',PAWA_ORIGINS:'http://127.0.0.1:18768'}
if(!fs.existsSync(path.join(env.PAWA_WEB,'index.pck')))throw Error('请提供已有的 PAWA_WEB 网页导出目录。')
fs.mkdirSync(home,{recursive:true})
const children=[['server/server.js','18768'],['playtest-lab/serve.cjs','18688']].map(args=>spawn(process.execPath,args,{cwd,env,windowsHide:true,stdio:'inherit'}))
const stop=()=>{for(const child of children)if(child.exitCode==null&&!child.killed)child.kill()}
for(const child of children)child.on('exit',code=>{if(code)process.exitCode=code;stop()})
process.on('SIGINT',stop)
process.on('SIGTERM',stop)
