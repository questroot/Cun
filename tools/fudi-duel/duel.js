// Offline snapshot of the Fudi equipment and combat rules. No Godot or save access.
const slots = ['weapon', 'top', 'legs', 'boots', 'necklace', 'ring']
const slotNames = ['武器', '上衣', '护腿', '战靴', '项链', '戒指']
const series = {
  s1: ['追归', '移速 +20', '全招式冷却缩短 15%', '命中回复 4 生命，间隔 1 秒'],
  s2: ['烽炉', '伤害 +6', '灼烧每秒 6 点，持续 3 秒', '震荡伤害 +12、半径 +50，回旋斩伤害 +8'],
  s3: ['镜潮', '防御 +3', '防御结算后再减伤 20%', '每 8 秒补充 18 护盾'],
  s4: ['覆潮', '防御 +4', '全招式冷却缩短 12%', '灵弹、穿云箭与引雷诀伤害 +10'],
  s5: ['蚀月', '移速 +18', '伤害 +6', '斩击、震荡与回旋斩伤害 +10']
}
const weapons = {
  'w01-ashen-echo': ['灰烬回响', 12, 2, 0, '斩击或回旋斩命中 0.35 秒后追加 10 点火伤并点燃，共享 2 秒冷却。'],
  'w02-ruinsplitter': ['裂墟重刃', 18, 0, 0, '命中前生命不高于 35% 时，直伤提高 60%，击杀回复 8 法力。'],
  'w03-prism-saber': ['棱光长刀', 14, 0, 10, '灵弹和穿云箭分三路，穿云箭两侧箭的基础伤害减半。引雷诀留阵 4 秒，每秒造成 12 点伤害。'],
  'w05-bone-halberd': ['骨枝长戟', 15, 1, 0, '斩击范围 +70，回旋斩半径 +36，命中后减速 35%，持续 2 秒。'],
  'w06-falling-crag': ['坠岩重锤', 20, 0, 0, '震荡追加 18 点伤害，引雷诀落点追加 14 点伤害，均延迟 0.45 秒。']
}
const items = {...weapons}
const armor = [[0,3,0], [0,2,0], [0,0,15], [3,0,0], [2,0,0]]
const armorNames = {
  s1: ['上衣','长裤','战靴','项链','戒指'],
  s2: ['胸甲','护腿','战靴','项链','戒指'],
  s3: ['长衣','长裤','战靴','项链','戒指'],
  s4: ['鳞甲','裙甲','履','珠链','玉戒'],
  s5: ['狼裘','腿铠','靴','牙链','银戒']
}
for (const [id, [name]] of Object.entries(series)) {
  armor.forEach(([atk, def, spd], i) => {
    const slot = slots[i + 1]
    items[id+'-'+slot] = [name + armorNames[id][i], atk + (id === 's2' || id === 's5'),
      def + (id === 's3' || id === 's4'), spd + (id === 's1' ? 3 : 0)]
  })
}
// Cooldown and windup are in milliseconds.
const skills = {
  j: ['斩击',26,320,0,0], k: ['灵弹',20,850,8,0], l: ['震荡',42,3500,16,0],
  u: ['回旋斩',32,1800,10,0], i: ['穿云箭',36,2400,12,120], o: ['引雷诀',56,5000,24,240],
  p: ['万影化龙',108,8000,32,1160]
}
const slashBases = [26,29,39]
const bosses = {
  H01: ['残旗剑士',2900,18], H02: ['荆冠鹿骑',1900,16], H03: ['沉潜重装',2200,20],
  H04: ['灰翼审判者',3400,22], H05: ['霜典记录者',3150,18], H06: ['锈钟守望者',2050,20],
  H07: ['覆潮渊君',4350,20], H08: ['蚀月狩主',4000,19]
}
function outfit(set, weapon) {
  return slots.map((slot,i) => ({id: i === 0 ? weapon : set ? set+'-'+slot : '', mutated:false, level:0}))
}
function stats(item) {
  if (!item.id) return [0,0,0]
  return items[item.id].slice(1,4).map(base => {
    const value = item.mutated ? Math.ceil(base * 1.3) : base
    return value + Math.ceil(value / 10) * item.level
  })
}
function equip(gear) {
  const counts = {s1:0,s2:0,s3:0,s4:0,s5:0}
  let attack = 0, defense = 0, speed = 0
  for (const item of gear) {
    const [a,d,s] = stats(item)
    attack += a
    defense += d
    speed += s
    const set = item.id.slice(0,2)
    if (set in counts) counts[set]++
  }
  if (counts.s1 >= 2) speed += 20
  if (counts.s2 >= 2) attack += 6
  if (counts.s3 >= 2) defense += 3
  if (counts.s4 >= 2) defense += 4
  if (counts.s5 >= 2) speed += 18
  if (counts.s5 >= 4) attack += 6
  return {counts, attack, defense, speed, weapon: gear[0].id.slice(0,3)}
}
function incoming(build, raw) {
  let hit = Math.max(1,Math.ceil(raw * Math.max(0.3, 40/(build.defense+40))))
  if (build.counts.s3 >= 4) hit = Math.ceil(hit * 0.8)
  return hit
}
function direct(build, key, low, base = skills[key][1]) {
  let hit = base + build.attack
  if (key === 'l' && build.counts.s2 === 5) hit += 12
  if (key === 'u' && build.counts.s2 === 5) hit += 8
  if (build.counts.s4 === 5 && ['k','i','o'].includes(key)) hit += 10
  if (build.counts.s5 === 5 && ['j','l','u'].includes(key)) hit += 10
  if (low && build.weapon === 'w02') hit = Math.ceil(hit*1.6)
  if (build.ruins && (key === 'k' || key === 'i')) hit = Math.ceil(hit*1.12)
  if (build.stagger) hit = Math.ceil(hit*1.5*(build.quarry ? 1.15 : 1))
  return hit
}
function cooldown(build, key) {
  if (build.counts.s4 >= 4) return skills[key][2] * 0.88
  return skills[key][2] * (build.counts.s1 >= 4 ? 0.85 : 1)
}

// Optional hypothetical affixes stay outside the game's rules.
const traits = [['攻击','点',1],['暴击率','%',2],['暴击伤害','%',10],['出招速度','%',2],['护甲穿透','%',5]]
function forecast(build, key, trial, armorValue) {
  const [power,crit,bonus,haste,pierce] = trial
  const virtual = {...build, attack:build.attack+power}
  const scale = (1 + crit * 0.02 * (0.5 + bonus / 10)) * 40 / (40 + armorValue * (1 - pierce * 0.05))
  const bases = key === 'j' ? slashBases : [skills[key][1]]
  return {
    strikes:bases.map(base => ({
      normal:direct(virtual,key,false,base)*scale,
      execute:direct(virtual,key,true,base)*scale
    })),
    sideArrow:direct(virtual,'i',false,Math.ceil(skills.i[1]/2))*scale,
    delay:cooldown(build,key) / (1 + haste * 0.02)
  }
}

// A timed practice target keeps its initial health ratio. For a boss, reevaluate
// the execution threshold before each hit and stop at the first lethal event.
function simulate(build, settings, trial, bossFight) {
  const {key, boss, percent, seconds, bolts, armorValue} = settings
  const [ ,baseHP,raw] = bosses[boss]
  const maxHP = settings.hardMode ? Math.ceil(baseHP * 1.25) : baseHP
  const [, , ,cost,windup] = skills[key]
  const opening = forecast(build,key,trial,armorValue)
  const regular = build.stagger ? forecast({...build,stagger:false},key,trial,armorValue) : opening
  const {delay} = opening
  const manaRate = build.ruins ? 6.5 : 4
  const fire = damage => build.kilnwood ? Math.ceil(damage*1.2) : damage
  const shots = (key === 'k' || key === 'i') && build.weapon === 'w03' ? bolts : 1
  const threshold = maxHP * 35 / 100
  const hp = Math.ceil(maxHP * percent / 100)
  const stop = bossFight ? Infinity : seconds * 1000
  const hits = []
  const parts = {direct:0, burn:0, extra:0, whirl:0, flare:0, storm:0}
  let casts = 0, total = 0, first = 0
  let now = 0, mana = 100, ready = 0, release = Infinity
  let extra = Infinity, echoReady = 0, burn = Infinity, burnUntil = -1
  let flare = Infinity, whirlReady = 0
  const lightning = []
  const health = () => hp - (bossFight ? total : 0)
  function ignite(time) {
    if (time >= burnUntil) burn = time+1000
    burnUntil = time+3000
  }
  function land(time, kind, amount) {
    parts[kind] += amount
    total += amount
    hits.push({time, total})
  }
  while (health() > 0) {
    // Pay at cast start. A burn tick can bring the next affordable cast forward.
    const manaReady = now + Math.max(0, cost-mana) * 1000 / manaRate
    const nextCast = Math.max(ready, manaReady)
    // Round only the event, so consecutive fractional cooldowns don't drift.
    const start = release === Infinity ? Math.round(nextCast*1000)/1000 : Infinity
    const tick = burn <= burnUntil ? burn : Infinity
    const time = Math.min(start, release, extra, tick, flare, lightning[0] ?? Infinity)
    if (time >= stop) break
    mana = Math.min(100, mana + (time-now)*manaRate/1000)
    now = time
    if (time === extra) {
      land(time, 'extra', build.weapon === 'w01' ? fire(10) : key === 'o' ? 14 : 18)
      if (build.weapon === 'w01') ignite(time)
      extra = Infinity
    } else if (time === flare) {
      land(time,'flare',fire(12))
      flare = Infinity
    } else if (time === lightning[0]) {
      land(time,'storm',12)
      lightning.shift()
    } else if (time === tick) {
      land(time,'burn',fire(6))
      burn += 1000
      if (build.kilnwood) mana = Math.min(100, mana+2)
    } else if (time === start) {
      mana -= cost * (build.ruins && mana === 100 ? 0.6 : 1)
      ready = nextCast+delay
      release = time+windup
    } else {
      release = Infinity
      casts++
      const {strikes,sideArrow} = time < 3000 ? opening : regular
      const hit = strikes[(casts-1) % strikes.length]
      land(time,'direct',health() <= threshold ? hit.execute : hit.normal)
      for (let j=1; j<shots && health()>0; j++) land(time,'direct',key === 'i' ? sideArrow : hit.normal)
      if (casts === 1) first = parts.direct
      if (key === 'u' && time < burnUntil && time >= whirlReady && health() > 0) {
        land(time,'whirl',fire(24))
        ignite(time)
        flare = time+350
        whirlReady = time+1500
      }
      if (build.counts.s2 >= 4) ignite(time)
      if (build.weapon === 'w03' && key === 'o') {
        for (let i=1; i<=4; i++) lightning.push(time + i*1000)
      }
      if (build.weapon === 'w01' && (key === 'j' || key === 'u') && time >= echoReady) {
        extra = time + 350
        echoReady = time + 2000
      }
      if (build.weapon === 'w06' && (key === 'l' || key === 'o')) extra = time + 450
    }
  }
  return {total, parts, hits, casts, delay, first,
    taken:incoming(build,raw), last:hits.at(-1).time/1000}
}

// Fixed gear isolates progression from the two custom outfits and trial affixes.
function benchmark(key, hardMode) {
  const tiers = [outfit('', ''), ...[0,5,10].map(level =>
    outfit('s1','w01-ashen-echo').map(item=>({...item, level, mutated:level===10})))].map(equip)
  const rows = Object.keys(bosses).map(boss => {
    const settings = {key, boss, hardMode, percent:100, bolts:1, armorValue:0}
    return tiers.map(build=>simulate(build, settings, [0,0,0,0,0], true).last)
  })
  // Counter resets the cooldown, not the chain. Echo is a separate delayed hit.
  const burst = tiers.map(build => {
    const chain = slashBases.map(base => Math.ceil(direct(build,'j',false,base) * 1.25 * 1.2))
    let total = Math.ceil(chain[0] * 1.4)
    const delay = cooldown(build,'j')
    for (let i=0; i*delay<1000; i++) total += chain[(i+1) % chain.length]
    return total + (build.weapon==='w01' ? 10 : 0)
  })
  return {rows, burst}
}
