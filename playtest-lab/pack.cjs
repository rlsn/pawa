// Bundle the fixed set of ES modules for a double-clickable offline copy.
const fs=require('node:fs'),path=require('node:path')
const read=file=>fs.readFileSync(path.join(__dirname,file),'utf8')
function offline(){
 const files=['catalog','data','glyphs','ui','review','build','observe','insight','app']
 const source=files.map(file=>{
   const js=read(file+'.js')
   const names=[...js.matchAll(/^export (?:const|function) (\w+)/gm)].map(m=>m[1])
   const code=js.replace(/^import (.+?) from '\.\/(\w+)\.js'$/gm,(_s,what,dep)=>{
     const key=what.startsWith('* as')?what.slice(5):what
     return 'const '+key+'=_'+dep
   }).replace(/^export default /m,'return ').replace(/^export /gm,'')
   return 'const _'+file+'=(()=>{\n'+code+'\nreturn {'+names.join(',')+'}\n})();'
 }).join('\n')
 const icon='data:image/svg+xml;base64,'+Buffer.from(read('mark.svg')).toString('base64')
 return read('index.html').replaceAll('./mark.svg',icon)
 .replace(/<link rel="stylesheet" href="\.\/(\w+\.css)">/g,(_,file)=>'<style>'+read(file)+'</style>')
 .replace('<script type="module" src="./app.js"></script>',()=>'<script type="module">\n'+source.replaceAll('./mark.svg',icon)+'\n</script>')
 .replace('</html>',()=> '<!--\n'+read('LICENSE-lucide.txt')+'\n-->\n</html>')
}
module.exports=offline
if(require.main===module){
 const dest=process.argv[2]||path.join(__dirname,'..','tools-local','PAWA-Lab.html')
 fs.mkdirSync(path.dirname(dest),{recursive:true})
 fs.writeFileSync(dest,offline())
 console.log(dest)
}
