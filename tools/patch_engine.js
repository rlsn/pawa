// Lets the browser version run for hours. Godot's web build gives every WebGL object a number that is never used twice, and keeps a list for
// each kind of object that is as long as the highest number so far. Drawing the interface alone takes some 300 new objects a frame, so after
// half an hour to an hour the lists fill the 4 GB a page may have and the browser kills it. Here a number is free again once its object is gone,
// as with any other graphics driver.
//   node tools/patch_engine.js [folder]      (default build/web, called by build.sh)
'use strict';
const fs = require('fs'), path = require('path');
const OLD = 'getNewId:table=>{var ret=GL.counter++;for(var i=table.length;i<ret;i++){table[i]=null}return ret}';
// Number 0 means "none" to OpenGL. Some calls refuse numbers from GL.counter up.
const NEW = 'getNewId:table=>{if(!table.length)table[0]=null;var ret=table.free?.pop()??table.length;if(ret>=GL.counter)GL.counter=ret+1;return ret},letGo:(table,id)=>{if(table[id]){table[id]=null;(table.free??=[]).push(id)}}';
const GONE = /GL\.(\w+)\[(id|contextHandle)\]=null/g, KINDS = ['buffers', 'contexts', 'framebuffers', 'programs', 'queries', 'renderbuffers', 'shaders', 'syncs', 'textures', 'vaos'];

function patch(js) {
  if (js.includes(NEW)) return js;
  const kinds = [...js.matchAll(GONE)].map(m => m[1]).sort();
  if (js.split(OLD).length !== 2 || kinds.join() !== KINDS.join()) throw new Error('index.js looks after its WebGL objects in another way than expected. Has Godot been updated? See tools/patch_engine.js');
  return js.replace(GONE, 'GL.letGo(GL.$1,$2)').replace(OLD, () => NEW);
}

module.exports = { patch, OLD, KINDS };
if (require.main === module) {
  const f = path.join(path.resolve(process.argv[2] || path.join(__dirname, '../build/web')), 'index.js');
  fs.writeFileSync(f, patch(fs.readFileSync(f, 'utf8'))); console.log('index.js: WebGL numbers are used again');
}
