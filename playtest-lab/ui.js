import glyphs from './glyphs.js'
import {people,registry,colors} from './data.js'
let roster=people
export function setRoster(a){roster=a}
const icons={arrow:'ArrowRight',chevron:'ChevronRight',clock:'Clock3',search:'Search',close:'X',star:'Star',bolt:'Zap',help:'CircleHelp',reset:'RotateCcw',users:'Users',filter:'ListFilter',left:'ChevronLeft',down:'ChevronDown',send:'SendHorizontal',ai:'Sparkles',calendar:'CalendarDays',next:'ChevronRight',back:'ArrowLeft',refresh:'RotateCw',warning:'CircleAlert',heart:'HeartPulse',chart:'ChartSpline',trash:'Trash2',money:'Coins',edit:'Pencil',alert:'CircleAlert',user:'UserRound',fire:'Flame',copy:'ClipboardList',note:'StickyNote',link:'ArrowUpRight',target:'Target'}
export function icon(name,size=17){
 const g=icons[name]||name[0].toUpperCase()+name.slice(1)
 return `<svg aria-hidden="true" class="ic" width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.85" stroke-linecap="round" stroke-linejoin="round">${glyphs[g]||glyphs.CircleDot}</svg>`
}
export const num=x=>x!=null&&Number.isFinite(+x)?Number(x).toLocaleString('zh-CN',{maximumFractionDigits:2}):'—'
export const pct=(x,y)=>y?num(Math.round(x/y*1000)/10)+'%':'—'
export const esc=(v='')=>String(v).replace(/[&<>"']/g,x=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[x]))
export const badge=(t,tone='')=>`<span class="badge ${tone}">${t}</span>`
export function avatar(i){
 const faces=[
 ['#ffddbd','#f5682e','#733524','M2 9V4h3v2h6V4h3v6H2Z','M4 9h8v3h-2v2H6v-2H4Z'],
 ['#cbe8ff','#4779e6','#263360','M1 10V7h3V5h2V3h4v2h2v2h2v3Z','M4 9h8v5H4Z'],
 ['#bcf2e4','#109783','#0b4844','M2 11V6h1V3h3v2h4V3h3v3h1v5Z','M3 9h10v4h-2v1H5v-1H3Z'],
 ['#e8dbff','#925bce','#3b2866','M2 10V8h2V6h1V4h2V2h4v2h-1v2h2v2h2v2Z','M4 10h8v4H4Z']
 ][i%4]||[]
 return `<svg class="avatar" width="26" height="26" viewBox="0 0 16 16" aria-hidden="true"><rect width="16" height="16" fill="${faces[0]}"/><g shape-rendering="crispEdges"><path fill="${faces[2]}" d="M3 7h10v6h-2v2H5v-2H3Z"/><path fill="${faces[1]}" d="${faces[3]}M3 16v-2h10v2Z"/><path fill="${i===3?faces[2]:'#fff3dc'}" d="${faces[4]}"/><path fill="${i===3?'#fff4b8':faces[2]}" d="M5 10h1v2H5zm5 0h1v2h-1Z"/><path fill="#ffffff" opacity=".65" d="M6 6h2v1H6Z"/></g></svg>`
}
export const who=i=>`<span class="who">${avatar(i)}${roster[i]??''}</span>`
export function mod(name){
 const m=registry.find(v=>name===v.name)
 const color=({传说:'gold',史诗:'purple',稀有:'blue',优秀:'green'})[m?.rarity]||'neutral'
 const ic=({主角光环:'Crown',闪电:'Zap',火球:'Flame',消防栓:'Droplets',冰霜碎片:'Snowflake',火箭弹:'Rocket',黑洞:'Orbit',陨石:'Flame',电火花:'Zap',脉冲弹:'Activity',回南天:'Droplets',霰弹:'Crosshair',手速:'Timer',战术核弹:'Atom'})[name]||(m?.type==='修饰'?'WandSparkles':'Target')
 return `<span class="mod"><span class="tile ${color}">${icon(ic,15)}</span>${esc(name)}</span>`
}
export const stats=list=>`<div class="metrics" style="--count:${list.length}">${list.map(([label,value,foot])=>`<div class="panel stat"><div class="statlabel">${label}</div><div class="statval">${value}</div><div class="muted tiny">${foot??''}</div></div>`).join('')}</div>`
export const card=(title,body,tools='')=>`<section class="panel"><div class="cardhead"><h2>${title}</h2>${tools||''}</div>${body}</section>`
export const table=(head,rows)=>`<div class="tablewrap"><table><thead><tr>${head.map(t=>`<th>${t}</th>`).join('')}</tr></thead><tbody>${rows.map(row=>`<tr>${row.map(v=>`<td>${v??'—'}</td>`).join('')}</tr>`).join('')||`<tr><td colspan="${head.length}" class="empty">没有符合条件的记录</td></tr>`}</tbody></table></div>`
export function bars(rows){
 const max=Math.max(1,...rows.map(r=>Math.abs(r[1])))
 return `<div class="bars">${rows.map(([label,n,color,display])=>`<div class="barrow"><div>${label}</div><div class="rail"><i style="width:${Math.abs(n)/max*100}%;background:${color||'var(--accent)'}"></i></div><strong>${display??num(n)}</strong></div>`).join('')||'<div class="empty">没有符合条件的记录</div>'}</div>`
}
export function controls(c){
 const actions=[], plots=[]
 c.on=(fn,type='click')=>{
   const id=actions.length
   actions.push([type,fn])
   return 'data-ev-'+type+'="'+id+'"'
 }
 c.btn=(label,fn,cl='')=>`<button type="button" class="btn ${cl}" ${c.on(fn)}>${label}</button>`
 c.sel=(key,items,d)=>`<select aria-label="${esc(key)}" ${c.on(e=>c.set({[key]:items[e.currentTarget.selectedIndex][0]}),'change')}>${items.map(([id,label])=>`<option value="${esc(id)}" ${(c.s[key]??d)===id?'selected':''}>${esc(label)}</option>`).join('')}</select>`
 c.tabs=(key,items,d)=>`<div class="seg">${items.map(([id,label])=>`<button type="button" aria-pressed="${(c.s[key]??d)===id}" ${c.on(()=>c.set({[key]:id}))}>${label}</button>`).join('')}</div>`
 c.line=(series,labels,opts={})=>{
   const idx=plots.push([series,labels,opts])-1
   return `<div class="linebox" data-chart="${idx}"></div>`
 }
 return root=>{
   const cleanup=[]
   actions.forEach(([ev,fn],i)=>root.querySelectorAll('[data-ev-'+ev+'="'+i+'"]').forEach(el=>el.addEventListener(ev,fn)))
   plots.forEach(([series,labels,opts],idx)=>{
     const host=root.querySelector('[data-chart="'+idx+'"]')
     if(host)cleanup.push(draw(host,series,labels,opts,idx))
   })
   return ()=>cleanup.forEach(f=>f())
 }
}
function draw(host,series,labels,opts,id){
 const h=opts.height||226, unit=opts.unit||'', count=labels.length
 if(!count||!series.length){host.innerHTML='<div class="empty">暂无曲线数据</div>';return ()=>{}}
 const data=series.map((s,i)=>({...s,color:s.color||colors[i%colors.length]}))
 const visible=data.map(()=>true)
 host.innerHTML=`<div class="graph" style="height:${h}px"><svg aria-label="${esc(data.map(s=>s.name).join('、'))} 趋势" role="img"></svg><div class="charttip" hidden></div></div><div class="legend">${data.map((s,i)=>`<button type="button" class="legendKey" aria-pressed="true"><i style="background:${s.color}"></i>${s.name}</button>`).join('')}</div>`
 const svg=host.querySelector('svg'),tip=host.querySelector('.charttip')
 const clamp=(n,a,b)=>Math.max(a,Math.min(b,n))
 let px,py,ix,w
 const format=n=>n>=10000?num(n/10000)+'万':num(n)
 function render(){
   w=svg.clientWidth
   if(w<50)return
   const raw=data.flatMap((s,i)=>visible[i]?s.values.filter(Number.isFinite):[])
   const m=Math.max(1,...raw)
   const step0=Math.pow(10,Math.floor(Math.log10(m/4)))
   const step=[1,1.5,2,2.5,3,4,5,6,7.5,8,10].map(j=>step0*j).find(t=>t*4>=m)||m/4
   const max=step*4,min=Math.min(0,...raw)
   const left=Math.max(30,format(max).length*7+13),right=w-19,base=h-28
   px=i=>count===1?(left+right)/2:left+(right-left)*i/(count-1)
   py=n=>base-(base-13)*(n-min)/(max-min)
   ix=e=>clamp(Math.round((e.clientX-svg.getBoundingClientRect().left-left)/(right-left)*(count-1)),0,count-1)
   let rows=''
   for(let j=0;j<5;j++){
     const v=min+(max-min)*j/4, y=py(v)
     rows+=`<path d="M${left} ${y}H${right}" stroke="var(--line)" stroke-dasharray="${j?'3 4':'0'}"/><text x="${left-9}" y="${y+4}" text-anchor="end">${format(v)}</text>`
   }
   const interval=Math.ceil(count/Math.max(2,Math.floor((right-left)/Math.max(44,String(labels[0]).length*7+12))))
   for(let i=0;i<count;i++)if(i===count-1||i%interval===0&&i<count-interval+1)rows+=`<text x="${px(i)}" y="${h-5}" text-anchor="${i===count-1&&String(labels[i]).length>4?'end':'middle'}">${esc(labels[i])}</text>`
   data.forEach(({values,color},k)=>{
     if(!visible[k])return
     const pts=values.map((v,i)=>Number.isFinite(v)?[px(i),py(v)]:null)
     let d=''
     pts.forEach((pt,j)=>{
       if(!pt)return
       const [x,y]=pt,prev=pts[j-1]
       if(!prev)d+='M'+x+','+y
       else{
         const delta=(x-prev[0])*.32
         d+='C'+(prev[0]+delta)+','+prev[1]+' '+(x-delta)+','+y+' '+x+','+y
       }
     })
     const key='fade'+id+'_'+k
     if(pts.length>1&&pts.every(Boolean))rows+=`<defs><linearGradient id="${key}" x1="0%" x2="0%" y1="0%" y2="100%"><stop stop-color="${color}" stop-opacity="${k===0?.11:.035}"/><stop offset="100%" stop-color="${color}" stop-opacity="0"/></linearGradient></defs><path d="${d} L${right} ${base} H${left} Z" fill="url(#${key})"/>`
     rows+=`<path d="${d}" fill="none" stroke="${color}" stroke-width="2.35" stroke-linejoin="round" stroke-linecap="round"/>`
     pts.forEach((pt,j)=>{if(pt&&(count<9||j===count-1))rows+=`<circle cx="${pt[0]}" cy="${pt[1]}" r="3.4" fill="${color}" stroke="var(--panel)" stroke-width="1.5"/>`})
   })
   svg.innerHTML=rows+'<g class="probe"></g>'
   highlight(opts.selected,false)
 }
 function highlight(j,hover){
   tip.hidden=!hover
   const layer=svg.querySelector('.probe')
   if(!layer)return
   if(j==null||j<0||j>=count){layer.innerHTML='';return}
   const x=px(j)
   let marks=`<path d="M${x} 9 V${h-28}" stroke="var(--muted)" stroke-dasharray="3 3"/>`,txt='<b>'+esc(labels[j])+'</b>'
   data.forEach((s,k)=>{
     if(!visible[k]||!Number.isFinite(s.values[j]))return
     marks+=`<circle cx="${x}" cy="${py(s.values[j])}" r="4.3" stroke="var(--panel)" stroke-width="2" fill="${s.color}"/>`
     txt+=`<div><i style="background:${s.color}"></i>${s.name}<strong>${num(s.values[j])}${esc(unit)}</strong></div>`
   })
   layer.innerHTML=marks
   if(hover){
     tip.innerHTML=txt
     tip.style.left=clamp(x+(x>w/2?-tip.offsetWidth-12:12),0,w-tip.offsetWidth)+'px'
   }
 }
 host.querySelectorAll('.legendKey').forEach((el,i)=>el.onclick=()=>{
   if(visible[i]&&visible.filter(Boolean).length===1)visible.fill(true)
   else visible[i]=!visible[i]
   host.querySelectorAll('.legendKey').forEach((e,k)=>e.setAttribute('aria-pressed',visible[k]))
   render()
 })
 svg.onpointermove=e=>highlight(ix(e),true)
 svg.onpointerleave=()=>highlight(opts.selected,false)
 if(opts.onPoint){svg.classList.add('interactive');svg.onclick=e=>{
    const i=ix(e),y=e.clientY-svg.getBoundingClientRect().top
    const best=data.map(({values},n)=>({n,d:visible[n]&&Number.isFinite(values[i])?Math.abs(py(values[i])-y):Infinity})).sort((a,b)=>a.d-b.d)[0]
    opts.onPoint(i,best.n)
   }}
 const observer=new ResizeObserver(render)
 observer.observe(svg)
 render()
 return ()=>observer.disconnect()
}
