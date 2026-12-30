// Lets the browser version run for hours. Godot's web build gives every WebGL object a number that is never used twice, and keeps a list for
// each kind of object that is as long as the highest number so far. Drawing the interface alone takes some 300 new objects a frame, so after
// half an hour to an hour the lists fill the 4 GB a page may have and the browser kills it. Here a number is free again once its object is gone,
// as with any other graphics driver.
// It also lets the page reach the engine's sounds, to add music to them that it has decoded itself (pawaTunes in game/web/shell.html).
//   node tools/patch_engine.js [folder]      (default build/web, called by build.sh)
'use strict';
const fs = require('fs'), path = require('path');
const OLD = 'getNewId:table=>{var ret=GL.counter++;for(var i=table.length;i<ret;i++){table[i]=null}return ret}';
// Number 0 means "none" to OpenGL. Some calls refuse numbers from GL.counter up.
const NEW = 'getNewId:table=>{if(!table.length)table[0]=null;var ret=table.free?.pop()??table.length;if(ret>=GL.counter)GL.counter=ret+1;return ret},letGo:(table,id)=>{if(table[id]){table[id]=null;(table.free??=[]).push(id)}}';
const ASK = 'function _godot_audio_sample_stream_is_registered(p_id){', HEAR = ASK + 'globalThis.pawaAudio=GodotAudio;GodotAudio.FS=FS;';
const GONE = /GL\.(\w+)\[(id|contextHandle)\]=null/g, KINDS = ['buffers', 'contexts', 'framebuffers', 'programs', 'queries', 'renderbuffers', 'shaders', 'syncs', 'textures', 'vaos'];
// How the engine finds the places in a shader that it sets. The stand-ins in game/web/shell.html (see wake there) answer in just this way, and without it things could turn invisible.
const PLACES = ['program.uniformIdCounter=1;', 'GLctx.linkProgram(program);program.uniformLocsById=0;program.uniformSizeAndIdsByName={}', 'if(!uniformLocsById){program.uniformLocsById=uniformLocsById={};program.uniformArrayNamesById={};var numActiveUniforms=GLctx.getProgramParameter(program,35718);',
  'var sizeAndId=program.uniformSizeAndIdsByName[uniformBaseName];if(sizeAndId&&arrayIndex<sizeAndId[0]){arrayIndex+=sizeAndId[1];if(uniformLocsById[arrayIndex]=uniformLocsById[arrayIndex]||GLctx.getUniformLocation(program,name)){return arrayIndex}}',
  'var webglLoc=program.uniformLocsById[location];if(typeof webglLoc=="number"){', 'GLctx.useProgram(program);GLctx.currentProgram=program'];

function patch(js) {
  if (js.includes(NEW)) return js;
  const kinds = [...js.matchAll(GONE)].map(m => m[1]).sort();
  if (js.split(OLD).length !== 2 || kinds.join() !== KINDS.join() || js.split(ASK).length !== 2 || !/createStream\(streamId,sourceBuffer,options/.test(js) || !js.includes('function removeStream(id)') || !js.includes('readFile(path') || !PLACES.every(s => js.includes(s))) throw new Error('index.js looks after its WebGL objects, its shaders or its sounds in another way than expected. Has Godot been updated? See tools/patch_engine.js');
  return js.replace(GONE, 'GL.letGo(GL.$1,$2)').replace(OLD, () => NEW).replace(ASK, () => HEAR);
}

module.exports = { patch, OLD, KINDS, ASK, PLACES };
if (require.main === module) {
  const f = path.join(path.resolve(process.argv[2] || path.join(__dirname, '../build/web')), 'index.js');
  fs.writeFileSync(f, patch(fs.readFileSync(f, 'utf8'))); console.log('index.js: WebGL numbers are used again, and the page can add music');
}
