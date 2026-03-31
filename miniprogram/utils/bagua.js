/**
 * 八卦模型 + 起卦算法 + 六十四卦对照表
 */

// 八卦定义
const BAGUA = {
  1: { name: '乾', symbol: '☰', wuXing: '金', nature: '天', yaoLines: [1, 1, 1] },
  2: { name: '兑', symbol: '☱', wuXing: '金', nature: '泽', yaoLines: [1, 1, 0] },
  3: { name: '离', symbol: '☲', wuXing: '火', nature: '火', yaoLines: [1, 0, 1] },
  4: { name: '震', symbol: '☳', wuXing: '木', nature: '雷', yaoLines: [1, 0, 0] },
  5: { name: '巽', symbol: '☴', wuXing: '木', nature: '风', yaoLines: [0, 1, 1] },
  6: { name: '坎', symbol: '☵', wuXing: '水', nature: '水', yaoLines: [0, 1, 0] },
  7: { name: '艮', symbol: '☶', wuXing: '土', nature: '山', yaoLines: [0, 0, 1] },
  8: { name: '坤', symbol: '☷', wuXing: '土', nature: '地', yaoLines: [0, 0, 0] }
}

// 六十四卦名对照表 [上卦][下卦]
const HEXAGRAM_NAMES = [
  ['乾为天', '天泽履', '天火同人', '天雷无妄', '天风姤', '天水讼', '天山遁', '天地否'],
  ['泽天夬', '兑为泽', '泽火革', '泽雷随', '泽风大过', '泽水困', '泽山咸', '泽地萃'],
  ['火天大有', '火泽睽', '离为火', '火雷噬嗑', '火风鼎', '火水未济', '火山旅', '火地晋'],
  ['雷天大壮', '雷泽归妹', '雷火丰', '震为雷', '雷风恒', '雷水解', '雷山小过', '雷地豫'],
  ['风天小畜', '风泽中孚', '风火家人', '风雷益', '巽为风', '风水涣', '风山渐', '风地观'],
  ['水天需', '水泽节', '水火既济', '水雷屯', '水风井', '坎为水', '水山蹇', '水地比'],
  ['山天大畜', '山泽损', '山火贲', '山雷颐', '山风蛊', '山水蒙', '艮为山', '山地剥'],
  ['地天泰', '地泽临', '地火明夷', '地雷复', '地风升', '地水师', '地山谦', '坤为地']
]

/** 余数取卦，0 当 8 */
function guaFromRemainder(r) {
  const val = r === 0 ? 8 : r
  return BAGUA[val]
}

/** 三爻数组还原八卦 */
function guaFromLines(lines) {
  for (let i = 1; i <= 8; i++) {
    const g = BAGUA[i]
    if (g.yaoLines[0] === lines[0] && g.yaoLines[1] === lines[1] && g.yaoLines[2] === lines[2]) {
      return { ...g, rawValue: i }
    }
  }
  return { ...BAGUA[8], rawValue: 8 }
}

/** 查卦名 */
function getHexagramName(upperRaw, lowerRaw) {
  return HEXAGRAM_NAMES[upperRaw - 1][lowerRaw - 1]
}

/** 时间起卦 */
function divineByTime(hour, minute) {
  const upperSum = Math.floor(hour / 10) + (hour % 10)
  const lowerSum = Math.floor(minute / 10) + (minute % 10)
  return buildResult(upperSum, lowerSum)
}

/** 数字起卦（4位数字字符串） */
function divineByNumbers(digits) {
  const nums = digits.split('').map(Number)
  if (nums.length !== 4) return null
  const upperSum = nums[0] + nums[1]
  const lowerSum = nums[2] + nums[3]
  return buildResult(upperSum, lowerSum)
}

/** 硬币起卦（coinResults: 6个元素的数组，每个为 'laoYin'|'shaoYang'|'shaoYin'|'laoYang'） */
function divineByCoin(coinResults) {
  const yaoTypes = coinResults.map(c => ({
    type: c,
    isYang: c === 'shaoYang' || c === 'laoYang',
    isChanging: c === 'laoYin' || c === 'laoYang',
    changedIsYang: c === 'laoYin' ? true : c === 'laoYang' ? false : (c === 'shaoYang')
  }))

  const lines = yaoTypes.map(y => y.isYang ? 1 : 0)
  const lowerGua = guaFromLines(lines.slice(0, 3))
  const upperGua = guaFromLines(lines.slice(3, 6))
  const changingIdx = yaoTypes.findIndex(y => y.isChanging)
  const changingYao = changingIdx >= 0 ? changingIdx + 1 : 1

  return buildFullResult(upperGua, lowerGua, changingYao, yaoTypes)
}

function buildResult(upperSum, lowerSum) {
  const upperRaw = upperSum % 8 === 0 ? 8 : upperSum % 8
  const lowerRaw = lowerSum % 8 === 0 ? 8 : lowerSum % 8
  const upperGua = { ...BAGUA[upperRaw], rawValue: upperRaw }
  const lowerGua = { ...BAGUA[lowerRaw], rawValue: lowerRaw }

  const changingYao = (upperSum + lowerSum) % 6 === 0 ? 6 : (upperSum + lowerSum) % 6

  // 生成六爻
  const allLines = lowerGua.yaoLines.concat(upperGua.yaoLines)
  const yaoTypes = allLines.map((line, i) => {
    const pos = i + 1
    const isChanging = pos === changingYao
    if (isChanging) {
      return {
        type: line === 1 ? 'laoYang' : 'laoYin',
        isYang: line === 1,
        isChanging: true,
        changedIsYang: line === 1 ? false : true
      }
    }
    return {
      type: line === 1 ? 'shaoYang' : 'shaoYin',
      isYang: line === 1,
      isChanging: false,
      changedIsYang: line === 1
    }
  })

  return buildFullResult(upperGua, lowerGua, changingYao, yaoTypes)
}

function buildFullResult(upperGua, lowerGua, changingYao, yaoTypes) {
  const hexagramName = getHexagramName(upperGua.rawValue, lowerGua.rawValue)

  // 互卦
  const lines = yaoTypes.map(y => y.isYang ? 1 : 0)
  const mutualLower = guaFromLines([lines[1], lines[2], lines[3]])
  const mutualUpper = guaFromLines([lines[2], lines[3], lines[4]])
  const mutualName = getHexagramName(mutualUpper.rawValue, mutualLower.rawValue)

  // 变卦
  const changedLines = yaoTypes.map(y => y.changedIsYang ? 1 : 0)
  const changedLower = guaFromLines(changedLines.slice(0, 3))
  const changedUpper = guaFromLines(changedLines.slice(3, 6))
  const changedName = getHexagramName(changedUpper.rawValue, changedLower.rawValue)

  // 动爻位置列表
  const changingPositions = yaoTypes
    .map((y, i) => y.isChanging ? i + 1 : -1)
    .filter(p => p > 0)

  return {
    upperGua, lowerGua, changingYao, yaoTypes,
    hexagramName,
    mutualUpper, mutualLower, mutualName,
    changedUpper, changedLower, changedName,
    changingPositions
  }
}

module.exports = {
  BAGUA, HEXAGRAM_NAMES,
  guaFromRemainder, guaFromLines, getHexagramName,
  divineByTime, divineByNumbers, divineByCoin
}
