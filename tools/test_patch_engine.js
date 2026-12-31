// node tools/test_patch_engine.js: hours of play must not make the lists of WebGL objects longer.
'use strict';
const assert = require('assert'), { patch, OLD, KINDS, ASK, PLACES } = require('./patch_engine.js');
// what matters of index.js: the numbers, and one way to delete each kind of object
const src = `var GL={counter:1,${KINDS.map(k => k + ':[]').join()},${OLD}};var gone={${KINDS.map(k => `${k}:${k === 'contexts' ? 'contextHandle=>{GL.contexts[contextHandle]=null}' : `id=>{GL.${k}[id]=null}`}`).join()}};var FS={readFile(path){}};var GodotAudio={createStream(streamId,sourceBuffer,options={}){}};function removeStream(id){}/*${PLACES.join('')}*/${ASK}return 0}return {GL,gone,ask:_godot_audio_sample_stream_is_registered,GodotAudio}`;
const engine = js => new Function(js)();

function play({ GL, gone }, frames, live, churn) {
  const add = (k, o) => { const t = GL[k], id = GL.getNewId(t); assert(id > 0, 'number 0 means none'); assert(!t[id], 'a number in use was given out again'); assert(id < GL.counter, 'glGetProgramiv refuses numbers from the counter up'); t[id] = o; return id; };
  const kept = []; for (let i = 1; i <= live; i++) kept.push([add('buffers', i), i]);
  for (let f = 0; f < frames; f++) {
    const ids = []; for (let i = 0; i < churn; i++) ids.push(add('buffers', 'b'));
    for (const id of ids) { gone.buffers(id); gone.buffers(id); }      // deleting twice frees one number, not two
    gone.buffers(0); for (const k of KINDS) if (k !== 'buffers') { const id = add(k, k); if (f % 50) gone[k](id); }
  }
  for (const [id, o] of kept) assert.strictEqual(GL.buffers[id], o, 'what is still there keeps its number');
  return Math.max(...KINDS.map(k => GL[k].length));
}

const before = play(engine(src), 2000, 5000, 200), after = play(engine(patch(src)), 20000, 5000, 200);
assert(before > 400000, 'the old way grows'); assert.strictEqual(after, 5201, 'the new way has room for what is there at once, and for number 0');
assert.strictEqual(patch(patch(src)), patch(src)); assert.throws(() => patch('something else')); assert.throws(() => patch(src.replace('GL.vaos[id]=null', '')));
const heard = engine(patch(src)); heard.ask(''); assert.strictEqual(globalThis.pawaAudio, heard.GodotAudio, 'the page gets at the sounds'); assert.throws(() => patch(src.replace(ASK, 'function other(){')));
for (const s of PLACES) assert.throws(() => patch(src.replace(s, '')), 'the stand-ins for shaders need all of this');
console.log(`ok: ${before} places after 2000 frames without the patch, ${after} after 20000 frames with it`);
