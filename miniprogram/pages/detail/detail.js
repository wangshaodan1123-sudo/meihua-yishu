const store = require('../../utils/store')
const { sendMessage, SYSTEM_PROMPT } = require('../../utils/ai')

Page({
  data: {
    record: null,
    tripleGua: [],
    changingText: '',
    followUpText: '',
    aiLoading: false,
    aiError: '',
    chatMessages: [] // 运行时 AI 上下文
  },

  onLoad(options) {
    const records = store.getRecords()
    const record = records.find(r => r.id === options.id)
    if (!record) {
      wx.showToast({ title: '记录不存在', icon: 'error' })
      wx.navigateBack()
      return
    }

    wx.setNavigationBarTitle({ title: record.hexagramName })

    const tripleGua = this.buildTripleGua(record)
    const changingText = record.changingPositions && record.changingPositions.length > 0
      ? `动爻：第 ${record.changingPositions.join('、')} 爻` : ''

    // 重建 AI 上下文
    const chatMessages = [{ role: 'system', content: SYSTEM_PROMPT }]
    if (record.chatHistory) {
      record.chatHistory.forEach(msg => {
        chatMessages.push({ role: msg.role, content: msg.content })
      })
    }

    this.setData({ record, tripleGua, changingText, chatMessages })
  },

  buildTripleGua(r) {
    const brown = '#735940'
    const brownLight = 'rgba(115,89,64,0.7)'
    const gold = '#C7A666'

    function linesFromGua(upper, lower) {
      const all = lower.yaoLines.concat(upper.yaoLines)
      return all.map(l => ({ isYang: l === 1 }))
    }

    return [
      {
        title: '本卦', name: r.hexagramName, color: brown,
        lines: r.yaoTypes
          ? r.yaoTypes.map(y => ({ isYang: y.isYang }))
          : linesFromGua(r.upperGua, r.lowerGua),
        upperSymbol: r.upperGua.symbol, upperName: r.upperGua.name,
        lowerSymbol: r.lowerGua.symbol, lowerName: r.lowerGua.name
      },
      {
        title: '互卦', name: r.mutualName, color: brownLight,
        lines: linesFromGua(r.mutualUpper, r.mutualLower),
        upperSymbol: r.mutualUpper.symbol, upperName: r.mutualUpper.name,
        lowerSymbol: r.mutualLower.symbol, lowerName: r.mutualLower.name
      },
      {
        title: '变卦', name: r.changedName, color: gold,
        lines: linesFromGua(r.changedUpper, r.changedLower),
        upperSymbol: r.changedUpper.symbol, upperName: r.changedUpper.name,
        lowerSymbol: r.changedLower.symbol, lowerName: r.changedLower.name
      }
    ]
  },

  onFollowUpInput(e) {
    this.setData({ followUpText: e.detail.value })
  },

  async doFollowUp() {
    const text = this.data.followUpText.trim()
    if (!text || this.data.aiLoading) return

    this.setData({ aiLoading: true, aiError: '', followUpText: '' })

    const chatMessages = [...this.data.chatMessages, { role: 'user', content: text }]
    const record = { ...this.data.record }
    record.chatHistory = [...(record.chatHistory || []), { role: 'user', content: text }]
    this.setData({ chatMessages, record })

    try {
      const reply = await sendMessage(chatMessages)
      const newMessages = [...chatMessages, { role: 'assistant', content: reply }]
      record.chatHistory = [...record.chatHistory, { role: 'assistant', content: reply }]
      this.setData({ chatMessages: newMessages, record })
      store.updateRecord(record)
    } catch (e) {
      this.setData({ aiError: e.message || 'AI 服务不可用' })
    }

    this.setData({ aiLoading: false })
  }
})
