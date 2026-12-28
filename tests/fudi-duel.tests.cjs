const assert = require('node:assert/strict')
const {readFileSync} = require('node:fs')
const {join} = require('node:path')
const vm = require('node:vm')

const source = readFileSync(join(__dirname, '../tools/fudi-duel/duel.js'), 'utf8')
const {outfit, stats, equip, direct, cooldown, incoming, simulate, benchmark, bosses} =
  vm.runInNewContext(source + '\n;({outfit,stats,equip,direct,cooldown,incoming,simulate,benchmark,bosses})')
const plain = [0,0,0,0,0]
const build = (set, weapon = '') => equip(outfit(set, weapon))
function run(gear, key, options = {}, trial = plain, bossFight = false) {
  return simulate(gear, {key, boss:'H04', percent:100, seconds:5, bolts:1, armorValue:0, ...options}, trial, bossFight)
}

assert.deepEqual([...stats({id:'w02-ruinsplitter', mutated:true, level:10})], [54,0,0])
const sword = build('', 'w02-ruinsplitter')
const chain = run(build(''),'j',{seconds:1})
assert.deepEqual(Array.from(chain.hits,h=>[h.time,h.total]), [[0,26],[320,55],[640,94],[960,120]])
assert.deepEqual(Array.from(run(sword,'j',{seconds:0.96}).hits,h=>h.total), [44,91,148])
assert.equal(run(sword,'j',{percent:35}).first, 71) // 1190 / 3400
assert.equal(run(sword,'j',{percent:36}).first, 44)
assert.equal(run(sword,'j',{percent:36},plain,true).total, 44+5*(76+92+71))
assert.equal(run(build('','w03-prism-saber'),'k',{bolts:3}).first, 34*3)
const prism = build('','w03-prism-saber')
for (const bolts of [1,2,3]) {
  const volley = run(prism,'i',{bolts})
  assert.equal(volley.first, 50+(bolts-1)*32)
  assert.equal(volley.parts.direct, volley.first*volley.casts)
}
assert.equal(run(prism,'i',{bolts:3, armorValue:40},[2,0,0,0,0]).first, 60)
assert.equal(run(build('','w01-ashen-echo'),'j').parts.extra, 30)
assert.equal(run(build('','w01-ashen-echo'),'u').parts.extra, 20)
const ash = build('','w01-ashen-echo')
assert.equal(run(ash,'j',{seconds:1.35}).parts.burn, 0)
assert.equal(run(ash,'j',{seconds:1.351}).parts.burn, 6)
assert.equal(run(ash,'u',{seconds:2.15}).parts.flare, 0)
assert.equal(run(ash,'u',{seconds:2.151}).parts.flare, 12)
assert.equal(run(ash,'u').parts.whirl, 48)
assert.equal(run(build('s1','w01-ashen-echo'),'u',{},[0,0,0,10,0]).parts.flare, 24) // 1.5 s whirl cooldown
assert.deepEqual(Array.from(run(prism,'o').hits,h=>[h.time,h.total]),
  [[240,70],[1240,82],[2240,94],[3240,106],[4240,118]])
assert.equal(run({...prism,stagger:true},'o').parts.storm, 48)
const fire = build('s2', 'w06-falling-crag')
const quake = run(fire,'l')
assert.equal(quake.parts.extra, 36)
assert.equal(quake.parts.burn, 24) // 1, 2, 3 and 4.5 seconds
assert.equal(run(fire,'l',{seconds:20},[0,0,0,10,0]).parts.burn, 19*6)
assert.equal(run(fire,'j').parts.burn, 4*6)
assert.equal(run(fire,'o').hits[0].time, 240)
assert.equal(run(fire,'o').parts.extra, 14)
assert.equal(run(fire,'o').hits[1].time, 690)
assert.equal(run(fire,'u').first, 32+fire.attack+8)
assert.equal(run(build('','w06-falling-crag'),'u').first, 32+20)
assert.equal(cooldown(build('s1'),'o'), 4250)
assert.equal(run(fire,'p').hits[0].time, 1160)
assert.equal(run(fire,'p').parts.extra, 0)
assert.equal(run(fire,'p').parts.burn, 18)
assert.equal(run(fire,'p').first, 108+fire.attack)
assert.equal(direct(build(''), 'p',false), 108)
assert.deepEqual(Array.from(run(build(''),'p',{seconds:20}).hits,h=>h.time), [1160,9160,17160])
assert.equal(run(build('s1'),'k',{seconds:20}).casts, 22) // 100 mana + 4/s, 8 per cast
const spring = {...build('s1'),ruins:true}
assert.equal(run(spring,'k',{seconds:20}).casts, 28)
assert.equal(run(spring,'k',{},plain,true).hits[34].time, 27200) // Only first K at full mana with 15% haste
assert.equal(run({...build(''),ruins:true},'k',{},plain,true).hits[34].time, 28900) // Full mana before every K
assert.equal(run({...build(''),ruins:true},'k').first, 23)
assert.equal(run(spring,'j').first, 31)
assert.equal(run({...sword,ruins:true,quarry:true,stagger:true},'k',{percent:35}).first, 120) // 38 → 61 → 69 → 120
const opening = {...build(''), stagger:true}
assert.equal(run(opening,'j').parts.direct, 3*(39+44+59) + 39 + 2*(29+39+26))
assert.equal(run({...opening,quarry:true},'p',{seconds:10}).parts.direct, 187 + 108)
assert.equal(run({...build(''),quarry:true},'p').first, 108)
const burstVolley = run({...prism,stagger:true},'i',{bolts:3})
assert.equal(burstVolley.first, 75 + 48*2)
assert.equal(burstVolley.parts.direct, 2*burstVolley.first + 50 + 32*2)
const ember = {...build('s2','w01-ashen-echo'),kilnwood:true,stagger:true,quarry:true}
assert.equal(run(ember,'u').parts.burn, 4*8)
assert.equal(run(ember,'u').parts.extra, 2*12)
assert.equal(run(ember,'u').parts.whirl, 2*29)
assert.equal(run(ember,'u').parts.flare, 2*15)
assert.equal(run({...fire,kilnwood:true},'k',{seconds:20}).casts, 24)
assert.equal(run(fire,'k',{seconds:20}).casts, 22)
assert.equal(run(fire,'u').parts.whirl, 2*24)
assert.equal(run(fire,'u').parts.flare, 2*12)
assert.equal(run({...fire,kilnwood:true,stagger:true},'l').parts.extra, 36)
assert.equal(run({...fire,kilnwood:true},'l').first, quake.first)
// The third haste-enhanced U lands at precisely 3 s, after the opening.
const boundary = run(opening,'u',{},[0,0,0,10,0])
assert.equal(boundary.hits[2].total, 2*48 + 32)
console.log('Fudi charms passed: mana, fire ticks, per-hit rounding, opening stagger')
assert.equal(run(sword,'j',{seconds:10},[0,0,0,6,0]).casts, 35)
assert.equal(incoming(build('s3','w02-ruinsplitter'),20), 13)

const tide = build('s4','w03-prism-saber')
const moon = build('s5')
assert.deepEqual([tide.attack,tide.defense,tide.speed], [19,14,25])
assert.deepEqual([moon.attack,moon.defense,moon.speed], [16,5,33])
assert.deepEqual([...stats({id:'s4-boots', mutated:true, level:10})], [0,12,40])
assert.deepEqual([...stats({id:'s5-ring', mutated:true, level:10})], [14,0,0])
const keys = [...'jkluiop']
assert.deepEqual(keys.map(key=>direct(tide,key,false)), [45,49,61,51,65,85,127])
assert.deepEqual(keys.map(key=>direct(moon,key,false)), [52,36,68,58,52,72,124])
assert.equal(run(tide,'p',{bolts:3}).first, 127)
assert.equal(run(tide,'i',{bolts:3}).first, 65+47*2)
assert.equal(run(tide,'k',{bolts:3}).first, 49*3)
assert.equal(run(build('s5','w02-ruinsplitter'),'j',{percent:35}).first, 112)
const fourTide = equip(outfit('s4','').slice(0,5))
const fourMoon = equip(outfit('s5','').slice(0,5))
for (const key of keys) assert.equal(cooldown(fourTide,key), cooldown(moon,key)*0.88)
assert.equal(direct(fourTide,'o',false), 56+3)
assert.equal(direct(fourMoon,'j',false), 26+7+6)
const mixed = equip([...outfit('s4','').slice(0,3), ...outfit('s5','').slice(3)])
assert.deepEqual([mixed.attack,mixed.defense,mixed.speed], [8,11,33])
for (const [boss,casts,taken] of [['H07',139,20],['H08',128,19]]) {
  const fight = run(build(''),'j',{boss},plain,true)
  assert.equal(fight.casts, casts)
  assert.equal(fight.taken, taken)
}

const trial = run(fire,'l',{armorValue:40},[2,2,2,2,2])
assert.ok(Math.abs(trial.first - (quake.first+2)*1.028*40/76) < 1e-9)
assert.equal(trial.parts.extra, quake.parts.extra)
assert.equal(trial.parts.burn, quake.parts.burn)
assert.deepEqual(run(fire,'l'), quake)
const baseline = benchmark('j', false)
assert.deepEqual([...baseline.burst], [241,388,550,761])
assert.deepEqual(Array.from(baseline.rows,row=>[...row]), [
  [29.44,15.232,10.88,7.888], [19.2,10.064,7.072,5.168],
  [22.4,11.696,8.35,5.984], [34.56,17.952,12.784,9.52],
  [32,16.592,11.968,8.704], [20.8,10.88,7.616,5.712],
  [44.16,23.12,16.592,11.968], [40.64,21.216,15.232,11.152]
])
assert.deepEqual(Array.from(benchmark('j',true).rows,row=>[...row]), [
  [36.8,19.312,13.6,10.064], [24,12.512,8.976,6.528],
  [27.84,14.416,10.336,7.616], [43.2,22.576,16.048,11.696],
  [40,20.944,14.96,10.88], [25.92,13.6,9.52,7.072],
  [55.36,28.832,20.672,15.232], [50.88,26.384,19.04,13.872]
])
assert.deepEqual([...benchmark('u',false).rows[6]], [315,82.5,65.35,50.35])
assert.equal(benchmark('k', true).rows[6][0], 519) // 272 casts need 2176 mana
assert.deepEqual([...benchmark('p',false).rows[6]], [321.16,256.16,216.16,184.16])
const fasterThanTarget = []
for (const [i, id] of Object.keys(bosses).entries()) {
  const [min,max] = ['H02','H03','H06'].includes(id) ? [35,55] :
    ['H07','H08'].includes(id) ? [75,110] : [55,85]
  const seconds = baseline.rows[i][0]
  assert.ok(seconds*2>=min && seconds*2<=max, id+' unarmed J with movement')
  if (seconds*1.6<min) fasterThanTarget.push(id)
}
assert.deepEqual(fasterThanTarget, ['H01','H02','H05','H06','H07','H08'])
console.log('J chain passed: 64 exact times, movement estimate below target at ×1.6 for',fasterThanTarget.join(', '))
for (const key of keys) {
  const normal = benchmark(key, false).rows
  const trial = benchmark(key, true).rows
  assert.equal(normal.length, 8)
  for (const [i, row] of normal.entries()) {
    assert.equal(row.length, 4)
    assert.ok(row.every((t,j)=>t>0 && Number.isFinite(t) && trial[i][j]>=t))
    assert.ok(row[0]>=row[1] && row[1]>=row[2] && row[2]>=row[3])
  }
}
console.log('Boss benchmark passed: 7 skills × 8 bosses × 4 tiers × 2 modes, 4 counter bursts')
console.log('Fudi duel simulation passed')

if (process.argv[2]) {
  const ref = JSON.parse(readFileSync(process.argv[2], 'utf8'))
  assert.equal(Object.keys(ref.items).length, 660)
  assert.equal(ref.loadouts.length, 25)
  assert.equal(Object.keys(ref.bosses).length, 8)
  for (const [id, boss] of Object.entries(bosses)) assert.deepEqual([...boss],ref.bosses[id],id)
  for (const [item, expected] of Object.entries(ref.items)) {
    const [base, level = '0'] = item.split('@fusion')
    const [id, quality] = base.split('@')
    const actual = stats({id, mutated:quality === 'mutated', level:Number(level)})
    assert.deepEqual([...actual], [expected.attack, expected.defense, expected.speed], item)
  }
  for (const row of ref.loadouts) {
    const gear = build(row.set, row.weapon)
    const label = row.set + ' ' + row.weapon
    for (const key of ['attack','defense','speed']) assert.equal(gear[key], row.stats[key], label+' '+key)
    assert.equal(incoming(gear,20), row.incoming20, label)
    for (const [id, [,,raw]] of Object.entries(bosses)) assert.equal(incoming(gear, raw),row.incoming[id],label+' '+id)
    for (const key of keys) {
      assert.equal(direct(gear,key,false), row.full[key], label+' '+key)
      assert.equal(direct(gear,key,true), row.low[key], label+' '+key+' 35%')
      assert.ok(Math.abs(cooldown(gear,key)/1000 - row.cooldowns[key]) < 1e-9, label+' '+key)
    }
  }
  assert.equal(ref.volleys.length, 10)
  for (const {set,weapon,key,damage} of ref.volleys) {
    assert.equal(run(build(set,weapon),key,{bolts:3}).first,damage,set+' '+weapon+' '+key)
  }
  console.log('Godot reference passed: 660 items, 25 loadouts, 350 hits, 10 volleys, 175 cooldowns, 8 bosses, 225 incoming hits')
}
