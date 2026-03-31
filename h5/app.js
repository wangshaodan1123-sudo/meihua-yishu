// ==================== 八卦模型 ====================
const BAGUA = {
  1: { name:'乾', symbol:'☰', nature:'天', yaoLines:[1,1,1] },
  2: { name:'兑', symbol:'☱', nature:'泽', yaoLines:[1,1,0] },
  3: { name:'离', symbol:'☲', nature:'火', yaoLines:[1,0,1] },
  4: { name:'震', symbol:'☳', nature:'雷', yaoLines:[1,0,0] },
  5: { name:'巽', symbol:'☴', nature:'风', yaoLines:[0,1,1] },
  6: { name:'坎', symbol:'☵', nature:'水', yaoLines:[0,1,0] },
  7: { name:'艮', symbol:'☶', nature:'山', yaoLines:[0,0,1] },
  8: { name:'坤', symbol:'☷', nature:'地', yaoLines:[0,0,0] }
};
const HEX_NAMES = [
  ['乾为天','天泽履','天火同人','天雷无妄','天风姤','天水讼','天山遁','天地否'],
  ['泽天夬','兑为泽','泽火革','泽雷随','泽风大过','泽水困','泽山咸','泽地萃'],
  ['火天大有','火泽睽','离为火','火雷噬嗑','火风鼎','火水未济','火山旅','火地晋'],
  ['雷天大壮','雷泽归妹','雷火丰','震为雷','雷风恒','雷水解','雷山小过','雷地豫'],
  ['风天小畜','风泽中孚','风火家人','风雷益','巽为风','风水涣','风山渐','风地观'],
  ['水天需','水泽节','水火既济','水雷屯','水风井','坎为水','水山蹇','水地比'],
  ['山天大畜','山泽损','山火贲','山雷颐','山风蛊','山水蒙','艮为山','山地剥'],
  ['地天泰','地泽临','地火明夷','地雷复','地风升','地水师','地山谦','坤为地']
];

function gua(raw) { return {...BAGUA[raw], rawValue: raw}; }
function guaFromLines(l) {
  for (let i=1;i<=8;i++) { const g=BAGUA[i]; if(g.yaoLines[0]===l[0]&&g.yaoLines[1]===l[1]&&g.yaoLines[2]===l[2]) return {...g,rawValue:i}; }
  return {...BAGUA[8],rawValue:8};
}
function hexName(u,l) { return HEX_NAMES[u-1][l-1]; }

function buildResult(uSum, lSum) {
  const uR=uSum%8===0?8:uSum%8, lR=lSum%8===0?8:lSum%8;
  const upper=gua(uR), lower=gua(lR);
  const cy=(uSum+lSum)%6===0?6:(uSum+lSum)%6;
  const allLines=lower.yaoLines.concat(upper.yaoLines);
  const yaoTypes=allLines.map((line,i)=>{
    const pos=i+1, isC=pos===cy;
    return { isYang:line===1, isChanging:isC, changedIsYang: isC?(line===1?false:true):(line===1) };
  });
  return fullResult(upper,lower,cy,yaoTypes);
}

function fullResult(upper,lower,cy,yaoTypes) {
  const name=hexName(upper.rawValue,lower.rawValue);
  const lines=yaoTypes.map(y=>y.isYang?1:0);
  const mL=guaFromLines([lines[1],lines[2],lines[3]]), mU=guaFromLines([lines[2],lines[3],lines[4]]);
  const cLines=yaoTypes.map(y=>y.changedIsYang?1:0);
  const cL=guaFromLines(cLines.slice(0,3)), cU=guaFromLines(cLines.slice(3,6));
  const cPos=yaoTypes.map((y,i)=>y.isChanging?i+1:-1).filter(p=>p>0);
  return { upperGua:upper, lowerGua:lower, changingYao:cy, yaoTypes, hexagramName:name,
    mutualUpper:mU, mutualLower:mL, mutualName:hexName(mU.rawValue,mL.rawValue),
    changedUpper:cU, changedLower:cL, changedName:hexName(cU.rawValue,cL.rawValue),
    changingPositions:cPos };
}

// ==================== 存储 ====================
function getRecords() { return JSON.parse(localStorage.getItem('records')||'[]'); }
function saveRecord(r) { r.id=Date.now().toString(36)+Math.random().toString(36).substr(2,6); r.date=Date.now(); r.dateFormatted=fmtDate(r.date); r.chatHistory=r.chatHistory||[]; const rs=getRecords(); rs.unshift(r); localStorage.setItem('records',JSON.stringify(rs)); return r; }
function updateRecord(r) { const rs=getRecords(); const i=rs.findIndex(x=>x.id===r.id); if(i>=0){rs[i]=r;localStorage.setItem('records',JSON.stringify(rs));} }
function deleteRecord(id) { const rs=getRecords().filter(r=>r.id!==id); localStorage.setItem('records',JSON.stringify(rs)); }
function fmtDate(ts) { const d=new Date(ts),p=n=>String(n).padStart(2,'0'); return `${d.getFullYear()}-${p(d.getMonth()+1)}-${p(d.getDate())} ${p(d.getHours())}:${p(d.getMinutes())}`; }
function getProfile() { return JSON.parse(localStorage.getItem('profile')||'{"nickname":"易学爱好者"}'); }
function saveProfile(p) { localStorage.setItem('profile',JSON.stringify(p)); }

// ==================== AI ====================
const AI_CONFIG = {
  siliconFlow: { apiKey:'sk-hxqptnbcontxzohzjwefklshfuyqgfeynhkitubdpnquwfwd', baseURL:'https://api.siliconflow.cn/v1', model:'Qwen/Qwen2.5-7B-Instruct' },
  gemini: { apiKey:'AIzaSyCaPuuG7rXYtMN0BiZHCNMZgVG5pze3BOI', baseURL:'https://generativelanguage.googleapis.com/v1beta', model:'gemini-2.0-flash' }
};
const SYS_PROMPT='你是一位精通梅花易数的易学大师，擅长根据卦象为人解惑。请用通俗易懂的语言解卦，结合体用关系和五行生克进行分析。回答要有条理，语言温和。';

async function aiSend(messages) {
  try { return await callSiliconFlow(messages); }
  catch(e) { console.warn('硅基流动失败:',e.message); return await callGemini(messages); }
}
async function callSiliconFlow(msgs) {
  const c=AI_CONFIG.siliconFlow;
  const res=await fetch(`${c.baseURL}/chat/completions`,{method:'POST',headers:{'Content-Type':'application/json','Authorization':`Bearer ${c.apiKey}`},body:JSON.stringify({model:c.model,messages:msgs.map(m=>({role:m.role,content:m.content})),stream:false})});
  const data=await res.json();
  if(data.choices&&data.choices[0]) return data.choices[0].message.content;
  throw new Error('硅基流动返回异常');
}
async function callGemini(msgs) {
  const c=AI_CONFIG.gemini; let sysInst=null; const contents=[];
  msgs.forEach(m=>{if(m.role==='system')sysInst={parts:[{text:m.content}]};else if(m.role==='user')contents.push({role:'user',parts:[{text:m.content}]});else contents.push({role:'model',parts:[{text:m.content}]});});
  const body={contents}; if(sysInst)body.systemInstruction=sysInst;
  const res=await fetch(`${c.baseURL}/models/${c.model}:generateContent?key=${c.apiKey}`,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body)});
  const data=await res.json();
  if(data.candidates&&data.candidates[0]) return data.candidates[0].content?.parts?.[0]?.text||'';
  throw new Error('Gemini返回异常');
}
