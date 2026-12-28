const $ = id => document.getElementById(id)
const letters = ['A','B']
const defaults = {key:'j', boss:'H03', percent:100, seconds:10, bolts:3, armorValue:0}
let gear, settings, trial, draft, conditions
const modifiers = {
  ruins: ['泉韵印', '满蓝返 40% · K / I +12%'],
  kilnwood: ['阻燃印', '火伤 +20% · 灼烧回蓝'],
  quarry: ['重锻印', '破防直伤再增 15%'],
  stagger: ['开场破防', '前 3 秒直伤 ×1.5']
}
const fmt = value => Number(value.toFixed(2)).toLocaleString('zh-CN')
const seconds = value => `${fmt(value)} 秒`
const options = (pairs, selected) => pairs.map(([id,name]) =>
  `<option value="${id}"${id === selected ? ' selected' : ''}>${name}</option>`).join('')
const sets = Object.entries(series).map(([id,[name]]) => [id, `${name}套装`])
const art = id => `../../card-demo/assets/items/${id}.png`
const portrait = id => `../../card-demo/assets/characters/bosses/${id}.png`
const emptyTrial = () => [Array(5).fill(0), Array(5).fill(0)]
const hasTrial = () => settings.armorValue || trial.flat().some(Boolean)
const budget = points => points.reduce((a,b)=>a+b,0)
const bonusText = (i,n) => `+${n * traits[i][2]}${traits[i][1]}`
const allocation = points => points.map((n,i) => n ? traits[i][0]+bonusText(i,n) : '').filter(Boolean).join(' · ') || '未分配'

function kit(i, build) {
  const letter = letters[i]
  const weapon = gear[i][0].id
  const name = weapon ? weapons[weapon][0] : '未装备武器'
  const worn = sets.find(([id]) => build.counts[id] === 5)
  const rows = gear[i].map((item,j) => {
    const ids = j ? sets.map(([id]) => id+'-'+slots[j]) : Object.keys(weapons)
    const label = `${letter} ${slotNames[j]}`
    const disabled = item.id ? '' : 'disabled'
    const [atk,def,spd] = stats(item)
    return `<div class="item" data-slot="${j}" title="攻击 +${atk}　防御 +${def}　移速 +${spd}">
      <span class="icon">${item.id ? `<img src="${art(item.id)}" alt="">` : '·'}</span>
      <span>${slotNames[j]}</span>
      <select data-field="id" aria-label="${label}">${options([['','空'], ...ids.map(id=>[id,items[id][0]])],item.id)}</select>
      <button aria-label="${label} 异变" aria-pressed="${item.mutated}" ${disabled}>${item.mutated ? '异变' : '普通'}</button>
      <select data-field="level" aria-label="${label} 融合" ${disabled}>${options(Array.from({length:11},(_,n)=>[n,'+'+n]),item.level)}</select>
    </div>`
  }).join('')
  const effects = []
  if (weapon) {
    const description = build.kilnwood && build.weapon==='w01' ? '斩击或回旋斩命中 0.35 秒后追加 12 点火伤并点燃，共享 2 秒冷却。' : weapons[weapon][4]
    effects.push(`<li><b>武器</b>${description}</li>`)
  }
  for (const [id,[title,...text]] of Object.entries(series)) {
    if (id==='s2' && build.kilnwood) text[1] = '灼烧每秒 8 点，持续 3 秒'
    ;[2,4,5].forEach((n,j) => {
      if (build.counts[id]>=n) effects.push(`<li><b>${title} ${n}</b>${text[j]}</li>`)
    })
  }
  if (build.counts.s2 >= 4 || build.weapon==='w01') {
    effects.push(`<li><b>风火聚爆</b>回旋斩命中灼烧目标时造成 ${build.kilnwood?'29 + 15':'24 + 12'} 点火伤，第二段延迟 0.35 秒。</li>`)
  }
  $('kit'+i).innerHTML = `
    <div class="hero">
      <div><div class="preset"><strong>${letter}</strong><select aria-label="${letter} 套装预设" data-field="set">
        ${options([['custom','混搭'],...sets,['','卸下套装']],worn ? worn[0] : gear[i].some((x,j)=>j>0&&x.id) ? 'custom' : '')}
      </select></div><h2>${name}</h2></div>
      ${weapon ? `<img src="${art(weapon)}" alt="${name}">` : ''}
    </div>
    <div class="stats"><span>攻击加成<b>+${build.attack}</b></span><span>防御<b>${build.defense}</b></span><span>移速<b>${260+build.speed}</b></span></div>
    <div class="modifiers" role="group" aria-label="${letter} 护符与破防">
      ${Object.entries(modifiers).map(([id,[title,description]])=>`<label>
        <input type="checkbox" data-condition="${id}" aria-label="${letter} ${title}" ${build[id] ? 'checked' : ''}>
        <span>${title}<small>${description}</small></span></label>`).join('')}
    </div>
    <div class="rack"><div class="item labels"><span>部位</span><span>装备</span><span>品质</span><span>融合</span></div>${rows}</div>
    <div class="effects"><h3>已激活效果</h3><ul>${effects.join('') || '<li>暂无装备效果</li>'}</ul></div>`
  $('kit'+i).querySelector('option[value="custom"]').disabled = true
}

function plot(runs) {
  const max = Math.max(...runs.map(r=>r.total))
  const step = 10**Math.floor(Math.log10(max/3)) / 5
  const top = Math.ceil(max / 3 / step)*step*3
  const width = 396, height = 126, end = settings.seconds*1000
  const x = ms => 44 + width * ms / end
  const y = damage => 10 + height*(1 - damage/top)
  const ticks = Array.from({length:4},(_,i)=>{
    const v = top*i/3
    return `<path d="M44 ${y(v)}h396"/><text x="36" y="${y(v)+4}" text-anchor="end">${fmt(v)}</text>`
  }).join('')
  const time = Array.from({length:6},(_,i)=>`<text x="${x(i*end/5)}" y="156" text-anchor="middle">${i*settings.seconds/5}s</text>`).join('')
  const lines = runs.map((r,i)=>{
    const d = `M44 136` + r.hits.map(hit=>`H${x(hit.time)}V${y(hit.total)}`).join('')+'H440'
    return `<g class="${i ? 'b' : 'a'}"><path d="${d}V136H44Z" fill="url(#fill${i})"/>
      <path d="${d}" stroke="var(--accent)" stroke-width="${i ? 2 : 2.6}" fill="none" ${i && runs[0].total===r.total ? 'stroke-dasharray="5 5"':''}/>
      <circle cx="440" cy="${y(r.total)}" r="3" fill="var(--accent)"/></g>`
  }).join('')
  $('plot').innerHTML = `<svg viewBox="0 0 456 164" role="img" aria-label="两组累计伤害随时间变化">
    <defs>${['#6de6cc','#ffbc76'].map((color,i)=>`<linearGradient id="fill${i}" x2="0" y2="1"><stop stop-color="${color}" stop-opacity=".17"/><stop offset="1" stop-color="${color}" stop-opacity="0"/></linearGradient>`).join('')}</defs>
    <g class="axes">${ticks}${time}</g>${lines}<path id="hair" d="" stroke="#b4caca" stroke-dasharray="3 4"/>
    </svg><output hidden></output>`
  const svg = $('plot').firstChild, tip = $('plot').lastChild
  svg.onpointermove = e => {
    const rect = svg.getBoundingClientRect()
    const f = Math.max(0,Math.min(1,((e.clientX-rect.left)/rect.width*456-44)/width))
    const ms = Math.round(f*end)
    $('hair').setAttribute('d',`M${x(ms)} 10v126`)
    tip.textContent = `${seconds(ms/1000)}　`+runs.map((r,i)=>`${letters[i]} ${fmt(r.hits.findLast(h=>h.time<=ms)?.total ?? 0)}`).join('　')
    tip.hidden = false
  }
  svg.onpointerleave = () => { $('hair').setAttribute('d',''); tip.hidden = true }
}

const metrics = [
  ['平均秒伤', r=>fmt(r.total/settings.seconds)],
  ['首轮直伤', r=>fmt(r.first)],
  ['命中轮数', r=>r.casts],
  ['冷却', r=>`${Number((r.delay/1000).toFixed(4))} 秒`],
  ['直接伤害', r=>fmt(r.parts.direct)],
  ['灼烧', r=>fmt(r.parts.burn)],
  ['风火卷', r=>fmt(r.parts.whirl)],
  ['二次爆燃', r=>fmt(r.parts.flare)],
  ['雷阵', r=>fmt(r.parts.storm)],
  ['回响 / 余震', r=>fmt(r.parts.extra)]
]
function compareRows(rows,runs) {
  return rows.map(([label,read])=>`<div class="compare"><span>${label}</span><b class="a">${read(runs[0])}</b><b class="b">${read(runs[1])}</b></div>`).join('')
}
function results() {
  const builds = gear.map((items,i)=>({...equip(items), ...conditions[i]}))
  const compute = bossFight => builds.map((build,i)=>simulate(build,settings,trial[i],bossFight))
  return {builds, runs:compute(false), fights:compute(true)}
}
function drawBenchmark() {
  const {rows, burst} = benchmark($('benchSkill').value, $('benchTrial').checked)
  $('benchRows').innerHTML = Object.values(bosses).map(([name], i) =>
    `<tr><th scope="row">${name}</th>${rows[i].map(t =>
      `<td>${fmt(t)}<small>${fmt(t*1.6)}–${fmt(t*2)}</small></td>`).join('')}</tr>`).join('')
  $('benchBurst').innerHTML = `<tr><th scope="row">J 首秒伤害</th>${burst.map(n=>`<td>${n}</td>`).join('')}</tr>`
}
$('benchSkill').innerHTML = options(Object.entries(skills).map(([key,[name]])=>[key,key.toUpperCase()+' '+name]),'j')
$('bench').onchange = drawBenchmark
function draw() {
  const {builds,runs,fights} = results()
  const focused = document.activeElement
  const focusName = focused.getAttribute('aria-label')
  builds.forEach((build,i)=>kit(i,build))
  $('keys').innerHTML = Object.entries(skills).map(([key,[label]])=>
    `<button data-key="${key}" aria-pressed="${key===settings.key}"><kbd>${key.toUpperCase()}</kbd>${label}</button>`).join('')
  $('span').innerHTML = [5,10,20].map(n=>`<button data-seconds="${n}" aria-pressed="${n===settings.seconds}">${n} 秒</button>`).join('')
  $('bolts').hidden = !['k','i'].includes(settings.key) || !builds.some(b=>b.weapon==='w03')
  $('bolts').querySelector('select').value = settings.bolts
  $('flag').hidden = !hasTrial()
  $('flag').innerHTML = `<b>假设词条 · 护甲 ${settings.armorValue}</b>${trial.map((p,i)=>`<span>${letters[i]}　${allocation(p)}</span>`).join('')}<button id="remove">清除试算</button>`
  $('heading').textContent = hasTrial() ? '木桩期望伤害' : '木桩累计伤害'
  const [a,b] = runs.map(r=>r.total)
  const gap = Math.abs(a-b)
  const lead = a>b ? 0 : 1
  $('scores').innerHTML = runs.map((r,i)=>`<div class="${i?'b':'a'}"><small>${letters[i]}</small>${fmt(r.total)}</div>`).join('')+
    `<span>${gap<0.005?'两组持平':`${letters[lead]} 多 ${fmt(gap)}<br>+${fmt(gap/Math.min(a,b)*100)}%`}</span>`
  plot(runs)
  $('numbers').innerHTML = compareRows(metrics,runs)
  const [name,hp,raw] = bosses[settings.boss]
  $('boss').innerHTML = `<div class="target"><img src="${portrait(settings.boss)}" alt="${name}">
    <div><select data-setting="boss" aria-label="首领">${options(Object.entries(bosses).map(([id,[n]])=>[id,n]),settings.boss)}</select>
    <small>生命 ${Math.ceil(hp*settings.percent/100)} / ${hp}　攻击 ${raw}</small></div>
    <label>起始血线<select data-setting="percent" aria-label="起始血线">${options([[100,'100%'],[35,'35%']],settings.percent)}</select></label>
    </div>${compareRows([['预计击破',r=>seconds(r.last)],['单次承伤',r=>r.taken]],fights)}`
  if (focusName && !focused.isConnected) document.querySelector(`[aria-label="${focusName}"]`).focus({preventScroll:true})
}

function reset() {
  gear = [outfit('s1','w01-ashen-echo'),outfit('s2','w06-falling-crag')]
  conditions = [{},{}]
  $('benchSkill').value = 'j'
  $('benchTrial').checked = false
  drawBenchmark()
  settings = {...defaults}
  trial = emptyTrial()
  draw()
}
function showPoints() {
  $('traits').innerHTML = draft.map((points,i) => {
    const used = budget(points)
    return `<section class="${i?'b':'a'}"><h3>方案 ${letters[i]}<span>${used} / 10 点</span></h3>`+
      points.map((n,j)=>`<label>${traits[j][0]}<b>${bonusText(j,n)}</b><select data-kit="${i}" data-index="${j}" aria-label="${letters[i]} ${traits[j][0]}点数">
      ${options(Array.from({length:n+11-used},(_,v)=>[v,v+' 点']),n)}</select></label>`).join('')+'</section>'
  }).join('')
}
$('trialBtn').onclick = () => {
  draft = structuredClone(trial)
  $('arm').value = settings.armorValue
  showPoints()
  $('lab').showModal()
}
$('traits').onchange = ({target}) => {
  draft[target.dataset.kit][target.dataset.index] = Number(target.value)
  showPoints()
  $('traits').querySelector(`[aria-label="${target.getAttribute('aria-label')}"]`).focus({preventScroll:true})
}
$('roll').onclick = () => {
  draft = emptyTrial()
  for (const points of draft) for (let n=0;n<10;n++) points[Math.floor(Math.random()*traits.length)]++
  showPoints()
}
$('apply').onclick = () => {
  trial = draft
  settings.armorValue = Number($('arm').value)
  $('lab').close()
  draw()
}
$('cancel').onclick = ()=>$('lab').close()
function clearTrial() {
  trial = emptyTrial()
  settings.armorValue = 0
  $('lab').close()
  draw()
}
$('clear').onclick = clearTrial
$('flag').onclick = e => { if (e.target.id==='remove') clearTrial() }
$('rulesBtn').onclick = ()=>$('rules').showModal()
$('copy').onclick = () => {
  gear[1] = structuredClone(gear[0])
  trial[1] = [...trial[0]]
  conditions[1] = {...conditions[0]}
  draw()
}
$('reset').onclick = reset
for (const i of [0,1]) {
  const panel = $('kit'+i)
  panel.onchange = ({target}) => {
    const field = target.dataset.field
    if (target.dataset.condition) conditions[i][target.dataset.condition] = target.checked
    else if (field==='set') gear[i] = [gear[i][0], ...outfit(target.value,'').slice(1)]
    else {
      const item = gear[i][target.closest('.item').dataset.slot]
      if (field==='level') item.level=Number(target.value)
      else {
        item.id=target.value
        if (!item.id) {item.level=0; item.mutated=false}
      }
    }
    draw()
  }
  panel.onclick = e => {
    if (e.target.tagName!=='BUTTON') return
    const item = gear[i][e.target.closest('.item').dataset.slot]
    item.mutated = !item.mutated
    draw()
  }
}
document.querySelector('main').onchange = ({target}) => {
  const field = target.dataset.setting
  if (!field) return
  settings[field] = field==='boss' ? target.value : Number(target.value)
  draw()
}
$('keys').onclick = e => {
  const button = e.target.closest('button')
  if (button) {settings.key=button.dataset.key; draw()}
}
$('span').onclick = e => {
  if (e.target.dataset.seconds) {settings.seconds=Number(e.target.dataset.seconds); draw()}
}
document.addEventListener('keydown',e=>{
  const key = e.key.toLowerCase()
  if (e.ctrlKey || e.metaKey || e.altKey || e.target.tagName==='SELECT' || document.querySelector('dialog[open]')) return
  if (Object.hasOwn(skills,key) && key!==settings.key) {settings.key=key; draw()}
})
$('export').onclick = () => {
  const {builds,runs,fights} = results()
  const rows = [['福地试剑台', '方案 A','方案 B']]
  slots.forEach((_,j)=>rows.push([slotNames[j],...gear.map(g=>{
    const item = g[j]
    return item.id ? `${item.mutated?'异变':'普通'}·${items[item.id][0]} +${item.level}` : '空'
  })]))
  rows.push(['攻击加成',...builds.map(b=>b.attack)],['防御',...builds.map(b=>b.defense)],['移速',...builds.map(b=>260+b.speed)],
    ...Object.entries(modifiers).map(([id,[name]])=>[name, ...builds.map(b=>b[id] ? '开启' : '关闭')]),
    ['假设词条',...trial.map(allocation)],['假设护甲',settings.armorValue,settings.armorValue],
    ['招式',...builds.map(b=>skills[settings.key][0]+(['k','i'].includes(settings.key)&&b.weapon==='w03'?` ×${settings.bolts}`:''))],
    ['计时（秒）',settings.seconds,settings.seconds],['目标',...builds.map(()=>`${bosses[settings.boss][0]} ${settings.percent}%`)],
    [$('heading').textContent,...runs.map(r=>fmt(r.total))],...metrics.map(([label,read])=>[label,...runs.map(read)]),
    ['预计击破（秒）',...fights.map(f=>fmt(f.last))],['单次承伤',...fights.map(f=>f.taken)])
  const csv = rows.map(row=>row.map(value=>`"${String(value).replaceAll(',', '')}"`).join(',')).join('\r\n')
  const area = $('csv').querySelector('textarea')
  area.value = csv
  area.onclick = () => area.select()
  const link = $('save')
  link.download = `福地试剑台-${skills[settings.key][0]}.csv`
  link.href = URL.createObjectURL(new Blob(['\ufeff',csv],{type:'text/csv;charset=utf-8'}))
  $('csv').onclose = () => URL.revokeObjectURL(link.href)
  $('csv').showModal()
}
reset()
