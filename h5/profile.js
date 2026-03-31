// ==================== 我的页面 ====================
let profileFilter='';

function renderProfile() {
  const profile=getProfile();
  const records=getRecords();
  const filtered=profileFilter?records.filter(r=>r.type===profileFilter):records;

  function miniLines(upper,lower,color) {
    const all=lower.yaoLines.concat(upper.yaoLines);
    let h='';
    for(let i=5;i>=0;i--) {
      const isY=all[i]===1;
      h+=`<div class="mini-line-row">${isY
        ?`<div class="mini-yang" style="background:${color}"></div>`
        :`<div class="mini-yin" style="background:${color}"></div><div style="width:3px"></div><div class="mini-yin" style="background:${color}"></div>`
      }</div>`;
    }
    return h;
  }

  function miniLinesFromYao(yaoTypes, color) {
    let h='';
    for(let i=5;i>=0;i--) {
      const isY=yaoTypes[i].isYang;
      h+=`<div class="mini-line-row">${isY
        ?`<div class="mini-yang" style="background:${color}"></div>`
        :`<div class="mini-yin" style="background:${color}"></div><div style="width:3px"></div><div class="mini-yin" style="background:${color}"></div>`
      }</div>`;
    }
    return h;
  }

  const brown='#735940', brownL='rgba(115,89,64,0.7)', gold='#C7A666';
  const filters=['','时间起卦','数字起卦','硬币起卦'];
  const filterLabels=['全部','时间起卦','数字起卦','硬币起卦'];

  let html=`<div class="card profile-card">
    <div class="avatar">👤</div>
    <div class="profile-info"><span class="nickname">${esc(profile.nickname)}</span><span class="record-count">共 ${records.length} 条卦象记录</span></div>
    <span class="edit-btn" onclick="editNickname()">✏️</span>
  </div>`;

  html+=`<div class="card filter-bar">${filters.map((f,i)=>`<button class="filter-btn ${profileFilter===f?'active':''}" onclick="setProfileFilter('${f}')">${filterLabels[i]}</button>`).join('')}</div>`;

  if(filtered.length===0) {
    html+=`<div class="empty"><span class="empty-icon">📭</span><span class="empty-text">暂无记录</span></div>`;
  } else {
    filtered.forEach(r=>{
      const benLines=r.yaoTypes?miniLinesFromYao(r.yaoTypes,brown):miniLines(r.upperGua,r.lowerGua,brown);
      const huLines=miniLines(r.mutualUpper,r.mutualLower,brownL);
      const bianLines=miniLines(r.changedUpper,r.changedLower,gold);

      html+=`<div class="card record-card" onclick="goDetail('${r.id}')">
        <div class="record-header">
          <span class="capsule">${r.type}</span>
          <span class="record-source">${r.source}</span>
          <span class="record-date">${r.dateFormatted}</span>
          <span class="record-delete" onclick="event.stopPropagation();deleteRec('${r.id}')">删除</span>
        </div>
        <div class="mini-triple">
          <div class="mini-gua"><span class="mini-title">本卦</span><span class="mini-name" style="color:${brown}">${r.hexagramName}</span><div class="mini-lines">${benLines}</div><span class="mini-info">${r.upperGua.symbol}${r.lowerGua.symbol}</span></div>
          <div class="mini-gua"><span class="mini-title">互卦</span><span class="mini-name" style="color:${brownL}">${r.mutualName}</span><div class="mini-lines">${huLines}</div><span class="mini-info">${r.mutualUpper.symbol}${r.mutualLower.symbol}</span></div>
          <div class="mini-gua"><span class="mini-title">变卦</span><span class="mini-name" style="color:${gold}">${r.changedName}</span><div class="mini-lines">${bianLines}</div><span class="mini-info">${r.changedUpper.symbol}${r.changedLower.symbol}</span></div>
        </div>
      </div>`;
    });
  }

  document.getElementById('profileContent').innerHTML=html;
}

function setProfileFilter(f) { profileFilter=f; renderProfile(); }
function editNickname() {
  const name=prompt('输入新昵称', getProfile().nickname);
  if(name!==null) { saveProfile({nickname:name.trim()||'易学爱好者'}); renderProfile(); }
}
function deleteRec(id) {
  if(confirm('确认删除这条记录？')) { deleteRecord(id); renderProfile(); }
}

// ==================== 详情页 ====================
let detailRecord=null, detailChatMessages=[], detailChatHistory=[];

function goDetail(id) {
  const records=getRecords();
  detailRecord=records.find(r=>r.id===id);
  if(!detailRecord) return;
  previousPage=currentPage;
  document.querySelectorAll('.page').forEach(p=>p.classList.remove('active'));
  document.getElementById('page-detail').classList.add('active');
  document.querySelectorAll('.tab-bar-item').forEach(t=>t.classList.remove('active'));
  document.getElementById('detailTitle').textContent=detailRecord.hexagramName;

  // 重建 AI 上下文
  detailChatMessages=[{role:'system',content:SYS_PROMPT}];
  detailChatHistory=detailRecord.chatHistory||[];
  detailChatHistory.forEach(m=>detailChatMessages.push({role:m.role,content:m.content}));

  renderDetail();
}

function renderDetail() {
  const r=detailRecord;
  const brown='#735940', brownL='rgba(115,89,64,0.7)', gold='#C7A666';

  function renderLines(upper,lower,color) {
    const all=lower.yaoLines.concat(upper.yaoLines);
    let h='';
    for(let i=5;i>=0;i--) {
      const isY=all[i]===1;
      h+=`<div class="yao-line-row">${isY
        ?`<div class="yang-line" style="background:${color}"></div>`
        :`<div class="yin-half" style="background:${color}"></div><div style="width:4px"></div><div class="yin-half" style="background:${color}"></div>`
      }</div>`;
    }
    return h;
  }

  function renderLinesFromYao(yaoTypes, color) {
    let h='';
    for(let i=5;i>=0;i--) {
      const isY=yaoTypes[i].isYang;
      h+=`<div class="yao-line-row">${isY
        ?`<div class="yang-line" style="background:${color}"></div>`
        :`<div class="yin-half" style="background:${color}"></div><div style="width:4px"></div><div class="yin-half" style="background:${color}"></div>`
      }</div>`;
    }
    return h;
  }

  const benLines=r.yaoTypes?renderLinesFromYao(r.yaoTypes,brown):renderLines(r.upperGua,r.lowerGua,brown);

  let html=`<div class="card" style="display:flex;align-items:center;gap:6px">
    <span class="capsule">${r.type}</span><span style="font-size:12px;color:var(--gray);flex:1">${r.source}</span><span style="font-size:11px;color:var(--gray)">${r.dateFormatted}</span>
  </div>`;

  html+=`<div class="card triple-gua">
    <div class="gua-card"><span class="gua-title">本卦</span><span class="gua-name" style="color:${brown}">${r.hexagramName}</span><div class="yao-lines">${benLines}</div><span class="gua-info">${r.upperGua.symbol}${r.upperGua.name}</span><span class="gua-info">${r.lowerGua.symbol}${r.lowerGua.name}</span></div>
    <div class="gua-card"><span class="gua-title">互卦</span><span class="gua-name" style="color:${brownL}">${r.mutualName}</span><div class="yao-lines">${renderLines(r.mutualUpper,r.mutualLower,brownL)}</div><span class="gua-info">${r.mutualUpper.symbol}${r.mutualUpper.name}</span><span class="gua-info">${r.mutualLower.symbol}${r.mutualLower.name}</span></div>
    <div class="gua-card"><span class="gua-title">变卦</span><span class="gua-name" style="color:${gold}">${r.changedName}</span><div class="yao-lines">${renderLines(r.changedUpper,r.changedLower,gold)}</div><span class="gua-info">${r.changedUpper.symbol}${r.changedUpper.name}</span><span class="gua-info">${r.changedLower.symbol}${r.changedLower.name}</span></div>
  </div>`;

  if(r.changingPositions&&r.changingPositions.length>0) {
    html+=`<div class="card changing-info"><div class="dot"></div><span>动爻：第 ${r.changingPositions.join('、')} 爻</span></div>`;
  }

  // AI 对话
  html+=`<div class="card ai-section"><div style="font-size:14px;font-weight:500;margin-bottom:10px">✨ AI 解卦</div>`;
  if(detailChatHistory.length===0) {
    html+=`<div style="font-size:13px;color:var(--gray);padding:8px 0">暂无 AI 解卦记录</div>`;
  }
  detailChatHistory.forEach(m=>{
    if(m.role==='user') html+=`<div class="chat-msg"><div class="msg-user"><span>${esc(m.content)}</span></div></div>`;
    else html+=`<div class="chat-msg"><div class="msg-ai"><span class="ai-text">${esc(m.content)}</span></div></div>`;
  });
  html+=`<div id="detailAiLoading" style="display:none" class="ai-loading">思考中...</div>`;
  html+=`<div id="detailAiError"></div>`;
  html+=`<div class="followup-row"><input id="detailFollowUp" class="followup-input" placeholder="继续追问..."><button class="followup-btn" onclick="doDetailFollowUp()">↑</button></div>`;
  html+=`</div>`;

  document.getElementById('detailContent').innerHTML=html;
}

async function doDetailFollowUp() {
  const input=document.getElementById('detailFollowUp');
  const text=input?input.value.trim():'';
  if(!text) return;
  detailChatMessages.push({role:'user',content:text});
  detailChatHistory.push({role:'user',content:text});
  renderDetail();
  const loading=document.getElementById('detailAiLoading');
  if(loading)loading.style.display='';
  try {
    const reply=await aiSend(detailChatMessages);
    detailChatMessages.push({role:'assistant',content:reply});
    detailChatHistory.push({role:'assistant',content:reply});
    detailRecord.chatHistory=detailChatHistory;
    updateRecord(detailRecord);
  } catch(e) {
    const err=document.getElementById('detailAiError');
    if(err)err.innerHTML=`<div class="ai-error">❌ ${esc(e.message)}</div>`;
  }
  renderDetail();
}

// ==================== 初始化 ====================
document.addEventListener('DOMContentLoaded', ()=>{
  initDivineTabBar();
  updateCurrentTime();
  setInterval(updateCurrentTime, 10000);
  renderCoinYaoList();
});
