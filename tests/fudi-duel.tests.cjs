const assert = require('node:assert/strict')
const {readFileSync} = require('node:fs')
const {join} = require('node:path')
const vm = require('node:vm')

const source = readFileSync(join(__dirname, '../tools/fudi-duel/duel.js'), 'utf8')
const {outfit, stats, equip, direct, cooldown, incoming, simulate} =
  vm.runInNewContext(source + '\n;({outfit,stats,equip,direct,cooldown,incoming,simulate})')
const plain = [0,0,0,0,0]
const build = (set, weapon = '') => equip(outfit(set, weapon))
function run(gear, key, options = {}, trial = plain, bossFight = false) {
  return simulate(gear, {key, boss:'H04', percent:100, seconds:5, bolts:1, armorValue:0, ...options}, trial, bossFight)
}

assert.deepEqual([...stats({id:'w02-ruinsplitter', mutated:true, level:10})], [54,0,0])
const sword = build('', 'w02-ruinsplitter')
assert.equal(run(sword,'j',{percent:35}).first, 71) // 119 / 340
assert.equal(run(sword,'j',{percent:36}).first, 44)
assert.equal(run(sword,'j',{percent:36},plain,true).total, 44+71+71)
assert.equal(run(build('','w03-prism-saber'),'k',{bolts:3}).first, 34*3)
assert.equal(run(build('','w01-ashen-echo'),'j').parts.extra, 30)
const fire = build('s2', 'w06-falling-crag')
const quake = run(fire,'l')
assert.equal(quake.parts.extra, 36)
assert.equal(quake.parts.burn, 24) // 1, 2, 3 and 4.5 seconds
assert.equal(run(fire,'l',{seconds:20},[0,0,0,10,0]).parts.burn, 19*6)
assert.equal(run(fire,'j').parts.burn, 4*6)
assert.equal(run(fire,'o').hits[0].time, 220)
assert.equal(cooldown(build('s1'),'o'), 4250)
assert.equal(run(build('s1'),'k',{seconds:20}).casts, 22) // 100 mana + 4/s, 8 per cast
assert.equal(run(sword,'j',{seconds:10},[0,0,0,6,0]).casts, 35)
assert.equal(incoming(build('s3','w02-ruinsplitter'),20), 13)

const trial = run(fire,'l',{armorValue:40},[2,2,2,2,2])
assert.ok(Math.abs(trial.first - (quake.first+2)*1.028*40/76) < 1e-9)
assert.equal(trial.parts.extra, quake.parts.extra)
assert.equal(trial.parts.burn, quake.parts.burn)
assert.deepEqual(run(fire,'l'), quake)
console.log('Fudi duel simulation passed')

if (process.argv[2]) {
  const ref = JSON.parse(readFileSync(process.argv[2], 'utf8'))
  assert.equal(Object.keys(ref.items).length, 440)
  assert.equal(ref.loadouts.length, 15)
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
    for (const key of 'jkluio') {
      assert.equal(direct(gear,key,false), row.full[key], label+' '+key)
      assert.equal(direct(gear,key,true), row.low[key], label+' '+key+' 35%')
      assert.ok(Math.abs(cooldown(gear,key)/1000 - row.cooldowns[key]) < 1e-9, label+' '+key)
    }
  }
  console.log('Godot reference passed: 440 items, 15 loadouts, 180 hits, 90 cooldowns, 15 incoming hits')
}
