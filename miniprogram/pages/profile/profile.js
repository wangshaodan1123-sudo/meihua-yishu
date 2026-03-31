const store = require('../../utils/store')

Page({
  data: {
    profile: {},
    records: [],
    filteredRecords: [],
    filterType: ''
  },

  onShow() {
    this.loadData()
  },

  loadData() {
    const profile = store.getProfile()
    const records = store.getRecords()
    const enriched = records.map(r => ({
      ...r,
      tripleDisplay: this.buildTripleDisplay(r)
    }))
    this.setData({
      profile,
      records: enriched,
      filteredRecords: this.applyFilter(enriched, this.data.filterType)
    })
  },

  buildTripleDisplay(record) {
    const brown = '#735940'
    const brownLight = 'rgba(115,89,64,0.7)'
    const gold = '#C7A666'

    function linesFromGua(upper, lower) {
      const all = lower.yaoLines.concat(upper.yaoLines)
      return all.map(l => ({ isYang: l === 1 }))
    }

    return [
      {
        title: '本卦', name: record.hexagramName, color: brown,
        lines: record.yaoTypes
          ? record.yaoTypes.map(y => ({ isYang: y.isYang }))
          : linesFromGua(record.upperGua, record.lowerGua),
        upperSymbol: record.upperGua.symbol,
        lowerSymbol: record.lowerGua.symbol
      },
      {
        title: '互卦', name: record.mutualName, color: brownLight,
        lines: linesFromGua(record.mutualUpper, record.mutualLower),
        upperSymbol: record.mutualUpper.symbol,
        lowerSymbol: record.mutualLower.symbol
      },
      {
        title: '变卦', name: record.changedName, color: gold,
        lines: linesFromGua(record.changedUpper, record.changedLower),
        upperSymbol: record.changedUpper.symbol,
        lowerSymbol: record.changedLower.symbol
      }
    ]
  },

  setFilter(e) {
    const type = e.currentTarget.dataset.type
    this.setData({
      filterType: type,
      filteredRecords: this.applyFilter(this.data.records, type)
    })
  },

  applyFilter(records, type) {
    if (!type) return records
    return records.filter(r => r.type === type)
  },

  goDetail(e) {
    const id = e.currentTarget.dataset.id
    wx.navigateTo({ url: `/pages/detail/detail?id=${id}` })
  },

  onLongPress(e) {
    const index = e.currentTarget.dataset.index
    const record = this.data.filteredRecords[index]
    wx.showActionSheet({
      itemList: ['删除'],
      success: (res) => {
        if (res.tapIndex === 0) {
          wx.showModal({
            title: '确认删除',
            content: '删除后无法恢复',
            success: (res) => {
              if (res.confirm) {
                store.deleteRecord(record.id)
                this.loadData()
                wx.showToast({ title: '已删除', icon: 'success' })
              }
            }
          })
        }
      }
    })
  },

  editProfile() {
    wx.showModal({
      title: '修改昵称',
      editable: true,
      placeholderText: '输入新昵称',
      success: (res) => {
        if (res.confirm && res.content) {
          const profile = store.getProfile()
          profile.nickname = res.content.trim() || '易学爱好者'
          store.updateProfile(profile)
          this.setData({ profile })
        }
      }
    })
  }
})
