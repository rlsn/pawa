'use strict'
// The deployed updater downloads only server/server.js. Keep its executable
// section editable and build the trailer from an explicit allowlist. No eval,
// remote loaders, dependency install, developer data, or raw recording files.
const fs=require('node:fs'),path=require('node:path'),zlib=require('node:zlib')
const lab=path.resolve(__dirname,'../playtest-lab')
const names=['index.html','mark.svg','lab.css','review.css','app.js','team.js','data.js','glyphs.js','ui.js','review.js','build.js','observe.js','insight.js','catalog.js']
const back=['playtest.cjs','lab-http.cjs','live.cjs','accounts.cjs','analytics.cjs']
const file=path.join(__dirname,'server.js')
const read=f=>fs.readFileSync(f,'utf8').replaceAll('\r\n','\n')
const prev=read(file),begin='// BEGIN GENERATED LAB\n'
if(!prev.includes(begin))throw Error('Missing generated section boundary')
const assets={}
for(const n of names){
 const src=read(path.join(lab,n)).replace('<p class="inset">正在加载试玩实验室…　<a href="http://127.0.0.1:18688/">打开新版后台</a></p>','<p class="inset">正在加载团队实验室…</p>')
 assets[n]=zlib.gzipSync(src,{level:9}).toString('base64')
}
const fields=back.map(n=>{
 const source=read(path.join(['playtest.cjs','lab-http.cjs'].includes(n)?__dirname:lab,n)).trimEnd()
 return JSON.stringify(n)+':function(module,require){\n'+source+'\n}'
}).join(',\n')
const verifier=JSON.parse(read(path.join(__dirname,'activation.json')))
if(Object.keys(verifier).sort().join(',')!=='adminName,setupHash'||!/^s1\.[A-Za-z0-9_-]{22}\.[A-Za-z0-9_-]{43}$/.test(verifier.setupHash))throw Error('Invalid first-use verifier')
const out=prev.split(begin)[0]+begin+
// Keep imports synchronous even on a stock Node 18 room server.
`// Produced by node server/package-lab.cjs. Edit the individual modules instead.
function hostedBootstrap(){return ${JSON.stringify(verifier)};}
function packagedLab(id){
 const factories={
${fields},
'registry.cjs':function(module){module.exports={catalog:${JSON.stringify(require('../playtest-lab/registry.cjs').catalog)}};}
 };
 const cache=new Map();
 function load(spec){
   if(spec.startsWith('node:'))return require(spec);
   const key=spec.split('/').pop();
   if(!Object.hasOwn(factories,key))throw Error('Unknown lab module '+key);
   if(cache.has(key))return cache.get(key).exports;
   const m={exports:{}};cache.set(key,m);factories[key](m,load);return m.exports;
 }
 return load(id);
}
function labAssets(){return ${JSON.stringify(assets,null,1)};}
`
if(process.argv.includes('--check')){
 if(prev!==out)throw Error('Stale lab bundle. Run node server/package-lab.cjs')
}else fs.writeFileSync(file,out)
console.log('Room server with dashboard:',Buffer.byteLength(out),'bytes')
