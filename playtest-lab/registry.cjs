// The room service also runs on Node 18. The generated registry is a JSON literal.
const fs=require('node:fs'),path=require('node:path')
const source=fs.readFileSync(path.join(__dirname,'catalog.js'),'utf8')
module.exports={catalog:JSON.parse(source.split('export const catalog=')[1])}
