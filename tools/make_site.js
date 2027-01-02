// Pages for people who search and for the machines that help them: a guide in three languages, sitemap.xml and robots.txt.
//   node tools/make_site.js [folder]      (default build/web, called by build.sh)
'use strict';
const fs = require('fs'), path = require('path');
const OUT = path.resolve(process.argv[2] || path.join(__dirname, '../build/web')), SITE = 'https://pawa.dev', REPO = 'https://github.com/rlsn/pawa';
const INDEXNOW = 'b7c1e0a94f6d4d2f8e35a1c2790bd6e4';      // proves to Bing and others that a "this page changed" message is ours. Public by design
const T = {
  en: { file: 'guide', name: 'English', title: 'PAWA guide: free co-op action game in your browser', desc: 'Program your own superpowers and take down eleven world bosses, alone or with up to five friends. PAWA is a free open-world co-op shooter that runs in the browser. No download, no account.',
    play: 'Play now', free: 'Free. No download, no account.', h1: 'Program your own superpowers', lead: 'Everyone woke up with powers. PAWA is an open-world action game that runs in your browser. Your power starts out as a spark. You build the rest from whatever falls off the monsters, alone or in a room of up to six players.',
    parts: [
      ['Build your own powers', 'powers', 'The power editor: modules in a row, with the damage each cast will do', ['Monsters, shops and chests drop <b>modules</b>: shots, modifiers, multicasts, triggers, logic and passives, close to two hundred in all. You line them up inside a <b>potential</b>, and the order you put them in is the program. Fire in front of a rocket makes a burning rocket. A trigger makes one shot let go of the next where it lands.', 'You carry two powers, one on each mouse button, and you can rebuild them while you walk around. Swords and other close combat work too.']],
      ['An open world with a bad attitude', 'snow', 'Fighting a yeti and a wolf in the snow of Mount Overtime', ['Eleven regions share one map: a nervous suburb, the red spires of the Shattered Badlands, a beach resort, a snowed-in mountain, a city that never sleeps and more. Each has its own monsters, music, shops and weather, and the weather changes the rules. You cross it on foot, by dash, by jump or by metro.', 'Some places are on no map. You will need a build that gets you there.']],
      ['Eleven world bosses', 'boss', 'Hermit Cruise, a crab that moved into a cruise ship, raises its claws', ['Every region is guarded by a boss with a <b>signature module</b> you can only get from it, such as a shell that sends shots back or five cars in one lane. The first time you beat one, you also choose a perk that changes how you play.']],
      ['Play with friends or strangers', 'city', 'A night fight in Pawa City with lava on the road', ['Open a room, name it, and send your friends the link or the four-letter code. Rooms can be open to everybody or locked with a password, and up to six people can play. Bosses get tougher with more players, while drops are shared and perks are your own.', 'Your worlds save themselves in your browser, up to three at a time. Any save goes on alone or as a room, and everybody who played in it gets their things back. When it all gets too easy, there are ten ascension levels.']]],
    faqH: 'Questions', faq: [['Is PAWA free?', 'Yes. There is nothing to buy, no account and no advertising. The source code is open under the MIT licence.'], ['Do I need to download anything?', 'No. Open pawa.dev in a desktop browser such as Chrome, Edge, Firefox or Safari and it starts after a short loading screen.'], ['How many people can play together?', 'Up to six in one room. You can also play the whole world alone.'], ['Does it work on a phone?', 'It is made for a mouse and a keyboard, or a controller, so you need a computer.'], ['Is my progress saved?', 'Yes, automatically, in your browser, for up to three worlds. Clearing the data of this site in your browser erases them.'], ['Which languages are there?', 'English, Simplified Chinese and Japanese.']],
    keysH: 'Controls', keys: [['W A S D', 'Move'], ['Space', 'Jump, and jump again in the air'], ['Shift', 'Dash, hold to sprint'], ['Left and right mouse button', 'Your two powers'], ['E', 'Open the power editor'], ['F', 'Use, open, help a friend up'], ['1 to 4', 'Drinks'], ['M', 'World map'], ['C', 'Commands for your team, hold and pick one'], ['Enter', 'Chat'], ['Tab', 'Pause']], src: 'Source code' },
  zh: { file: 'guide-zh', name: '简体中文', title: 'PAWA 指南：免费的浏览器联机动作游戏', desc: '亲手编写你的超能力，单人或和最多五位好友一起击败十一个世界首领。PAWA 是一款在浏览器里运行的免费开放世界联机射击游戏。无需下载，无需注册。',
    play: '立即开玩', free: '免费，无需下载，无需注册。', h1: '亲手编写你的超能力', lead: '一觉醒来，人人都有了超能力。PAWA 是一款在浏览器里运行的开放世界动作游戏。你的超能力起初只是一点火花，其余的都要用怪物身上掉下来的东西拼出来。可以单人游玩，也可以最多六人同在一个房间。',
    parts: [
      ['组装自己的超能力', 'powers', '超能力编辑界面：一排模块，以及每次施放的伤害', ['怪物、商店和箱子会掉落<b>模块</b>：射击、修饰、多重施放、触发、逻辑和被动，共近两百种。把它们排进一个<b>核心</b>里，排列顺序就是程序。火焰放在火箭前面，就是燃烧的火箭；触发器能让一发子弹在落点放出下一发。', '你有两个超能力，鼠标左右键各一个，边走边改也没问题。想拿剑近身战斗也行。']],
      ['脾气很差的开放世界', 'snow', '在加班山的雪地里与雪怪和狼战斗', ['十一个地区同在一张地图上：神经紧张的郊区、石峰林立的荒石大漠、海滩度假村、大雪封山的高峰、永不入睡的城市等等。每个地区都有自己的怪物、音乐、商店和天气，而天气会改变规则。你可以步行、冲刺、跳跃，也可以坐地铁。', '有些地方不在任何地图上。想去的话，你得先拼出能到那里的超能力。']],
      ['十一个世界首领', 'boss', '住进邮轮的寄居蟹举起了钳子', ['每个地区都由一个首领把守，身上有只能从它那里得到的<b>专属模块</b>，比如能把子弹弹回去的壳，或者同一条车道上的五辆车。第一次击败首领时，你还能选择一个改变玩法的特长。']],
      ['和朋友或陌生人一起玩', 'city', '啪哇市的夜战，路面上流着岩浆', ['开一个房间，起个名字，把链接或四位代码发给朋友。房间可以对所有人开放，也可以设密码，最多六人。人越多首领越强，掉落物共享，特长各自拥有。', '你的世界会自动保存在浏览器里，最多三个。任何存档都能单人继续，也能开成房间，曾经一起玩的人都能拿回自己的东西。觉得太简单了？还有十级进阶难度。']]],
    faqH: '常见问题', faq: [['PAWA 免费吗？', '免费。没有付费内容，不用注册，也没有广告。源代码以 MIT 许可证开放。'], ['需要下载吗？', '不需要。用电脑浏览器（Chrome、Edge、Firefox 或 Safari）打开 pawa.dev，稍等加载即可开始。'], ['最多几个人一起玩？', '一个房间最多六人，也可以一个人玩遍整个世界。'], ['手机能玩吗？', '游戏需要鼠标和键盘，或者手柄，请使用电脑。'], ['进度会保存吗？', '会，自动保存在浏览器里，最多三个世界。清除本网站的浏览器数据会删除存档。'], ['支持哪些语言？', '英语、简体中文和日语。']],
    keysH: '操作', keys: [['W A S D', '移动'], ['空格', '跳跃，空中可再跳一次'], ['Shift', '冲刺，按住奔跑'], ['鼠标左右键', '两个超能力'], ['E', '打开超能力编辑'], ['F', '使用、打开、扶起队友'], ['1 到 4', '饮料'], ['M', '世界地图'], ['C', '指挥队友，按住再选一条'], ['Enter', '聊天'], ['Tab', '暂停']], src: '源代码' },
  ja: { file: 'guide-ja', name: '日本語', title: 'PAWA ガイド：ブラウザで遊べる無料の協力アクションゲーム', desc: '自分だけの超能力をプログラムして、11体のワールドボスを倒そう。ひとりでも、最大5人の仲間とでも。PAWAはブラウザで動く無料のオープンワールド協力シューター。ダウンロードも登録も不要。',
    play: '今すぐ遊ぶ', free: '無料。ダウンロードも登録も不要。', h1: '自分だけの超能力をプログラムしよう', lead: 'ある朝、誰もが能力に目覚めた。PAWAはブラウザで動くオープンワールドのアクションゲーム。最初の能力は小さな火花だけ。残りはモンスターが落とすもので組み立てていく。ひとりでも、最大6人の部屋でも遊べる。',
    parts: [
      ['自分だけの能力を組み立てる', 'powers', '能力の編集画面。並べたモジュールと、発動ごとのダメージ', ['モンスター、店、宝箱からは<b>モジュール</b>が手に入る。ショット、修飾、同時発動、トリガー、ロジック、パッシブなど、全部で200種類近く。それを<b>ポテンシャル</b>に並べると、その順番がプログラムになる。ロケットの前に炎を置けば燃えるロケットに、トリガーを使えば着弾点から次の弾が飛び出す。', '能力はマウスの左右ボタンにひとつずつ。歩きながらでも組み替えられる。剣などの近接戦闘もできる。']],
      ['機嫌の悪いオープンワールド', 'snow', '残業山の雪の中でイエティとオオカミと戦う', ['11の地域が1枚の地図に広がる。落ち着かない郊外、赤い岩峰がそびえる荒石の大砂漠、ビーチリゾート、雪に閉ざされた山、眠らない街など。それぞれにモンスター、音楽、店、天気があり、天気はルールまで変える。移動は徒歩、ダッシュ、ジャンプ、そして地下鉄で。', 'どの地図にも載っていない場所もある。たどり着くには、それなりの能力が必要だ。']],
      ['11体のワールドボス', 'boss', '客船に引っ越したヤドカリがハサミを振り上げる', ['各地域を守るボスは、そこでしか手に入らない<b>シグネチャーモジュール</b>を持っている。弾を跳ね返す殻や、1車線に5台の車など。初めて倒したときは、遊び方が変わる特技もひとつ選べる。']],
      ['友達とも、知らない人とも', 'city', '夜のパワシティ。道路には溶岩', ['部屋を開いて名前をつけ、リンクか4文字のコードを友達に送ろう。誰でも入れる部屋にも、パスワード付きの部屋にもできて、最大6人。人数が増えるとボスは強くなる。落とし物は共有、特技は各自のもの。', 'ワールドはブラウザに自動保存され、3つまで残せる。どのセーブもひとりで続けることも、部屋として開くこともでき、一緒に遊んだ人の持ち物もそのまま。簡単すぎると感じたら、10段階のアセンションが待っている。']]],
    faqH: 'よくある質問', faq: [['PAWAは無料ですか？', 'はい。課金も登録も広告もありません。ソースコードはMITライセンスで公開されています。'], ['ダウンロードは必要ですか？', 'いいえ。パソコンのブラウザ（Chrome、Edge、Firefox、Safariなど）で pawa.dev を開き、少し読み込みを待つだけです。'], ['何人で遊べますか？', 'ひとつの部屋に最大6人。ひとりで全部遊ぶこともできます。'], ['スマートフォンで遊べますか？', 'マウスとキーボード、またはコントローラーで操作するゲームなので、パソコンが必要です。'], ['進行状況は保存されますか？', 'はい。ブラウザに自動で、3つのワールドまで保存されます。このサイトのデータをブラウザから削除すると消えます。'], ['対応言語は？', '英語、簡体字中国語、日本語です。']],
    keysH: '操作方法', keys: [['W A S D', '移動'], ['スペース', 'ジャンプ。空中でもう一度'], ['Shift', 'ダッシュ、長押しで走る'], ['マウスの左右ボタン', '2つの能力'], ['E', '能力の編集画面'], ['F', '使う、開ける、仲間を起こす'], ['1〜4', 'ドリンク'], ['M', 'ワールドマップ'], ['C', '仲間に指示、長押しして選ぶ'], ['Enter', 'チャット'], ['Tab', 'ポーズ']], src: 'ソースコード' },
};
const CODE = { en: 'en', zh: 'zh-Hans', ja: 'ja' }, url = k => `${SITE}/${T[k].file}`, ld = o => `<script type="application/ld+json">${JSON.stringify(o).replace(/</g, '\\u003c')}</script>`;
const alts = Object.keys(T).map(k => `<link rel="alternate" hreflang="${CODE[k]}" href="${url(k)}">`).join('') + `<link rel="alternate" hreflang="x-default" href="${url('en')}">`;
const plain = s => s.replace(/<[^>]+>/g, '');
const page = (k, t) => `<!DOCTYPE html>
<html lang="${CODE[k]}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>${t.title}</title><meta name="description" content="${t.desc}"><link rel="canonical" href="${url(k)}">${alts}
<link rel="icon" href="/index.icon.png"><meta name="theme-color" content="#100d1e">
<meta property="og:type" content="website"><meta property="og:site_name" content="PAWA"><meta property="og:title" content="${t.title}"><meta property="og:description" content="${t.desc}"><meta property="og:url" content="${url(k)}"><meta property="og:image" content="${SITE}/card.jpg"><meta name="twitter:card" content="summary_large_image">
${ld({ '@context': 'https://schema.org', '@type': 'FAQPage', inLanguage: CODE[k], mainEntity: t.faq.map(([q, a]) => ({ '@type': 'Question', name: q, acceptedAnswer: { '@type': 'Answer', text: a } })) })}
<style>
*{box-sizing:border-box}body{margin:0;background:#100d1e;color:#fff;font:17px/1.65 system-ui,"Segoe UI","PingFang SC","Hiragino Sans","Microsoft YaHei",sans-serif}
main,header,footer{max-width:1040px;margin:0 auto;padding:0 24px}header{display:flex;flex-wrap:wrap;gap:8px 20px;align-items:center;padding-top:22px;padding-bottom:22px}
a{color:#7fdcff}header b{font-size:26px;color:#ffd23f;letter-spacing:1px;margin-right:auto}header b a{color:inherit;text-decoration:none}
h1{font-size:clamp(32px,6vw,56px);line-height:1.12;margin:34px 0 18px;max-width:16em}h2{font-size:28px;line-height:1.25;margin:0 0 12px}p{margin:0 0 14px;color:#dcd8ee;max-width:42em}.lead{font-size:20px}
.go{display:inline-block;margin:10px 16px 10px 0;padding:14px 34px;border-radius:12px;background:#ffd23f;color:#100d1e;font-weight:800;font-size:20px;text-decoration:none}.go:hover,.go:focus{background:#fff}.free{color:#b9b4d2}
section{padding:34px 0;border-left:0}img{width:100%;height:auto;display:block;border-radius:14px;margin:0 0 20px;background:#1b1633}
dt{font-weight:700;margin-top:16px}dd{margin:2px 0 0;color:#dcd8ee;max-width:42em}table{border-collapse:collapse}th,td{text-align:left;padding:8px 26px 8px 0;border-bottom:1px solid #ffffff1f;vertical-align:top}th{color:#ffd23f;font-weight:700}td{color:#dcd8ee}
footer{padding-top:30px;padding-bottom:50px;color:#b9b4d2}@media(min-width:900px){.two{display:grid;grid-template-columns:1.25fr 1fr;gap:34px;align-items:center}.two img{margin:0}.two:nth-of-type(even) img{order:2}.two:nth-of-type(even){grid-template-columns:1fr 1.25fr}}
</style></head><body>
<header><b><a href="/">PAWA</a></b>${Object.keys(T).map(q => q === k ? `<span aria-current="page">${T[q].name}</span>` : `<a href="/${T[q].file}" hreflang="${CODE[q]}" lang="${CODE[q]}">${T[q].name}</a>`).join('')}</header>
<main><h1>${t.h1}</h1><p class="lead">${t.lead}</p><p><a class="go" href="/">${t.play}</a> <span class="free">${t.free}</span></p>
${t.parts.map(([h, img, alt, ps], i) => `<section class="two"><img src="/${img}.jpg" width="1280" height="720" alt="${alt}"${i ? ' loading="lazy"' : ''}><div><h2>${h}</h2>${ps.map(p => `<p>${p}</p>`).join('')}</div></section>`).join('\n')}
<section><h2>${t.keysH}</h2><table>${t.keys.map(([a, b]) => `<tr><th scope="row">${a}</th><td>${b}</td></tr>`).join('')}</table></section>
<section><h2>${t.faqH}</h2><dl>${t.faq.map(([q, a]) => `<dt>${q}</dt><dd>${a}</dd>`).join('')}</dl><p><a class="go" href="/">${t.play}</a></p></section></main>
<footer><a href="${REPO}">${t.src}</a></footer></body></html>
`;
const put = (f, s) => fs.writeFileSync(path.join(OUT, f), s);
for (const k in T) put(T[k].file + '.html', page(k, T[k]));
const day = new Date().toISOString().slice(0, 10), links = Object.keys(T).map(k => `<xhtml:link rel="alternate" hreflang="${CODE[k]}" href="${url(k)}"/>`).join('');
put('sitemap.xml', `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">\n<url><loc>${SITE}/</loc><lastmod>${day}</lastmod></url>\n${Object.keys(T).map(k => `<url><loc>${url(k)}</loc><lastmod>${day}</lastmod>${links}</url>`).join('\n')}\n</urlset>\n`);
put('robots.txt', `User-agent: *\nAllow: /\n\nSitemap: ${SITE}/sitemap.xml\n`);
put(INDEXNOW + '.txt', INDEXNOW);
put('indexnow.json', JSON.stringify({ host: 'pawa.dev', key: INDEXNOW, urlList: [SITE + '/', ...Object.keys(T).map(url)] }));
// the short version for the front page, which is otherwise one big canvas
const front = path.join(OUT, 'index.html');
if (fs.existsSync(front)) {
  const game = { '@context': 'https://schema.org', '@type': ['VideoGame', 'WebApplication'], name: 'PAWA', url: SITE + '/', description: T.en.desc, image: [SITE + '/card.jpg', ...['powers', 'snow', 'boss', 'city'].map(i => `${SITE}/${i}.jpg`)], genre: ['Action', 'Shooter', 'Open world', 'Co-op'], applicationCategory: 'GameApplication', gamePlatform: 'Web browser', operatingSystem: 'Any', browserRequirements: 'WebGL 2, mouse and keyboard or a gamepad', playMode: ['SinglePlayer', 'CoOp', 'MultiPlayer'], numberOfPlayers: { '@type': 'QuantitativeValue', minValue: 1, maxValue: 6 }, inLanguage: Object.values(CODE), isAccessibleForFree: true, offers: { '@type': 'Offer', price: '0', priceCurrency: 'USD' }, license: 'https://opensource.org/license/mit', sameAs: [REPO] };
  const html = fs.readFileSync(front, 'utf8'); for (const mark of ['<!--LD-->', '/*TIPS*/']) if (!html.includes(mark)) throw new Error('index.html has no place for ' + mark);
  // the loading screen shows the game's own tips, in the languages the game has them in
  const from = f => fs.readFileSync(path.join(__dirname, '../game', f), 'utf8'), list = JSON.parse('[' + from('ui/load_ui.gd').match(/TIPS := \[([\s\S]*?)\]\r?\n/)[1] + ']');
  const tips = Object.keys(T).map(k => { const d = k === 'en' ? {} : JSON.parse(from(`i18n/${k}.json`)); return `${k}: ` + JSON.stringify(list.map(s => d[s] || s)).replace(/</g, '\\u003c'); }).join(', ');
  fs.writeFileSync(front, html.replace('/*TIPS*/', () => tips).replace('<!--LD-->', () => ld(game)));
}
console.log('site pages: ' + Object.values(T).map(t => t.file).join(', ') + ', sitemap.xml, robots.txt');
