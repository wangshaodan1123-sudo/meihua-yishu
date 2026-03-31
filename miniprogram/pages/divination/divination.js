const { divineByTime, divineByNumbers, divineByCoin } = require('../../utils/bagua')
const { sendMessage, buildFirstPrompt } = require('../../utils/ai')
const store = require('../../utils/store')

const COIN_OPTIONS = [
  { type: 'laoYin', name: '全花', emoji: '🌸🌸🌸', isYang: false, isChanging: true },
  { type: 'shaoYang', name: '一花两字', emoji: '🌸📝📝', isYang: true, isChanging: false },
  { type: 'shaoYin', name: '两花一字', emoji: '🌸🌸📝', isYang: false, isChanging: false },
  { type: 'laoYang', name: '全字', emoji: '📝📝📝', isYang: true, isChanging: true }
]

Page({
  data: {
    tabs: [
      { key: 'time', label: '时间起卦' },
      { key: 'number', label: '数字起卦' },
      { key: 'coin', label: '硬币起卦' }
    ],
    selectedTab: 'time',
    // 时间起卦
    useCurrentTime: true,
    currentTimeStr: '',
    customTime: '12:00',
    animating: false,
    // 数字起卦
    inputDigits: '',
    // 硬币起卦
    coinOptions: COIN_OPTIONS,
    coinResults: [],
    currentCoinYao: 0,
    yaoDisplayList: [],
    // 结果
    showResult: false,
    result: null,
    tripleGua: [],
    changingText: '',
    divinationSource: '',
    isSaved: false,
    // AI
    questionText: '',
    showChat: false,
    chatHistory: [],
    chatMessages: [],
    followUpText: '',
    aiLoading: false,
    aiError: ''
  },

  onLoad() {
    this.updateCurrentTime()
    this.buildYaoDisplay()
    this._timer = setInterval(() => this.updateCurrentTime(), 10000)
  },

  onUnload() {
    clearInterval(this._timer)
  },

  updateCurrentTime() {
    const now = new Date()
    const h = String(now.getHours()).padStart(2, '0')
    const m = String(now.getMinutes()).padStart(2, '0')
    this.setData({ currentTimeStr: `${h}:${m}` })
  },

  switchTab(e) {
    this.setData({ selectedTab: e.currentTarget.dataset.tab })
  },

  toggleTimeMode(e) {
    this.setData({ useCurrentTime: e.currentTarget.dataset.mode === 'current' })
    if (e.currentTarget.dataset.mode === 'current') this.updateCurrentTime()
  },

  onTimeChange(e) {
    this.setData({ customTime: e.detail.value })
  },

  onDigitsInput(e) {
    this.setData({ inputDigits: e.detail.value.replace(/\D/g, '').slice(0, 4) })
  },

  // ========== 起卦 ==========

  doTimeDivine() {
    this.setData({ animating: true })
    let h, m
    if (this.data.useCurrentTime) {
      const now = new Date()
      h = now.getHours(); m = now.getMinutes()
      this.updateCurrentTime()
    } else {
      const parts = this.data.customTime.split(':')
      h = parseInt(parts[0]); m = parseInt(parts[1])
    }
    setTimeout(() => {
      const result = divineByTime(h, m)
      const source = `时间起卦：${String(h).padStart(2, '0')}:${String(m).padStart(2, '0')}`
      this.applyResult(result, source, '时间起卦')
      this.setData({ animating: false })
    }, 500)
  },

  doNumberDivine() {
    const result = divineByNumbers(this.data.inputDigits)
    if (!result) return
    this.applyResult(result, `数字起卦：${this.data.inputDigits}`, '数字起卦')
  },

  // 硬币起卦
  buildYaoDisplay() {
    const list = []
    for (let i = 5; i >= 0; i--) {
      const coin = this.data.coinResults[i]
      const opt = coin ? COIN_OPTIONS.find(o => o.type === coin) : null
      list.push({
        pos: i + 1,
        isCurrent: i === this.data.currentCoinYao && this.data.currentCoinYao < 6,
        result: opt
      })
    }
    this.setData({ yaoDisplayList: list })
  },

  selectCoin(e) {
    if (this.data.currentCoinYao >= 6) return
    const type = e.currentTarget.dataset.type
    const results = [...this.data.coinResults, type]
    this.setData({ coinResults: results, currentCoinYao: results.length })
    this.buildYaoDisplay()
  },

  resetCoins() {
    this.setData({ coinResults: [], currentCoinYao: 0 })
    this.buildYaoDisplay()
  },

  doCoinDivine() {
    if (this.data.coinResults.length < 6) return
    const result = divineByCoin(this.data.coinResults)
    this.applyResult(result, '硬币起卦', '硬币起卦')
  },

  // ========== 结果展示 ==========

  applyResult(result, source, type) {
    const brown = '#735940'
    const brownLight = 'rgba(115,89,64,0.7)'
    const gold = '#C7A666'

    const changingSet = new Set(
      result.yaoTypes.map((y, i) => y.isChanging ? i : -1).filter(i => i >= 0)
    )

    function buildLines(yaoTypes, defaultColor, changingIndices) {
      return yaoTypes.map((y, i) => ({
        isYang: y.isYang,
        color: changingIndices.has(i) ? gold : defaultColor
      }))
    }

    function buildLinesFromGua(upper, lower, color) {
      const allLines = lower.yaoLines.concat(upper.yaoLines)
      return allLines.map(l => ({ isYang: l === 1, color }))
    }

    const tripleGua = [
      {
        title: '本卦', name: result.hexagramName, color: brown,
        lines: buildLines(result.yaoTypes, brown, changingSet),
        upperSymbol: result.upperGua.symbol, upperName: result.upperGua.name,
        lowerSymbol: result.lowerGua.symbol, lowerName: result.lowerGua.name
      },
      {
        title: '互卦', name: result.mutualName, color: brownLight,
        lines: buildLinesFromGua(result.mutualUpper, result.mutualLower, brownLight),
        upperSymbol: result.mutualUpper.symbol, upperName: result.mutualUpper.name,
        lowerSymbol: result.mutualLower.symbol, lowerName: result.mutualLower.name
      },
      {
        title: '变卦', name: result.changedName, color: gold,
        lines: buildLinesFromGua(result.changedUpper, result.changedLower, gold),
        upperSymbol: result.changedUpper.symbol, upperName: result.changedUpper.name,
        lowerSymbol: result.changedLower.symbol, lowerName: result.changedLower.name
      }
    ]

    const changingText = result.changingPositions.length > 0
      ? `动爻：第 ${result.changingPositions.join('、')} 爻` : ''

    this.setData({
      showResult: true,
      result,
      tripleGua,
      changingText,
      divinationSource: source,
      divinationType: type,
      isSaved: false,
      questionText: '',
      showChat: false,
      chatHistory: [],
      chatMessages: [],
      followUpText: '',
      aiError: ''
    })
  },

  // ========== 保存 ==========

  toggleSave() {
    if (this.data.isSaved) return
    const r = this.data.result
    const record = {
      type: this.data.divinationType,
      source: this.data.divinationSource,
      hexagramName: r.hexagramName,
      upperGua: r.upperGua,
      lowerGua: r.lowerGua,
      mutualName: r.mutualName,
      mutualUpper: r.mutualUpper,
      mutualLower: r.mutualLower,
      changedName: r.changedName,
      changedUpper: r.changedUpper,
      changedLower: r.changedLower,
      changingPositions: r.changingPositions,
      yaoTypes: r.yaoTypes,
      chatHistory: this.data.chatHistory
    }
    this._savedRecord = store.saveRecord(record)
    this.setData({ isSaved: true })
    wx.showToast({ title: '已保存', icon: 'success' })
  },

  // ========== AI 解卦 ==========

  onQuestionInput(e) { this.setData({ questionText: e.detail.value }) },
  onFollowUpInput(e) { this.setData({ followUpText: e.detail.value }) },

  async doFirstAsk() {
    this.setData({ aiLoading: true, aiError: '' })
    const messages = buildFirstPrompt(this.data.result, this.data.questionText)
    const question = this.data.questionText || '请综合分析此卦'

    this.setData({
      chatMessages: messages,
      chatHistory: [{ role: 'user', content: question }]
    })

    try {
      const reply = await sendMessage(messages)
      const chatMessages = [...this.data.chatMessages, { role: 'assistant', content: reply }]
      const chatHistory = [...this.data.chatHistory, { role: 'assistant', content: reply }]
      this.setData({ chatMessages, chatHistory, showChat: true })
      this.updateSavedChat(chatHistory)
    } catch (e) {
      this.setData({ aiError: e.message || 'AI 服务不可用' })
    }
    this.setData({ aiLoading: false })
  },

  async doFollowUp() {
    const text = this.data.followUpText.trim()
    if (!text || this.data.aiLoading) return

    this.setData({ aiLoading: true, aiError: '', followUpText: '' })
    const chatMessages = [...this.data.chatMessages, { role: 'user', content: text }]
    const chatHistory = [...this.data.chatHistory, { role: 'user', content: text }]
    this.setData({ chatMessages, chatHistory })

    try {
      const reply = await sendMessage(chatMessages)
      const newMessages = [...this.data.chatMessages, { role: 'assistant', content: reply }]
      const newHistory = [...this.data.chatHistory, { role: 'assistant', content: reply }]
      this.setData({ chatMessages: newMessages, chatHistory: newHistory })
      this.updateSavedChat(newHistory)
    } catch (e) {
      this.setData({ aiError: e.message || 'AI 服务不可用' })
    }
    this.setData({ aiLoading: false })
  },

  updateSavedChat(chatHistory) {
    if (this._savedRecord) {
      this._savedRecord.chatHistory = chatHistory
      store.updateRecord(this._savedRecord)
    }
  }
})
