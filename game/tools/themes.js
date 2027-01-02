// Every boss has written its own music. Each piece is two files that run in step: mus_boss_<id> (stereo, an introduction and then a loop) and
// fight_boss_<id>, which is laid over it once the boss is angry. The scores are in scores/, one for each boss; LADY CLAUDE's is
// a recording, see make_music.js. Usage: node game/tools/themes.js [bosses...]      all of them take about a minute
'use strict';
const fs = require('fs'), path = require('path');

const THEMES = Object.fromEntries(fs.readdirSync(path.join(__dirname, 'scores')).filter(f => f.endsWith('.js')).map(f => [f.slice(0, -3), () => require('./scores/' + f)]));
module.exports = { THEMES };

if (require.main === module) { // each piece in a process of its own, a few at a time: a piece needs about 200 MB while it is being mixed
  const { spawn } = require('child_process'), a = process.argv.slice(2); if (a[0] === '--one') THEMES[a[1]](); else { const all = (a.length ? a : Object.keys(THEMES)).slice(), most = Math.max(1, Math.min(4, require('os').cpus().length)); let bad = 0; const next = () => { const id = all.shift(); if (id === undefined) return; const p = spawn(process.execPath, [__filename, '--one', id], { stdio: 'inherit' }); p.on('exit', c => { if (c) { bad = 1; console.error('failed: ' + id); } process.exitCode = bad; next(); }); }; for (let i = 0; i < most; i++) next(); }
}
