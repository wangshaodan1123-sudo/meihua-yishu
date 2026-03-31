App({
  globalData: {
    // AI 服务配置
    aiConfig: {
      siliconFlow: {
        apiKey: 'sk-your-siliconflow-key',
        baseURL: 'https://api.siliconflow.cn/v1',
        model: 'Qwen/Qwen2.5-7B-Instruct'
      },
      gemini: {
        apiKey: 'your-gemini-key',
        baseURL: 'https://generativelanguage.googleapis.com/v1beta',
        model: 'gemini-2.0-flash'
      }
    }
  },

  onLaunch() {
    // 初始化默认用户资料
    if (!wx.getStorageSync('userProfile')) {
      wx.setStorageSync('userProfile', {
        nickname: '易学爱好者',
        avatarUrl: ''
      })
    }
    if (!wx.getStorageSync('divinationRecords')) {
      wx.setStorageSync('divinationRecords', [])
    }
  }
})
