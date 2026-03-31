/**
 * AI 服务层 — 硅基流动优先，失败 fallback 到 Gemini
 */

const app = getApp()

const SYSTEM_PROMPT = '你是一位精通梅花易数的易学大师，擅长根据卦象为人解惑。请用通俗易懂的语言解卦，结合体用关系和五行生克进行分析。回答要有条理，语言温和。'

/** 调用硅基流动 */
function callSiliconFlow(messages, model) {
  const config = app.globalData.aiConfig.siliconFlow
  return new Promise((resolve, reject) => {
    wx.request({
      url: `${config.baseURL}/chat/completions`,
      method: 'POST',
      header: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${config.apiKey}`
      },
      data: {
        model: model || config.model,
        messages: messages.map(m => ({ role: m.role, content: m.content })),
        stream: false
      },
      success(res) {
        if (res.statusCode === 200 && res.data.choices && res.data.choices[0]) {
          resolve(res.data.choices[0].message.content)
        } else {
          reject(new Error(`硅基流动错误 (${res.statusCode})`))
        }
      },
      fail(err) {
        reject(new Error(`网络错误: ${err.errMsg}`))
      }
    })
  })
}

/** 调用 Gemini */
function callGemini(messages, model) {
  const config = app.globalData.aiConfig.gemini
  const modelName = model || config.model

  let systemInstruction = null
  const contents = []

  messages.forEach(msg => {
    if (msg.role === 'system') {
      systemInstruction = { parts: [{ text: msg.content }] }
    } else if (msg.role === 'user') {
      contents.push({ role: 'user', parts: [{ text: msg.content }] })
    } else if (msg.role === 'assistant') {
      contents.push({ role: 'model', parts: [{ text: msg.content }] })
    }
  })

  const body = { contents }
  if (systemInstruction) body.systemInstruction = systemInstruction

  return new Promise((resolve, reject) => {
    wx.request({
      url: `${config.baseURL}/models/${modelName}:generateContent?key=${config.apiKey}`,
      method: 'POST',
      header: { 'Content-Type': 'application/json' },
      data: body,
      success(res) {
        if (res.statusCode === 200 && res.data.candidates && res.data.candidates[0]) {
          const text = res.data.candidates[0].content?.parts?.[0]?.text
          if (text) {
            resolve(text)
          } else {
            reject(new Error('Gemini 返回空响应'))
          }
        } else {
          reject(new Error(`Gemini 错误 (${res.statusCode})`))
        }
      },
      fail(err) {
        reject(new Error(`网络错误: ${err.errMsg}`))
      }
    })
  })
}

/** 带 fallback 的 AI 调用 */
async function sendMessage(messages) {
  try {
    return await callSiliconFlow(messages)
  } catch (e) {
    console.warn('[硅基流动] 失败:', e.message, '尝试 Gemini...')
    try {
      return await callGemini(messages)
    } catch (e2) {
      throw new Error(e2.message || 'AI 服务不可用')
    }
  }
}

/** 构建首次解卦 prompt */
function buildFirstPrompt(result, question) {
  const q = question || '请综合分析此卦'
  const guaInfo = `我用梅花易数起卦，结果如下：
本卦：${result.hexagramName}（上卦${result.upperGua.name}${result.upperGua.nature}，下卦${result.lowerGua.name}${result.lowerGua.nature}）
互卦：${result.mutualName}（上卦${result.mutualUpper.name}${result.mutualUpper.nature}，下卦${result.mutualLower.name}${result.mutualLower.nature}）
变卦：${result.changedName}（上卦${result.changedUpper.name}${result.changedUpper.nature}，下卦${result.changedLower.name}${result.changedLower.nature}）
动爻：第${result.changingPositions.join('、')}爻

我要问的问题是：${q}

请根据梅花易数的体用关系、五行生克、卦象含义，为我详细解卦。`

  return [
    { role: 'system', content: SYSTEM_PROMPT },
    { role: 'user', content: guaInfo }
  ]
}

module.exports = { sendMessage, buildFirstPrompt, SYSTEM_PROMPT }
