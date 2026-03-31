/**
 * 本地数据存储管理
 */

const RECORDS_KEY = 'divinationRecords'
const PROFILE_KEY = 'userProfile'

/** 生成唯一 ID */
function generateId() {
  return Date.now().toString(36) + Math.random().toString(36).substr(2, 9)
}

/** 格式化日期 */
function formatDate(timestamp) {
  const d = new Date(timestamp)
  const pad = n => String(n).padStart(2, '0')
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}`
}

// ========== 卦象记录 ==========

function getRecords() {
  return wx.getStorageSync(RECORDS_KEY) || []
}

function saveRecord(record) {
  const records = getRecords()
  record.id = generateId()
  record.date = Date.now()
  record.dateFormatted = formatDate(record.date)
  record.chatHistory = record.chatHistory || []
  records.unshift(record)
  wx.setStorageSync(RECORDS_KEY, records)
  return record
}

function updateRecord(record) {
  const records = getRecords()
  const idx = records.findIndex(r => r.id === record.id)
  if (idx >= 0) {
    records[idx] = record
    wx.setStorageSync(RECORDS_KEY, records)
  }
}

function deleteRecord(id) {
  const records = getRecords().filter(r => r.id !== id)
  wx.setStorageSync(RECORDS_KEY, records)
}

function filterRecords(type) {
  const records = getRecords()
  if (!type) return records
  return records.filter(r => r.type === type)
}

// ========== 用户资料 ==========

function getProfile() {
  return wx.getStorageSync(PROFILE_KEY) || { nickname: '易学爱好者', avatarUrl: '' }
}

function updateProfile(profile) {
  wx.setStorageSync(PROFILE_KEY, profile)
}

module.exports = {
  generateId, formatDate,
  getRecords, saveRecord, updateRecord, deleteRecord, filterRecords,
  getProfile, updateProfile
}
