// ==================== 页面切换 ====================
let currentPage = 'divination';
function switchPage(name) {
  document.querySelectorAll('.page').forEach(p=>p.classList.remove('active'));
  document.getElementById('page-'+name).classList.add('active');
  document.querySelectorAll('.tab-bar-item').forEach((t,i)=>{
    t.classList.toggle('active', (i===0&&name==='divination')||(i===1&&name==='profile'));
  });
  currentPage=name;
  if(name==='profile') renderProfile();
}
function goBack() { switchPage(previousPage||'profile'); }
let previousPage='profile';

// ==================== 起卦Tab切换 ====================
let divineTab='time';
const divineTabs=[{key:'time',label:'时间起卦'},{key:'number',label:'数字起卦'},{key:'coin',label:'硬币起卦'}];

function initDivineTabBar() {
  const bar=document.getElementById('divineTabBar');
  bar.innerHTML=divineTabs.map(t=>`<div class="switcher-item ${t.key===divineTab?'active':''}" onclick="switchDivineTab('${t.key}')">${t.label}</div>`).join('');
}
function switchDivineTab(tab) {
  divineTab=tab;
  initDivineTabBar();
  ['time','number','coin'].forEach(k=>document.getElementById('panel-'+k).style.display=k===tab?'':'none');
}

// ==================== 时间起卦 ====================
let useCurrentTime=true;
function updateCurrentTime() {
  const now=new Date(), h=String(now.getHours()).padStart(2,'0'), m=String(now.getMinutes()).padStart(2,'0');
  document.getElementById('currentTimeText').textContent=`${h}:${m}`;
}
function toggleTimeMode(isCurrent) {
  useCurrentTime=isCurrent;
  document.getElementById('currentTimeView').style.display=isCurrent?'':'none';
  document.getElementById('customTimeView').style.display=isCurrent?'none':'';
  document.querySelectorAll('#panel-time .switcher .switcher-item').forEach((el,i)=>{
    el.classList.toggle('active', (i===0&&isCurrent)||(i===1&&!isCurrent));
  });
  if(isCurrent) updateCurrentTime();
}
function doTimeDivine() {
  let h,m;
  if(useCurrentTime) { const now=new Date(); h=now.getHours(); m=now.getMinutes(); updateCurrentTime(); }
  else { const v=document.getElementById('customTimeInput').value.split(':'); h=parseInt(v[0]); m=parseInt(v[1]); }
  const uS=Math.floor(h/10)+(h%10), lS=Math.floor(m/10)+(m%10);
  const result=buildResult(uS,lS);
  const src=`时间起卦：${String(h).padStart(2,'0')}:${String(m).padStart(2,'0')}`;
  showResult(result, src, '时间起卦');
}

// ==================== 数字起卦 ====================
function onDigitsInput(el) {
  el.value=el.value.replace(/\D/g,'').slice(0,4);
  document.getElementById('numberBtn').disabled=el.value.length!==4;
}
function doNumberDivine() {
  const d=document.getElementById('numberInput').value;
  if(d.length!==4) return;
  const nums=d.split('').map(Number);
  const result=buildResult(nums[0]+nums[1], nums[2]+nums[3]);
  showResult(result, `数字起卦：${d}`, '数字起卦');
}

// ==================== 硬币起卦 ====================
const COIN_OPTS=[
  {type:'laoYin',name:'全花',emoji:'🌸🌸🌸',isYang:false,isChanging:true},
  {type:'shaoYang',name:'一花两字',emoji:'🌸📝📝',isYang:true,isChanging:false},
  {type:'shaoYin',name:'两花一字',emoji:'🌸🌸📝',isYang:false,isChanging:false},
  {type:'laoYang',name:'全字',emoji:'📝📝📝',isYang:true,isChanging:true}
];
let coinResults=[], currentCoinYao=0;

function renderCoinYaoList() {
  let html='';
  for(let i=5;i>=0;i--) {
    const isCur=i===currentCoinYao&&currentCoinYao<6;
    const coin=coinResults[i]?COIN_OPTS.find(o=>o.type===coinResults[i]):null;
    html+=`<div class="yao-row ${isCur?'current':''}"><span class="yao-label">第${i+1}爻</span>`;
    if(coin) {
      html+=`<span>${coin.emoji}</span> <span style="font-size:11px;color:var(--brown-light)">${coin.name}</span> <span style="font-weight:bold;font-family:monospace">${coin.isYang?'—':'- -'}</span>`;
      if(coin.isChanging) html+=` <span class="yao-dong">动</span>`;
    } else if(isCur) html+=`<span style="font-size:12px;color:var(--gold)">← 请选择</span>`;
    else html+=`<span style="font-size:12px;color:rgba(179,171,161,0.4)">等待中</span>`;
    html+=`</div>`;
  }
  document.getElementById('coinYaoList').innerHTML=html;

  const area=document.getElementById('coinOptionsArea');
  if(currentCoinYao<6) {
    area.innerHTML=`<div style="text-align:center;font-size:12px;color:var(--gray);margin-bottom:8px">第 ${currentCoinYao+1} 爻 — 选择结果</div>
    <div class="coin-grid">${COIN_OPTS.map(o=>`<button class="coin-btn" onclick="selectCoin('${o.type}')"><span class="coin-emoji">${o.emoji}</span><span class="coin-name">${o.name}</span></button>`).join('')}</div>`;
  } else area.innerHTML='';
  document.getElementById('coinDivineBtn').disabled=currentCoinYao<6;
}
function selectCoin(type) { if(currentCoinYao>=6)return; coinResults.push(type); currentCoinYao++; renderCoinYaoList(); }
function resetCoins() { coinResults=[]; currentCoinYao=0; renderCoinYaoList(); }
function doCoinDivine() {
  if(coinResults.length<6) return;
  const yaoTypes=coinResults.map(c=>{
    const o=COIN_OPTS.find(x=>x.type===c);
    return {isYang:o.isYang, isChanging:o.isChanging, changedIsYang: c==='laoYin'?true:c==='laoYang'?false:o.isYang};
  });
  const lines=yaoTypes.map(y=>y.isYang?1:0);
  const lower=guaFromLines(lines.slice(0,3)), upper=guaFromLines(lines.slice(3,6));
  const ci=yaoTypes.findIndex(y=>y.isChanging); const cy=ci>=0?ci+1:1;
  const result=fullResult(upper,lower,cy,yaoTypes);
  showResult(result, '硬币起卦', '硬币起卦');
}

// ==================== 卦象结果展示 ====================
let currentResult=null, isSaved=false, savedRecord=null;
let chatMessages=[], chatHistory=[], showChat=false;

function showResult(result, source, type) {
  currentResult=result; isSaved=false; savedRecord=null;
  chatMessages=[]; chatHistory=[]; showChat=false;
  const sec=document.getElementById('resultSection');
  sec.style.display='';
  sec.innerHTML=renderResultHTML(result, source, type);
}

function renderResultHTML(r, source, type) {
  const brown='#735940', brownL='rgba(115,89,64,0.7)', gold='#C7A666';
  const cSet=new Set(r.yaoTypes.map((y,i)=>y.isChanging?i:-1).filter(i=>i>=0));

  function renderLines(yaoTypes, defColor, changingSet) {
    let html='';
    for(let i=5;i>=0;i--) {
      const y=yaoTypes[i], c=changingSet&&changingSet.has(i)?gold:defColor;
      html+=`<div class="yao-line-row">${y.isYang
        ?`<div class="yang-line" style="background:${c}"></div>`
        :`<div class="yin-half" style="background:${c}"></div><div style="width:4px"></div><div class="yin-half" style="background:${c}"></div>`
      }</div>`;
    }
    return html;
  }
  function renderGuaLines(upper, lower, color) {
    const all=lower.yaoLines.concat(upper.yaoLines);
    let html='';
    for(let i=5;i>=0;i--) {
      const isY=all[i]===1;
      html+=`<div class="yao-line-row">${isY
        ?`<div class="yang-line" style="background:${color}"></div>`
        :`<div class="yin-half" style="background:${color}"></div><div style="width:4px"></div><div class="yin-half" style="background:${color}"></div>`
      }</div>`;
    }
    return html;
  }

  const guaCards=[
    {title:'本卦',name:r.hexagramName,color:brown,lines:renderLines(r.yaoTypes,brown,cSet),u:r.upperGua,l:r.lowerGua},
    {title:'互卦',name:r.mutualName,color:brownL,lines:renderGuaLines(r.mutualUpper,r.mutualLower,brownL),u:r.mutualUpper,l:r.mutualLower},
    {title:'变卦',name:r.changedName,color:gold,lines:renderGuaLines(r.changedUpper,r.changedLower,gold),u:r.changedUpper,l:r.changedLower}
  ];

  const changingText=r.changingPositions.length>0?`动爻：第 ${r.changingPositions.join('、')} 爻`:'';

  let html=`<div class="result-header"><span class="source-tag">${source}</span><span class="save-btn" onclick="toggleSave('${source}','${type}')">${isSaved?'🔖':'🏷️'}</span></div>`;
  html+=`<div class="card triple-gua">${guaCards.map(g=>`<div class="gua-card"><span class="gua-title">${g.title}</span><span class="gua-name" style="color:${g.color}">${g.name}</span><div class="yao-lines">${g.lines}</div><span class="gua-info">${g.u.symbol}${g.u.name}</span><span class="gua-info">${g.l.symbol}${g.l.name}</span></div>`).join('')}</div>`;
  if(changingText) html+=`<div class="card changing-info"><div class="dot"></div><span>${changingText}</span></div>`;
  html+=`<div class="card ai-section" id="aiSection">${renderAISection()}</div>`;
  return html;
}

function renderAISection() {
  if(!showChat) {
    return `<div class="ai-input-row"><div class="ai-input-wrap"><span>❓</span><input id="questionInput" placeholder="想问的问题是什么？" style="border:none;outline:none;flex:1;font-size:14px;background:transparent"></div><button class="ai-send-btn" onclick="doFirstAsk()">✨</button></div><div id="aiError"></div>`;
  }
  let html='';
  chatHistory.forEach(m=>{
    if(m.role==='user') html+=`<div class="chat-msg"><div class="msg-user"><span>${esc(m.content)}</span></div></div>`;
    else html+=`<div class="chat-msg"><div class="msg-ai"><div class="ai-label">✨ AI 解卦</div><span class="ai-text">${esc(m.content)}</span></div></div>`;
  });
  html+=`<div id="aiLoading" style="display:none" class="ai-loading">思考中...</div>`;
  html+=`<div id="aiError"></div>`;
  html+=`<div class="followup-row"><input id="followUpInput" class="followup-input" placeholder="继续追问..."><button class="followup-btn" onclick="doFollowUp()">↑</button></div>`;
  return html;
}

function esc(s) { return s.replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/\n/g,'<br>'); }

function toggleSave(source, type) {
  if(isSaved) return;
  const r=currentResult;
  savedRecord=saveRecord({type,source,hexagramName:r.hexagramName,upperGua:r.upperGua,lowerGua:r.lowerGua,
    mutualName:r.mutualName,mutualUpper:r.mutualUpper,mutualLower:r.mutualLower,
    changedName:r.changedName,changedUpper:r.changedUpper,changedLower:r.changedLower,
    changingPositions:r.changingPositions,yaoTypes:r.yaoTypes,chatHistory});
  isSaved=true;
  document.querySelector('.save-btn').textContent='🔖';
}

// ==================== AI 交互 ====================
async function doFirstAsk() {
  const input=document.getElementById('questionInput');
  const q=input?input.value.trim():'';
  const question=q||'请综合分析此卦';
  const r=currentResult;
  const guaInfo=`我用梅花易数起卦，结果如下：\n本卦：${r.hexagramName}（上卦${r.upperGua.name}${r.upperGua.nature}，下卦${r.lowerGua.name}${r.lowerGua.nature}）\n互卦：${r.mutualName}（上卦${r.mutualUpper.name}${r.mutualUpper.nature}，下卦${r.mutualLower.name}${r.mutualLower.nature}）\n变卦：${r.changedName}（上卦${r.changedUpper.name}${r.changedUpper.nature}，下卦${r.changedLower.name}${r.changedLower.nature}）\n动爻：第${r.changingPositions.join('、')}爻\n\n我要问的问题是：${question}\n\n请根据梅花易数的体用关系、五行生克、卦象含义，为我详细解卦。`;
  chatMessages=[{role:'system',content:SYS_PROMPT},{role:'user',content:guaInfo}];
  chatHistory=[{role:'user',content:question}];
  showChat=true;
  refreshAI(); setLoading(true);
  try {
    const reply=await aiSend(chatMessages);
    chatMessages.push({role:'assistant',content:reply});
    chatHistory.push({role:'assistant',content:reply});
    if(savedRecord){savedRecord.chatHistory=chatHistory;updateRecord(savedRecord);}
  } catch(e) { showAIError(e.message); }
  setLoading(false); refreshAI();
}

async function doFollowUp() {
  const input=document.getElementById('followUpInput');
  const text=input?input.value.trim():'';
  if(!text) return;
  chatMessages.push({role:'user',content:text});
  chatHistory.push({role:'user',content:text});
  refreshAI(); setLoading(true); if(input)input.value='';
  try {
    const reply=await aiSend(chatMessages);
    chatMessages.push({role:'assistant',content:reply});
    chatHistory.push({role:'assistant',content:reply});
    if(savedRecord){savedRecord.chatHistory=chatHistory;updateRecord(savedRecord);}
  } catch(e) { showAIError(e.message); }
  setLoading(false); refreshAI();
}

function refreshAI() { document.getElementById('aiSection').innerHTML=renderAISection(); }
function setLoading(v) { const el=document.getElementById('aiLoading'); if(el)el.style.display=v?'':'none'; }
function showAIError(msg) { const el=document.getElementById('aiError'); if(el)el.innerHTML=`<div class="ai-error">❌ ${esc(msg)}</div>`; }
