const $ = id => document.getElementById(id)
const slides = [...document.querySelectorAll('#stage > section')]
const blue='#1656d8', teal='#007e80', purple='#6844c7'
function label(x,y,t,size=24,weight=500,color='#112755',anchor='middle'){
  return `<text x="${x}" y="${y}" text-anchor="${anchor}" font-size="${size}" font-weight="${weight}" style="fill:${color}">${t}</text>`
}
function line(d,color='#6989bc',width=2.5,end=''){
  return `<path d="${d}" fill="none" stroke="${color}" stroke-width="${width}" stroke-linecap="round" stroke-linejoin="round" ${end}/>`
}
function svg(w,h,content,title){
  return `<svg viewBox="0 0 ${w} ${h}" role="img" aria-label="${title}">${content}</svg>`
}
function person(x,y){
  return `<g transform="translate(${x} ${y})"><circle cy="-53" r="20" stroke="${blue}" stroke-width="6" fill="#e1efff"/>${line('M0 -32V17 M-38 -10H38 M-30 60L0 17 30 60',blue,6)}${label(0,100,'Người chơi',25,700)}</g>`
}
const boundary='<rect x="12" y="6" width="1406" height="606" rx="22" fill="#f7fbff" stroke="#95b0d7" stroke-width="2" stroke-dasharray="9 7"/>'
const groups=[['Triệu hồi Unit','Quản lý Collection và Loadout','Chọn màn chơi'],['Đặt, nâng cấp và bán trụ','Chiến đấu','Chơi lại hoặc về sảnh'],['Làm nhiệm vụ và điểm danh','Nhận thưởng','Xem lịch sử trận']]
let use='<rect x="270" y="3" width="1140" height="606" rx="22" stroke="#a2b8d7" stroke-width="2" fill="#ffffffad"/>'+label(302,41,'Deck Defenders',23,700,blue,'start')
groups.forEach((items,i)=>{
  const color=[blue,teal,purple][i]
  use+='<g class="cluster">'
  items.forEach((name,j)=>{
    const y=80+i*183+j*58
    const from=300+(i*3+j-4)*5
    use+=line('M171 '+from+' C365 '+from+' 374 '+y+' 694 '+y,color,2.5)
    use+='<ellipse cx="1030" cy="'+y+'" rx="336" ry="26" fill="white" stroke="'+color+'" stroke-width="2"/>'+label(1030,y+9,name,26,600)
  })
  use+='</g>'
})
$('use').innerHTML=svg(1430,615,use+person(129,310),'Các chức năng của người chơi')
Array.from($('groups').children).forEach((btn,i)=>btn.onclick=()=>{
  mark($('groups'),i)
  $('use').querySelectorAll('.cluster').forEach((g,j)=>{
    g.style.opacity=i && j!==i-1 ? .09 : 1
    g.classList.toggle('lit',j===i-1)
    if(j===i-1&&!matchMedia('(prefers-reduced-motion:reduce)').matches)
      g.querySelectorAll('path').forEach(p=>draw(p,460,0))
  })
})
$('groups').firstElementChild.click()
function draw(p,duration,delay){
  const length=p.getTotalLength()
  p.animate([{strokeDasharray:length+' '+length,strokeDashoffset:length},{strokeDasharray:length+' '+length,strokeDashoffset:0}],{duration,delay,fill:'backwards'})
}
function box(x,y,w,h,name,desc,color=blue,bg='#e5efff'){
  return `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="12" fill="${bg}" stroke="${color}" stroke-width="2"/>`+label(x+w/2,y+40,name,name.length>16?23:28,700,color)+desc.map((t,i)=>label(x+w/2,y+78+32*i,t,21)).join('')
}
const arrow=d=>line(d,'#5979a6',3,'marker-end="url(#tip)"')
let c4='<defs><marker id="tip" markerWidth="8" markerHeight="8" refX="7" refY="4" orient="auto"><path d="M0 0L8 4 0 8Z" fill="#5979a6"/></marker></defs>'
c4+=boundary.replace('x="12"','x="177"').replace('width="1406"','width="875"')+label(207,45,'Deck Defenders  /  Roblox',22,700,blue,'start')
c4+=person(80,270)+arrow('M124 262H202')+box(208,162,300,212,'Roblox Client',['Luau trên thiết bị','Nhận thao tác','Hiển thị HUD và VFX','Gửi yêu cầu'])
c4+=box(648,75,372,370,'Roblox Server',['Xác thực yêu cầu trò chơi'],teal,'#e1f6f5')
;[['GameManager','Quản lý trận và wave'],['TowerServer','Xác thực trụ và sát thương'],['DifficultyController','Tính hệ số HP'],['LobbyService','Quản lý hồ sơ và giao dịch']].forEach(([a,b],i)=>{c4+=label(834,199+i*67,a,23,700,teal)+label(834,225+i*67,b,20)})
c4+=arrow('M508 240H640')+arrow('M648 302H516')+label(578,219,'Yêu cầu',19)+label(578,334,'Kết quả',19)
c4+=label(410,452,'Kênh giao tiếp',22,700,blue)+label(410,486,'RemoteEvent · RemoteFunction',22)
c4+=box(1100,65,310,145,'Telemetry',['Log từng wave','và kết quả trận'],purple,'#f2edff')+arrow('M1020 136H1093')
c4+=box(1100,285,310,144,'Phân tích ngoại tuyến',['Node.js đọc log','và xuất CSV'],purple,'#f2edff')+arrow('M1255 210V277')
c4+=box(648,477,372,111,'ProfileStore',['Thư viện trong server'],teal,'#e1f6f5')+arrow('M834 445V471')+box(1100,477,310,111,'Roblox DataStore',['Chưa xác minh lưu liên phiên'],'#476083','#f2f6fc')+arrow('M1020 530H1093')
$('arch').innerHTML=svg(1430,620,c4+['M508 240H640','M648 302H516','M1020 136H1093','M1255 210V277','M834 445V471','M1020 530H1093'].map(d=>'<circle r="8" stroke="white" stroke-width="2" fill="#5452f4"><animateMotion dur="1.9s" repeatCount="indefinite" path="'+d+'"/></circle>').join(''),'Client và máy chủ Roblox, dữ liệu hồ sơ và luồng phân tích')
let traceTimer
function stopTrace(){
  clearInterval(traceTimer)
  traceTimer=null
  $('traceLine').hidden=true
  $('trace').textContent='▶ Mô phỏng đặt Unit'
  $('arch').querySelectorAll('circle[data-pulse]').forEach(e=>e.removeAttribute('data-pulse'))
  $('arch').classList.remove('tracing')
}
const nodes=[...$('arch').querySelectorAll('svg>rect')].slice(1)
const roles=[1,2,4,4,3,3]
Array.from($('focusArch').children).forEach((btn,i)=>btn.onclick=()=>{
  mark($('focusArch'),i)
  nodes.forEach((n,j)=>n.classList.toggle('lit',i===roles[j]))
})
nodes.forEach((node,i)=>{
  node.onclick=()=>$('focusArch').children[roles[i]].click()
  node.style.cursor='pointer'
})
$('focusArch').firstElementChild.click()
$('focusArch').addEventListener('click',stopTrace)
$('trace').onclick=()=>{
  if(traceTimer){stopTrace();$('focusArch').firstElementChild.click();return}
  const sequence=[
    [1,'Client gửi tên Unit và vị trí qua PlaceUnit.'],
    [2,'TowerServer kiểm tra đội hình, giới hạn đặt, vị trí và Yen.'],
    [2,'Nếu hợp lệ, máy chủ trừ Yen và tạo trụ.'],
    [2,'PlacementResult trả mã yêu cầu và kết quả cho đúng người chơi.'],
    [1,'Client nhận kết quả và cập nhật giao diện.']
  ]
  let n=0
  function frame(){
    if(n===sequence.length){stopTrace();$('focusArch').firstElementChild.click();return}
    const [role,description]=sequence[n]
    mark($('focusArch'),role)
    nodes.forEach((node,j)=>node.classList.toggle('lit',role===roles[j]))
    $('arch').classList.add('tracing')
    $('arch').querySelectorAll('svg>circle').forEach((c,i)=>c.toggleAttribute('data-pulse',n===0&&i===0||n===3&&i===1))
    $('traceLine').hidden=false
    $('traceLine').textContent=(n+1)+' / 5   ·   '+description
    $('trace').textContent='■ Dừng'
    n++
  }
  frame()
  traceTimer=setInterval(frame,2500)
}
function chart(sim){
  const a=sim?[1,1.035,1.093,1.165,1.245,...Array(10).fill(1.25)]:[1,1.035,1.09275,1.1652875,1.2452875]
  const b=sim?[1,.941,.861,...Array(12).fill(.8)]:Array(5).fill(1)
  const x=i=>85+542*i/(a.length-1),y=v=>302-(v-(sim ? .8 : .95))*225/(sim ? .45 : .3)
  let out=''
  ;(sim?[.8,.9,1,1.1,1.2,1.25]:[1,1.05,1.1,1.15,1.2,1.25]).forEach(v=>{
    out+=line(`M85 ${y(v)}H635`,'#cbdaef',1.5)+label(65,y(v)+6,v.toFixed(2).replace('.',','),18,500,'#4a6083','end')
  })
  ;[b,a].forEach((arr,k)=>{
    if(!k)return
    const color=k?teal:blue,offset=100
    out+=line(`M${offset} 25h36`,color,5)+label(offset+49,32,sim?(k?'Hiệu suất cao':'Hiệu suất thấp'):(k?'Hệ số HP khi tạo quái':'Fixed · Act 3'),20,600,color,'start')
    out+=line(arr.map((v,i)=>(i?'L':'M')+x(i)+' '+y(v)).join(' '),color,5)
    arr.forEach((v,i)=>{out+=`<circle cx="${x(i)}" cy="${y(v)}" r="7" tabindex="0" fill="${color}" data-tip="Wave ${i+1} · ${k?'DDA':'Fixed'} ${fmt(v,7)}"/>`})
  })
  a.forEach((v,i)=>{if(!sim||i%2===0)out+=label(x(i),336,'#'+(i+1),19)
    if(!sim&&i>0)out+=label(x(i),y(v)-17,v.toFixed(3).replace('.',','),20,700,teal)})
  return svg(680,355,out,'Hệ số HP áp dụng theo thứ tự wave')
}
const clamp=(v,min,max)=>Math.min(max,Math.max(min,v))
const fmt=(n,d=3)=>Number(n.toFixed(d)).toLocaleString('vi-VN',{maximumFractionDigits:d})
const ranges=[...document.querySelectorAll('.inputs input')]
const profiles=[[40,35,0],[80,80,100*(1-18/35)],[100,100,100]]
let historyHP=[],ema,autoId,printing=false
function numberTo(el,to,d){
  const from=el.currentValue??to,t0=performance.now()
  cancelAnimationFrame(el.frame)
  function tick(t){
    const k=printing||from===to||matchMedia('(prefers-reduced-motion:reduce)').matches?1:clamp((t-t0)/230,0,1)
    el.currentValue=from+(to-from)*k
    el.textContent=d?'× '+fmt(el.currentValue,d):Math.round(el.currentValue)+' HP'
    if(k<1)el.frame=requestAnimationFrame(tick)
  }
  tick(t0)
}
// Same update order as DifficultyController.update. Never write into the game.
function calculate([k,h,p],previous,current){
  const score=.55*k+.30*h+.15*p
  const smooth=previous+.35*(score-previous)
  const error=smooth-.75
  const raw=Math.abs(error)>.05?error*.4:0
  const delta=clamp(raw,-.08,.08)
  return {score,smooth,error,raw,delta,next:clamp(current+delta,.8,1.25)}
}
function estimate(){
  return calculate(ranges.map(r=>r.valueAsNumber/100),ema,historyHP.at(-1))
}
function profilePreview(i){
  mark($('players'),i)
  let m=1,mean=.75
  for(let w=1;w<15;w++){
    const {smooth,next}=calculate(profiles[i].map(v=>v/100),mean,m)
    mean=smooth;m=next
  }
  const fixed=document.querySelector('.duo article')
  fixed.querySelector('em').textContent='× 1,00   ·   100 HP'
  const panel=fixed.nextElementSibling
  panel.dataset.state=['low','flat','high'][i]
  panel.querySelector('.health div').style.width=80*m+'%'
  panel.querySelector('p').textContent=['Quái lọt qua phòng tuyến. DDA giảm HP đến mức sàn.','Hiệu suất gần mục tiêu. DDA giữ nguyên hệ số.','Người chơi liên tục hạ hết quái. DDA tăng HP đến mức trần.'][i]
  const out=panel.querySelector('em'),start=performance.now(),from=out.m??m
  cancelAnimationFrame(out.frame)
  function showValue(t){
    const k=reduced?1:clamp((t-start)/440,0,1)
    out.m=from+(m-from)*k
    out.textContent='× '+out.m.toFixed(2).replace('.',',')+'   ·   '+Math.round(100*out.m)+' HP'
    if(k<1)out.frame=requestAnimationFrame(showValue)
  }
  showValue(start)
}
let explainIndex=0
function explainStep(i){
  const pane=$('mathSteps')
  if(i<0||i>8||historyHP.length===15){
    pane.hidden=true;$('explain').textContent='Giải thích từng bước';return
  }
  stopLab()
  explainIndex=i
  pane.hidden=false
  $('explain').textContent='Xem biểu đồ'
  const {score,smooth,error,raw,delta,next}=estimate(),old=historyHP.at(-1)
  const n=v=>fmt(v,6)
  const [k,h,p]=ranges.map(r=>n(r.valueAsNumber/100))
  const rows=[
    ['Dữ liệu wave '+historyHP.length,'k = '+k+'   ·   h = '+h+'   ·   p = '+p,'Tỷ lệ hạ quái, HP căn cứ và hiệu suất thời gian đều nằm trong [0, 1].'],
    ['Điểm hiệu suất S','S = '+n(score),'0,55 × '+k+' + 0,30 × '+h+' + 0,15 × '+p],
    ['Làm mượt bằng EMA',n(ema)+' → '+n(smooth),n(ema)+' + 0,35 × ('+n(score)+' − '+n(ema)+')'],
    ['So với mục tiêu','Sai lệch = '+n(error),n(smooth)+' − 0,75'],
    ['Vùng giữ nguyên',Math.abs(error)>.05?'Ngoài vùng':'Trong vùng',n(Math.abs(error))+(Math.abs(error)>.05?' > 0,05. Tính bước điều chỉnh.':' ≤ 0,05. Giữ hệ số cũ.')],
    ['Tính mức điều chỉnh','Δ = '+n(raw),raw?'0,40 × ('+n(error)+')':'Sai lệch nằm trong vùng giữ nguyên.'],
    ['Giới hạn mỗi bước',n(raw)+' → '+n(delta),'Giới hạn Δ trong khoảng từ −0,08 đến +0,08.'],
    ['Hệ số mới','× '+n(next),n(old)+' + ('+n(delta)+'), sau đó giới hạn trong [0,80 ; 1,25].'],
    ['HP quái ở wave '+(historyHP.length+1),Math.round(100*next)+' HP','Làm tròn tích của 100 HP và hệ số '+n(next)+'. Số hiển thị đã làm gọn.']
  ]
  const [title,value,body]=rows[i]
  $('calc').innerHTML='<small>Bước '+(i+1)+' / 9</small><h3>'+title+'</h3><strong>'+value+'</strong><p>'+body+'</p>'
  $('backStep').disabled=i===0
  $('nextStep').textContent=i===8?'Hoàn tất':'Tiếp →'
  if(!reduced)$('calc').animate([{transform:'translateX(10px)'},{transform:'none'}],160)
}
$('explain').onclick=()=>explainStep($('mathSteps').hidden?0:-1)
$('nextStep').onclick=()=>explainStep(explainIndex+1)
$('backStep').onclick=()=>explainStep(explainIndex-1)
function renderLab(){
  if(!$('mathSteps').hidden)explainStep(explainIndex)
  $('explain').disabled=historyHP.length===15
  const {score,smooth,next}=estimate()
  const count=historyHP.length
  const applied=historyHP.at(-1)
  const complete=count===15
  const value=complete?applied:next
  const diff=value-(complete?historyHP.at(-2):applied)
  $('trend').textContent=value===1.25?'Chạm trần 1,25':value===.8?'Chạm sàn 0,80':diff>0?'↑ Tăng độ khó':diff<0?'↓ Giảm độ khó':'→ Giữ nguyên'
  $('trend').className=value===1.25||value===.8?'bound':diff<0?'down':''
  ranges.forEach(r=>r.previousElementSibling.textContent=fmt(r.valueAsNumber,1)+'%')
  $('score').textContent='S = '+fmt(score,4)+'   ·   EMA '+(complete?'':'mới ')+ '= '+fmt(complete?ema:smooth,4)
  $('step').disabled=complete||!!autoId
  $('wave').textContent=complete?'Wave 15 · Hoàn tất':'Wave '+count+' → Wave '+(count+1)
  const x=i=>72+46*i,y=v=>248-(v-.8)*428
  let plot=''
  for(const v of [.8,.9,1,1.1,1.2,1.25]){
    plot+=label(55,y(v)+6,fmt(v),18,500,'#42567b','end')+line('M72 '+y(v)+'H716','#d2e1f4',1.5)
  }
  for(let i=0;i<15;i++)plot+=label(x(i),280,i+1,18)
  plot+=line('M72 '+y(1)+'H716',blue,3,'stroke-dasharray="8 7"')
  plot+=line(historyHP.map((v,i)=>(i?'L':'M')+x(i)+' '+y(v)).join(' '),teal,5)
  if(!complete){
    plot+=line('M'+x(count-1)+' '+y(applied)+'L'+x(count)+' '+y(next),teal,4,'stroke-dasharray="5 6"')
    plot+='<circle cx="'+x(count)+'" cy="'+y(next)+'" r="7" fill="white" stroke="'+teal+'" stroke-width="3"/>'
  }
  historyHP.forEach((v,i)=>plot+='<circle cx="'+x(i)+'" cy="'+y(v)+'" r="5" fill="'+teal+'"><title>Wave '+(i+1)+' · '+fmt(v,5)+'</title></circle>')
  $('sim').innerHTML=svg(760,300,plot,'Hệ số HP theo wave. Chấm rỗng là dự báo.')
  Array.from($('hp').children).forEach((el,i)=>{
    const v=i?value:1
    el.querySelector('i').style.width=v*80+'%'
    numberTo(el.querySelector('span'),v,5)
    numberTo(el.querySelector('strong'),Math.round(100*v),0)
  })
  if(!printing && !matchMedia('(prefers-reduced-motion:reduce)').matches && count>1)
    $('sim').querySelector('circle:last-child').animate([{r:'11px'},{r:'5px'}],250)
}
function stopLab(){
  clearInterval(autoId)
  autoId=null
  $('auto').textContent='Chạy 15 wave'
  $('slow').textContent='Chạy chậm'
  $('step').disabled=historyHP.length>=15
}
function resetLab(){
  explainStep(-1)
  $('speed').value='360'
  stopLab()
  historyHP=[1]
  ema=.75
  renderLab()
}
function advance(){
  explainStep(-1)
  if(historyHP.length>=15)return
  const {smooth,next}=estimate()
  ema=smooth
  historyHP.push(next)
  if(historyHP.length===15)stopLab()
  renderLab()
}
function preset(i){
  ranges.forEach((r,j)=>r.value=profiles[i][j])
  mark($('presets'),i)
  resetLab()
}
function mark(parent,i){
  Array.from(parent.children).forEach((b,j)=>b.setAttribute('aria-pressed',i===j))
}
ranges.forEach(r=>r.oninput=()=>{
  mark($('presets'),-1)
  if(historyHP.length===15)resetLab()
  else renderLab()
})
Array.from($('presets').children).forEach((b,i)=>b.onclick=()=>preset(i))
$('step').onclick=advance
$('reset').onclick=resetLab
function runLab(slow){
  explainStep(-1)
  const btn=$(slow?'slow':'auto')
  if(autoId&&btn.textContent==='Tạm dừng'){
    stopLab()
    btn.textContent='Tiếp tục'
    return
  }
  stopLab()
  if(historyHP.length===15){const speed=$('speed').value;resetLab();$('speed').value=speed}
  if(slow)$('speed').value='1450'
  btn.textContent='Tạm dừng'
  $('step').disabled=true
  autoId=setInterval(advance,Number($('speed').value))
}
$('auto').onclick=()=>runLab(false)
$('slow').onclick=()=>runLab(true)
$('speed').onchange=()=>{if(autoId){stopLab();runLab(false)}}
preset(2)

$('observed').innerHTML=chart(false)
const photos=[['lobby','Sảnh chờ, Level và XP'],['summon','Giao diện Summon mới của Deck Defenders'],['collection','Collection và đội hình'],['storm','Chiến đấu và hiệu ứng'],['upgrade','Nâng cấp Unit'],['quest','Nhiệm vụ ngày'],['achievement','Thành tích'],['daily','Thưởng đăng nhập'],['history','Lịch sử trận đấu']]
const captions=['Thanh Level và XP nằm ngay dưới đội hình trong sảnh.','Giao diện Summon mới hiển thị Gems, Pity Legendary và Mythic, cùng lựa chọn ×1 hoặc ×10.','Người chơi chọn tối đa sáu loại Unit để mang vào trận.','Unit tự tấn công khi quái đi vào tầm đánh.','Người chơi xem sát thương, tốc độ và tầm đánh trước khi chi Yen.','Nhiệm vụ ngày hiển thị mục tiêu, tiến độ và phần thưởng.','Thành tích ghi lại các cột mốc người chơi đã đạt.','Người chơi theo dõi phần thưởng đăng nhập theo chu kỳ bảy ngày.','Lịch sử ghi lại kết quả, wave, XP và hệ số độ khó từng trận.']
function swap(img,file){
  img.src=file==='summon'?'assets/summon-ui-live-20261224.png':'assets/'+file+'.jpg'
  if(!reduced)img.animate([{clipPath:'inset(0 48% 0 0 round 26px)',opacity:.3,transform:'scale(1.09) translateX(3%)'},{clipPath:'inset(0)',transform:'scale(1)'}],{duration:480,easing:'ease-out'})
}
function selectPhoto(i){
  mark($('tabs'),i)
  const img=$('scene').querySelector('img')
  swap(img,photos[i][0])
  img.alt=photos[i][1]
  $('detail').textContent=captions[i]
}
const reduced=matchMedia('(prefers-reduced-motion:reduce)').matches
Array.from($('players').children).forEach((b,i)=>b.onclick=()=>profilePreview(i))
profilePreview(2)
$('tabs').innerHTML=['Lobby','Summon','Collection','Combat','Upgrade','Quest','Achievement','Daily Rewards','Match History'].map(t=>'<button>'+t+'</button>').join('')
Array.from($('tabs').children).forEach((b,i)=>b.onclick=()=>selectPhoto(i))
selectPhoto(0)
$('scene').onclick=()=>show('zoom',$('scene').querySelector('img').outerHTML+$('detail').textContent)
const loop=document.querySelector('.loop')
loop.querySelectorAll('button').forEach((b,i)=>b.onclick=()=>{
  mark(loop,2*i)
  const captions=['Dùng Gems để Summon ×1 hoặc ×10. Thanh Pity theo dõi mốc Legendary và Mythic.','Chọn các Unit bổ trợ cho nhau trước khi vào trận.','Chọn màn chơi và độ khó phù hợp với đội hình.','Dùng Yen đặt trụ gần khúc cua để bao quát đường đi.','Cân nhắc giữa nâng cấp trụ cũ và đặt thêm trụ.','Các Unit tự tấn công khi quái vào tầm. Hãy bảo vệ căn cứ.','Xem kết quả và phần thưởng trong lịch sử trận đấu.']
  $('action').textContent=captions[i]
  if(!reduced){
    $('action').animate([{transform:'translateX(25px)',opacity:0},{transform:'none',opacity:1}],350)
    const still=document.querySelector('.still')
    still.querySelector('.leaving')?.remove()
    const old=still.firstElementChild.cloneNode()
    old.className='leaving'
    still.append(old)
    old.animate([{opacity:1},{opacity:0,transform:'scale(1.09) translateX(-6%)'}],{duration:440,easing:'ease-out'}).onfinish=()=>old.remove()
  }
  const img=document.querySelector('.game img')
  const j=[1,2,0,3,4,3,8][i]
  swap(img,i===3?'placement':i===2?'act':photos[j][0])
  img.alt=b.textContent
})
mark(loop,2)
let elapsed=0,startTime=0
function clock(){
  updateNotes()
  const t=elapsed+(startTime?performance.now()-startTime:0)
  $('timer').textContent=(startTime?'Ⅱ ':'▷ ')+stamp(t/1000).padStart(5,'0')
}
$('timer').onclick=()=>{
  if(startTime){elapsed+=performance.now()-startTime;startTime=0}
  else startTime=performance.now()
  clock()
}
setInterval(clock,500)

const film=$('film'),modal=$('modal'),content=$('contents')
const coverVideo=$('opening')
coverVideo.addEventListener('timeupdate',()=>{
  if(coverVideo.currentTime>=9.8)coverVideo.currentTime=6
})
let index=0,objectURL
slides.forEach((s,i)=>s.insertAdjacentHTML('beforeend',`<footer style="--progress:${(i+1)*100/12}%"><span>DECK DEFENDERS</span><span>${String(i+1).padStart(2,'0')} / 12</span></footer>`))
function resize(){
  const fit=Math.min(innerWidth/1600,innerHeight/900)
  document.documentElement.style.cssText=`--fit:${fit};--vh:${fit*900}px;--thumb:${innerWidth*.2/1600}`
}
function telemetryRow(wave){
  const mult=[1,1.035,1.09275,1.1652875,1.2452875,1.25]
  $('telemetry').textContent='Wave '+(wave+1)+'   ·   Áp dụng '+fmt(mult[wave],7)+'   →   '+(wave===4?'Dự kiến nếu tiếp tục ':'Kế tiếp ')+fmt(mult[wave+1],7)
}
telemetryRow(4)
const tip=document.createElement('div')
tip.className='tip'
$('observed').append(tip)
$('observed').querySelectorAll('circle').forEach(dot=>{
  dot.onmouseenter=dot.onfocus=()=>{
    const wave=[...$('observed').querySelectorAll('circle')].indexOf(dot)
    tip.textContent=dot.dataset.tip
    telemetryRow(wave)
    tip.style.left=clamp(100*dot.cx.baseVal.value/680,24,76)+'%'
    tip.style.top=100*dot.cy.baseVal.value/355+'%'
    tip.hidden=false
  }
  dot.onmouseleave=dot.onblur=()=>tip.hidden=true
})
tip.hidden=true
const reveal=['.intro span,.intro em,.intro p,.author','blockquote,.duo article','.facts div,.loop button','#use .cluster','#arch rect,.diagram g','.inputs,.projection','#tabs button,#detail','.theater,.player','.bench tr,.take','.comparison .fixed,.callout','.road article','.closing h3,.closing p,.closing a,.thanks']
function animateSlide(slide,direction){
  if(reduced)return
  if(index===2||index===9||index===5){
    const focus=slide.querySelector(['.still','.fixed','.projection'][[2,9,5].indexOf(index)])
    focus.animate([{clipPath:'inset(0 0 85% 0 round 18px)'},{clipPath:'inset(0 round 18px)'}],{duration:490,easing:'ease-out'})
  }
  if(index===9){
    telemetryRow(4)
    slide.querySelectorAll('#observed circle').forEach((dot,i)=>dot.animate([{opacity:0},{opacity:1}],{duration:165,delay:180+(i%5)*210,fill:'backwards'}))
  }
  const timing={duration:540,easing:'cubic-bezier(.2,.74,.23,1)'}
  if(!document.startViewTransition)slide.animate([{clipPath:'inset(0 '+(direction>0?'55% 0 0':'0 0 55%')+' round 70px)'},{clipPath:'inset(0 round 0px)'}],timing)
  slide.querySelectorAll(reveal[index]).forEach((el,i)=>el.animate([{opacity:0,transform:'translateY(24px)'},{opacity:1,transform:'translateY(0)'}],{...timing,duration:420,delay:i*(index===11?87:index===10?135:44),fill:'backwards'}))
  slide.querySelectorAll('#use path,#observed path').forEach((path,i)=>{
    if(index===9 && path.getAttribute('stroke-width')==='5'&&path.getTotalLength()>100){draw(path,840,180);return}
    const len=path.getTotalLength()
    path.animate([{strokeDasharray:len+' '+len,strokeDashoffset:len},{strokeDasharray:len+' '+len,strokeDashoffset:0}],{...timing,delay:i*22,fill:'backwards'})
  })
  if(index===8){
    const start=performance.now()
    function count(t){
      const k=clamp((t-start)/750,0,1)
      $('percent').textContent=fmt(k*22.5,1)+'%'
      $('passed').textContent=Math.round(k*11)
      if(k<1)requestAnimationFrame(count)
    }
    requestAnimationFrame(count)
  }
}
let navigation=0,transition
function go(i){
  if(index===4)stopTrace()
  $('light').hidden=true
  transition?.skipTransition()
  transition=null
  const old=index
  stopLab()
  tip.hidden=true
  index=Math.max(0,Math.min(11,i))
  if(index!==7)film.pause()
  if(index!==5)explainStep(-1)
  const opening=$('opening')
  if(index===0&&!reduced&&$('black').hidden)opening.play().then(()=>opening.hidden=false).catch(()=>{if(index===0)opening.hidden=true})
  else opening.pause()
  const request=++navigation
  const change=()=>{
    if(request!==navigation)return
    slides.forEach(s=>s.getAnimations({subtree:true}).filter(a=>a instanceof Animation && !(a instanceof CSSAnimation) && !(a instanceof CSSTransition)).forEach(a=>a.cancel()))
    slides.forEach((s,j)=>{s.classList.toggle('active',j===index);s.inert=j!==index})
    animateSlide(slides[index],index>=old?1:-1)
  }
  document.documentElement.classList.toggle('backwards',index<old)
  if(document.startViewTransition&&!reduced&&old!==index){
    const current=document.startViewTransition(change)
    transition=current
    const timeout=setTimeout(()=>{if(transition===current)current.skipTransition()},790)
    current.ready.catch(()=>{
      if(transition===current && !slides[index].classList.contains("active"))change()
    })
    current.finished.finally(()=>{
      clearTimeout(timeout)
      if(transition===current)transition=null
    })
  }
  else change()
  $('prev').disabled=index===0
  $('next').disabled=index===11
  updateNotes()
  const arch=$('arch').querySelector('svg')
  if(index===4&&!reduced)arch.unpauseAnimations()
  else arch.pauseAnimations()
  history.replaceState(null,'','#'+(index+1))
}
function show(type,html){
  content.className=type
  content.innerHTML=html
  modal.showModal()
}
function overview(){
  show('grid','')
  slides.forEach((s,i)=>{
    const b=document.createElement('button'),copy=s.cloneNode(true)
    b.className='thumb'
    b.setAttribute('aria-label','Slide '+(i+1))
    copy.inert=true
    copy.querySelector('video')?.remove()
    b.append(copy)
    b.onclick=()=>{modal.close();go(i)}
    content.append(b)
  })
}
let presenter=null
const schedule=slides.map(s=>Number(s.querySelector('aside').dataset.time))
function updateNotes(){
  if(!presenter||presenter.closed)return
  const d=presenter.document,by=id=>d.getElementById(id)
  const title=s=>s.querySelector('h2')?.textContent||'Deck Defenders'
  if(d.body.dataset.slide!==String(index)){
    d.body.dataset.slide=index
    const a=slides[index].querySelector('aside')
    by('title').textContent=(index+1)+' / 12   ·   '+title(slides[index])
    by('script').textContent=a.textContent
    by('source').textContent=a.dataset.src
    by('nextTitle').textContent=index===11?'Kết thúc':'Tiếp theo  ·  '+title(slides[index+1])
  }
  const seconds=(elapsed+(startTime?performance.now()-startTime:0))/1000
  const target=schedule.slice(0,index+1).reduce((a,b)=>a+b,0)
  const late=seconds>target
  by('progress').value=seconds
  by('elapsed').textContent=stamp(seconds)+' / 7:00'
  by('budget').textContent=(late?'Quá giờ ':'Còn ')+stamp(Math.abs(target-seconds))+'  ·  Mốc chuyển trang '+stamp(target)
  by('budget').className=late?'late':''
  by('timeButton').textContent=startTime?'Tạm dừng':'Chạy đồng hồ'
}
function notes(){
  if(presenter&&!presenter.closed){presenter.focus();return}
  presenter=window.open('','_blank','popup,width=920,height=740')
  if(!presenter){$('notes').textContent='Cho phép cửa sổ bật lên';return}
  const d=presenter.document
  d.title='Deck Defenders · Người trình bày'
  d.documentElement.lang='vi'
  d.body.innerHTML=`<style>body{font:20px/1.5 system-ui;background:#07152c;color:white;margin:4%}header,div{display:flex;gap:12px;align-items:center;justify-content:space-between;flex-wrap:wrap}progress{accent-color:cyan;width:100%}#elapsed{font-size:30px}#budget,#nextTitle{color:#7df7ee}#budget.late{color:#ffae67;font-weight:bold}#script{font-size:clamp(19px,2.5vw,32px)}small{color:#adbfdb}button{background:#24487c;border:none;border-radius:6px;color:white;padding:12px;font:inherit;cursor:pointer}</style>
  <header><b id="elapsed"></b><span id="budget"></span></header><progress id="progress" max="420"></progress>
  <div><button id="back">←</button><button id="timeButton"></button><button id="resetTime">Đặt lại</button><button id="blank">Màn đen</button><button id="forward">→</button></div>
  <h2 id="title"></h2><p id="script"></p><h3 id="nextTitle"></h3><small id="source"></small><hr><small>← → chuyển trang · B màn đen · R đặt lại giờ · 1–9 và 0 đến trang 1–10 · F toàn màn hình, M mục lục và S đèn trỏ trên màn chiếu.</small>`
  d.getElementById('back').onclick=()=>go(index-1)
  d.getElementById('forward').onclick=()=>go(index+1)
  d.getElementById('timeButton').onclick=()=>$('timer').click()
  d.getElementById('resetTime').onclick=resetTime
  d.getElementById('blank').onclick=blankScreen
  presenter.addEventListener('keydown',e=>{
    if(['ArrowLeft','ArrowRight','Home','End','b','B','r','R'].includes(e.key)||/^\d$/.test(e.key)){
      e.preventDefault()
      window.dispatchEvent(new KeyboardEvent('keydown',{key:e.key}))
    }
  })
  updateNotes()
}
function resetTime(){elapsed=0;startTime=0;clock()}
function blankScreen(){
  $('black').hidden=!$('black').hidden
  if(!$('black').hidden){film.pause();$('opening').pause();stopLab()}
  else if(index===0&&!reduced)$('opening').play().catch(()=>{})
}
$('spot').onclick=()=>$('light').hidden=!$('light').hidden
document.addEventListener('pointermove',e=>{
  if(!$('light').hidden)$('light').style.background='radial-gradient(circle at '+e.clientX+'px '+e.clientY+'px, transparent 7vw, #000814a6 19vw)'
})
function fullscreen(el){
  if(document.fullscreenElement===el)document.exitFullscreen()
  else el.requestFullscreen().catch(()=>{})
}
$('next').onclick=()=>go(index+1)
$('prev').onclick=()=>go(index-1)
$('overview').onclick=overview
$('notes').onclick=notes
$('full').onclick=()=>fullscreen(document.documentElement)
$('print').onclick=()=>{film.pause();window.print()}
document.querySelector('.close').onclick=()=>modal.close()
modal.onclick=e=>{if(e.target===modal)modal.close()}
modal.onclose=()=>content.replaceChildren()

$('play').onclick=$('bigPlay').onclick=()=>film.play().catch(e=>{if(e.name!=='AbortError')fallback()})
$('pause').onclick=()=>film.pause()
const clipStart=()=>Number(film.src.match(/#t=(\d+)$/)?.[1]||0)
$('restart').onclick=()=>{film.currentTime=clipStart();$('play').click()}
film.onclick=()=>film.paused?$('play').click():film.pause()
film.onseeking=()=>{if(film.currentTime<clipStart()) film.currentTime=clipStart()}
film.onplay=()=>$('bigPlay').hidden=true
film.onpause=()=>$('bigPlay').hidden=false
$('fullVideo').onclick=()=>{film.controls=true;fullscreen(film)}
document.onfullscreenchange=()=>{film.controls=document.fullscreenElement===film}
const stamp=t=>Math.floor(t/60)+':'+String(Math.floor(t%60)).padStart(2,'0')
film.onloadedmetadata=film.ontimeupdate=()=>{
  if(!Number.isFinite(film.duration))return
  $('seek').min=clipStart()
  $('seek').max=film.duration
  $('seek').value=film.currentTime
  $('time').textContent=stamp(Math.max(0,film.currentTime-clipStart()))+' / '+stamp(Math.round(film.duration-clipStart()))
}
$('seek').oninput=e=>film.currentTime=+e.target.value
const clips={
  mythic:['assets/cosmic-mythic-live-20261224.mp4','assets/summon-flight-live-20261224.png'],
  secret:['assets/cosmic-secret-live-20261224.mp4','assets/summon-secret-live-20261224.png'],
  gameplay:['assets/demo.mp4#t=4','assets/placement.jpg']
}
$('clip').onchange=e=>{
  const [src,poster]=clips[e.target.value]
  film.pause()
  if(objectURL){URL.revokeObjectURL(objectURL);objectURL=null}
  film.hidden=false
  film.poster=poster
  $('printPoster').src=poster
  $('bigPlay').hidden=false
  film.src=src
}
$('file').onchange=e=>{
  const file=e.target.files[0]
  if(!file)return
  if(objectURL)URL.revokeObjectURL(objectURL)
  objectURL=URL.createObjectURL(file)
  film.hidden=false
  film.src=objectURL
  $('play').click()
}
addEventListener('keydown',e=>{
  if(e.altKey||e.metaKey||e.ctrlKey||document.fullscreenElement===film)return
  if(modal.open){if(e.key==='Escape')modal.close();return}
  const key=e.key.toLowerCase()
  if(key==='r'){resetTime();return}
  if(key==='b'){blankScreen();return}
  if(key==='s'){$('spot').click();return}
  if(/^\d$/.test(key)){go((Number(key)||10)-1);return}
  if(e.target.tagName==='SELECT' && !['f','m','n'].includes(key))return
  if(key==='escape'&&document.fullscreenElement){document.exitFullscreen();return}
  if(e.target.type==='range'&&['arrowleft','arrowright','arrowup','arrowdown'].includes(key))return
  const commands={arrowleft:()=>go(index-1),arrowright:()=>go(index+1),' ':()=>go(index+1),home:()=>go(0),end:()=>go(11),f:()=>$('full').click(),n:notes,m:overview}
  if(commands[key]){e.preventDefault();commands[key]()}
})
addEventListener('resize',resize)
resize()
$('stage').onpointermove=e=>{
  if(reduced || index!==0)return
  const x=e.clientX/innerWidth-.5,y=e.clientY/innerHeight-.5
  document.querySelector('.coverArt img').style.translate=x*24+'px '+y*20+'px'
  document.querySelector('.intro').style.translate=-x*9+'px '+(-y*8)+'px'
}
go((parseInt(location.hash.slice(1))||1)-1)




let priorLab
addEventListener('beforeprint',()=>{
  printing=true
  explainStep(-1)
  priorLab={historyHP,ema}
  stopLab()
  historyHP=[1]
  ema=.75
  while(historyHP.length<15)advance()
})
addEventListener('afterprint',()=>{
  printing=false
  if(!priorLab)return
  historyHP=priorLab.historyHP
  ema=priorLab.ema
  priorLab=null
  renderLab()
})

$('opening').addEventListener('timeupdate',function(){
  this.style.opacity=this.duration-this.currentTime<.65||this.currentTime<.12?'0':'1'
})
function fallback(){
  film.hidden=true
  $('bigPlay').hidden=true
  $('time').textContent='Chọn MP4 khác'
}
film.addEventListener('error',fallback)
if(film.error)fallback()
let hideControls
function revealControls(){
  document.body.classList.remove('quiet')
  clearTimeout(hideControls)
  if(document.fullscreenElement===document.documentElement)
    hideControls=setTimeout(()=>document.body.classList.add('quiet'),1900)
}
document.addEventListener('fullscreenchange',revealControls)
document.addEventListener('pointermove',revealControls)
document.addEventListener('focusin',revealControls)
