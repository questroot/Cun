// Offline snapshot of the Fudi equipment and combat rules. No Godot or save access.
const slots = ['weapon', 'top', 'legs', 'boots', 'necklace', 'ring']
const slotNames = ['武器', '上衣', '护腿', '战靴', '项链', '戒指']
const series = {
  s1: ['追归', '移速 +20', '六招冷却缩短 15%', '命中回复 4 生命，间隔 1 秒'],
  s2: ['烽炉', '伤害 +6', '灼烧每秒 6 点，持续 3 秒', '震荡伤害 +12，半径 +50'],
  s3: ['镜潮', '防御 +3', '防御结算后再减伤 20%', '每 8 秒补充 18 护盾']
}
const weapons = {
  'w01-ashen-echo': ['灰烬回响', 12, 2, 0, '斩击命中 0.35 秒后追加 10 点伤害，间隔 2 秒。'],
  'w02-ruinsplitter': ['裂墟重刃', 18, 0, 0, '命中前生命不高于 35% 时，直接伤害提高 60%。'],
  'w03-prism-saber': ['棱光长刀', 14, 0, 10, '灵弹分三路，近距离可同时命中一个目标。'],
  'w05-bone-halberd': ['骨枝长戟', 15, 1, 0, '斩击范围 +70，命中后敌人减速 35%，持续 2 秒。'],
  'w06-falling-crag': ['坠岩重锤', 20, 0, 0, '震荡 0.45 秒后在原地追加 18 点范围伤害。']
}
const items = {...weapons}
const armor = [[0,3,0], [0,2,0], [0,0,15], [3,0,0], [2,0,0]]
for (const [id, [name]] of Object.entries(series)) {
  armor.forEach(([atk, def, spd], i) => {
    const slot = slots[i + 1]
    const label = {'s1-legs':'长裤','s3-legs':'长裤','s2-top':'胸甲','s3-top':'长衣'}[id+'-'+slot] ?? slotNames[i+1]
    items[id+'-'+slot] = [name + label, atk + (id === 's2'), def + (id === 's3'), spd + (id === 's1' ? 3 : 0)]
  })
}
// Cooldown and windup are in milliseconds.
const skills = {
  j: ['斩击',26,320,0,0], k: ['灵弹',20,850,8,0], l: ['震荡',42,3500,16,0],
  u: ['回旋斩',32,1800,10,0], i: ['穿云箭',36,2400,12,120], o: ['引雷诀',56,5000,24,220]
}
const bosses = {
  H01: ['残旗剑士',240,18], H02: ['荆冠鹿骑',220,16], H03: ['沉潜重装',300,20],
  H04: ['灰翼审判者',340,22], H05: ['霜典记录者',260,18], H06: ['锈钟守望者',280,20]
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
  const counts = {s1:0,s2:0,s3:0}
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
  return {counts, attack, defense, speed, weapon: gear[0].id.slice(0,3)}
}
function incoming(build, raw) {
  let hit = Math.max(1,Math.ceil(raw * Math.max(0.3, 40/(build.defense+40))))
  if (build.counts.s3 >= 4) hit = Math.ceil(hit * 0.8)
  return hit
}
function direct(build, key, low) {
  let hit = skills[key][1] + build.attack
  if (key === 'l' && build.counts.s2 === 5) hit += 12
  return low && build.weapon === 'w02' ? Math.ceil(hit*1.6) : hit
}
function cooldown(build, key) {
  return skills[key][2] * (build.counts.s1 >= 4 ? 0.85 : 1)
}

// Optional hypothetical affixes stay outside the game's rules.
const traits = [['攻击','点',1],['暴击率','%',2],['暴击伤害','%',10],['出招速度','%',2],['护甲穿透','%',5]]
function forecast(build, key, trial, armorValue) {
  const [power,crit,bonus,haste,pierce] = trial
  const virtual = {...build, attack:build.attack+power}
  const scale = (1 + crit * 0.02 * (0.5 + bonus / 10)) * 40 / (40 + armorValue * (1 - pierce * 0.05))
  return {
    normal:direct(virtual,key,false)*scale,
    execute:direct(virtual,key,true)*scale,
    delay:cooldown(build,key) / (1 + haste * 0.02)
  }
}

// A timed practice target keeps its initial health ratio. For a boss, reevaluate
// the execution threshold before each hit and stop at the first lethal event.
function simulate(build, settings, trial, bossFight) {
  const {key, boss, percent, seconds, bolts, armorValue} = settings
  const [ ,maxHP,raw] = bosses[boss]
  const [, , ,cost,windup] = skills[key]
  const {normal,execute,delay} = forecast(build,key,trial,armorValue)
  const shots = key === 'k' && build.weapon === 'w03' ? bolts : 1
  const threshold = maxHP * 35 / 100
  const hp = Math.ceil(maxHP * percent / 100)
  const stop = bossFight ? Infinity : seconds * 1000
  const hits = []
  const parts = {direct:0, burn:0, extra:0}
  let casts = 0, total = 0, nextCast = 0
  let extra = Infinity, echoReady = 0, burn = Infinity, burnUntil = -1
  const health = () => hp - (bossFight ? total : 0)
  function land(time, kind, amount) {
    parts[kind] += amount
    total += amount
    hits.push({time, total})
  }
  while (health() > 0) {
    const tick = burn <= burnUntil ? burn : Infinity
    const time = Math.min(nextCast + windup, extra, tick)
    if (time >= stop) break
    if (time === extra) {
      land(time, 'extra', build.weapon === 'w01' ? 10 : 18)
      extra = Infinity
    } else if (time === tick) {
      land(time,'burn',6)
      burn += 1000
    } else {
      casts++
      // Each paid skill costs more than it regenerates per cooldown.
      const manaReady = ((casts + 1) * cost - 100) * 250
      // Round the absolute time to microseconds so an exact boundary stays exact.
      nextCast = Math.max(Math.round(casts * delay * 1000) / 1000, manaReady)
      for (let j=0; j<shots && health()>0; j++) {
        land(time,'direct',health() <= threshold ? execute : normal)
      }
      if (build.counts.s2 >= 4) {
        if (time > burnUntil) burn = time+1000
        burnUntil = time+3000
      }
      if (build.weapon === 'w01' && key === 'j' && time >= echoReady) {
        extra = time + 350
        echoReady = time + 2000
      }
      if (build.weapon === 'w06' && key === 'l') extra = time + 450
    }
  }
  return {total, parts, hits, casts, delay, first:(hp <= threshold ? execute : normal)*shots,
    taken:incoming(build,raw), last:hits.at(-1).time/1000}
}
