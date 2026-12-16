# Turn-based street fights

Status: approved by Seth on 2026-12-16, to be tweaked after playing. Built on the branch `turn-based-combat`.
"Seth" marks what Seth asked for. "Call" marks a choice made for this document that can be overruled.

## Why

Seth likes the strategy and the slower pace of turn-based fights. The favourite is Baldur's Gate 3. Final Fantasy was the other reference.

## Goals

- Fight one enemy or several, in turns. (Seth)
- The fight happens where you stand in the street, with a different camera angle that says "battle". (Seth)
- The turn order is always on screen. (Seth)
- Where you stand matters, as in Baldur's Gate 3. (Call, from the Baldur's Gate 3 reference)
- Time stops while you choose. No timers and no reaction tests. (Call)

## Not in this version

- Human party members. The dog fights beside you; Kostya and the others do not.
- Spells, classes, dice on screen, high ground.
- New character models. Those belong to the graphics work.

It has failed if fights feel like waiting, or if standing still and attacking every turn always wins.

## Approaches considered

1. **Visible turn order (picked by Seth).** You can plan around who acts next.
2. Classic rounds, where everyone acts after you choose. Simpler, with less to plan.
3. Filling time bars. Enemies act while you think, which works against the slower pace.

Seth then named Baldur's Gate 3, so option 1 gains movement and a second, smaller action each turn.

## A fight from start to finish

1. An enemy notices you, as today: 8.5 m with the flashlight on, 4.6 m with it off. Its whole group joins.
2. The camera rises to a high angle over the fight. The street stays; traffic nearby stops and passers-by run.
3. Order is rolled once: a random number plus a bonus for speed from shoes and clothes. **Ambush:** if you hit a group before it notices you, all of them miss their first turn.
4. Turns run until one side is down or you get away.
5. The camera drops back. Money, food, experience and story steps are given as they are today.

## Your turn

Each turn you get **movement (6 m), one action and one quick action**, in any order. Moving can be split. Speed gear changes the 6 m.

| Action | Energy | Effect |
| --- | --- | --- |
| Attack | 0 | Normal damage. Reach 2 m, or 2.5 m with a pipe, stick or shovel. Gives back 10 energy. |
| Heavy swing | 20 | 1.8 times damage, 15% less likely to hit. You drop one place in the turn order. |
| Throw someone | 35 | Today's throw: big damage, and it hurts anyone they land on. |
| Guard | 0 | Half damage until your next turn, and you cannot be shoved. |
| Run for it | 0 | Doubles your movement this turn. Get 14 m from every enemy to escape. |

| Quick action | Effect |
| --- | --- |
| Shove | Pushes an enemy 3 m. Into a wall, car or another enemy: extra damage, and they drop one place in the order. |
| Throw a bottle | Damage at up to 11 m. Uses a bottle. |
| Eat, drink, bandage | Uses the item, with today's effects. |
| Send the dog | The dog bites one enemy and holds them: they cannot move next turn. Every third turn. |

**Position**
- Hitting from behind: 20% more likely to land, and always a critical if it does. Enemies turn to face you as you come close, unless they are held by the dog, off balance, winding up, stunned or have not noticed you.
- Walking away from an enemy beside you gives them a free hit. Shove them first, or accept it.
- Walls and parked cars block movement, and bottles cannot pass through them.

**Chance to hit** starts at 85% and is shown before you commit. Nerve below 45 lowers it by 15%. Street smarts and gear change critical chance as they do today.

## Enemies

| Enemy | Health | Movement | Habit |
| --- | --- | --- | --- |
| Thug | 32 | 6 m | Tries to get behind you. Runs away when alone and below a third of their health. |
| Bat man | 54 | 4.5 m | Slow. Winds up for a turn, then hits hard. Shoving breaks the wind-up. |
| The Stoker | 330 | 5 m | See below. |

What an enemy is about to do shows as an icon over its head, so you can plan against it.

**The Stoker** keeps his story and his trick. He spends one turn aiming a charge, and its path is drawn on the snow. Be out of the path, with a wall behind where you stood, and he hits it: he loses his next turn and takes 1.5 times damage. At half health two thugs come out of the fog. The furnace-door sequence still ends the fight.

## Losing

As today: you wake at Nina's doorway with 20% less money. Nerve reaching zero also ends the fight.

## Screen and controls

```
 NEXT   [You] [Thug] [Bat man] [Thug] [You]

                 Thug  72%
        You . . . . /            Bat man (winding up)
                                 Thug

 Health 80/80   Energy 45/60   Nerve 70
 Movement 6 m   Action *   Quick *

 1 Attack  2 Heavy  3 Throw  4 Guard  5 Run
 6 Shove   7 Bottle 8 Item   9 Dog        Space  End turn
```

- Click the ground to walk there. Click an enemy to attack; you walk into reach first if you can.
- Number keys pick an action. Space ends the turn. Esc opens the menu.
- The mouse never moves the camera (Seth). Left and right arrows turn it.
- Hovering shows the path, the hit chance and the damage.
- Gamepad: stick to aim, A to confirm, B to cancel, shoulder buttons to change action, Y to end the turn.

## How it fits the code

- A new file, `js/20-battle.js`, loaded before `js/19-main.js` in `js/boot.js`. It runs a new `battle` mode.
- The rules (order, hit chance, damage, enemy choices) are plain functions without drawing, so many fights can be simulated to check balance.
- Reused: people, animation poses, health and gear numbers, damage numbers, loot, `onKo` story steps, wall collision.
- Removed: real-time hits, dodge, throw, and the attack part of `ai` in `js/15-sim.js`. Clicking outside a fight only starts an ambush.
- No saving during a fight, as today. Old saves keep working.

## Left to the builder

Exact damage numbers, camera height, icon art and sounds. Balance target: at level 1 with the starting gear, a careful player beats the first gang of three with about a third of their health left, and one who only presses Attack usually loses.
