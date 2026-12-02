# vanta-storerobbery

Store robberies for [Vanta Core](https://github.com/Vanta-Core-FiveM/vanta-core). Forked from qb-storerobbery.

- **Cash registers:** use a `lockpick` or `advancedlockpick` next to a register in one of the 24/7s, liquor stores
  or gas stations. A Vanta skill check (easier with the advanced pick) opens it, then you empty it over 25 seconds
  for bags of `markedbills`. A failed pick can break. Sometimes there's a `stickynote` with the store safe's code.
- **Safes:** every store has one. Keypad safes take a 4-digit code, padlock safes three numbers (12-34-56), typed on
  the Vanta code pad. The right code gives marked bills and sometimes a `rolex` or a `goldbar`. Wrong codes trip the
  alarm, and after three you can't try that safe again until its code changes.
- **Police:** needs 2 police on duty (`Config.MinimumPolice`). Starting a robbery alerts them with the store's
  camera number, at most once every 5 minutes per store; every wrong safe code alerts them again.
- **Cooldowns:** a robbed register is empty for 30 minutes, a robbed safe for 40 to 80, for everyone. Safe codes
  change every 40 minutes and right after a safe is robbed.
- Fingerprints are left without gloves (vanta-policejob's evidence), and robbing adds stress (vanta-hud).

## Requirements

- [vanta-core](https://github.com/Vanta-Core-FiveM/vanta-core)
- [vanta-inventory](https://github.com/Vanta-Core-FiveM/vanta-inventory) for the lockpicks and the loot
- [vanta-smallresources](https://github.com/Vanta-Core-FiveM/vanta-smallresources), which makes lockpicks usable
- Optional: [vanta-target](https://github.com/Vanta-Core-FiveM/vanta-target) (safes; `[E]` prompts without it),
  [vanta-policejob](https://github.com/Vanta-Core-FiveM/vanta-policejob) (alerts), vanta-hud (stress)

## Installation

Put this folder in your `resources` directory and add, after `vanta-core` and `vanta-inventory`:

```cfg
ensure vanta-storerobbery
```

It also answers to the `qb-storerobbery` name. Settings, registers and safes are in `config.lua`. Set the
`UseTarget` convar to `false` for `[E]` prompts at the safes instead of vanta-target.

### For other resources

Police alerts are sent on the server as `TriggerEvent('vanta-policejob:server:Alert', source, message, coords)`
(`Config.PoliceAlertEvent`), so any police resource can listen for them. The lockpick is picked up from
vanta-smallresources's `lockpicks:UseLockpick` client event; this resource only reacts when the player is standing
at a register, so vanta-vehiclekeys (which reacts next to locked vehicles) and other users of the event aren't
affected.

## Security

The server owns every register and safe: whether it's robbed and until when, who is working on it, the safe codes
and all the loot. A client can only ask to start a step and say when it's done:

- **Registers:** the server checks the police on duty, that you carry the pick you used, that you're standing at
  that register and nobody else is working on it, one try every 3 seconds. The skill check must take as long as it
  can be played, emptying must take the full time with you still there, and the server rolls whether a failed
  pick breaks, the bags, their worth and the sticky note. (The skill check itself runs on the client.)
- **Safes:** the codes never leave the server except on a sticky note. Codes are checked on the server, wrong
  ones are counted per character (3 tries), and the right one pays from the server's config.
- **Alerts** are sent from the server, with the store's coordinates, not the client's.

### Changes from qb-storerobbery

- **Unlimited money from any register:** `qb-storerobbery:server:takeMoney` with `isDone = true` paid 1 to 3 bags
  of marked bills to any client standing near a register, every time it was sent, robbed or not, with no item and
  no police needed.
- **Unlimited money from any safe:** `qb-storerobbery:server:SafeReward` paid whoever stood near a safe, without a
  code. The safe was only marked robbed by a separate event the client could simply not send.
- **Safe codes were handed out:** the `isCombinationRight` and `getPadlockCombination` callbacks returned the code
  of any safe to any client that asked; the keypad then compared the code on the client.
- **Anyone could mark any register or safe robbed** (`setRegisterStatus`, `setSafeStatus`) with no checks, emptying
  every store on the server.
- **Fake police alerts:** `qb-storerobbery:server:callCops` broadcast whatever street and coordinates a client sent,
  to every player, as many times as it liked.
- **The police count and the lockpick break chance were on the client**, so a cheater robbed with no police on
  duty and never broke a pick. The lockpick item itself was never checked.
- Bugs: padlock safes needed a `SafeCracker` resource that isn't part of QBCore, so 6 of the 19 safes could never
  be opened; the register reset sent the wrong register numbers to clients (a list position instead of the
  register id), so clients showed the wrong registers as empty; `Config.minEarn`, `Config.maxEarn` and
  `Config.RegisterEarnings` were never used (the payout was hard-coded in the server file).
- Replaced: the jQuery / GSAP lockpick game loaded from CDNs (and an image from a code-pen host), the progress bar
  that needed the `progressbar` resource and the jQuery keypad, with the Vanta UI. No external scripts or CDNs.

## Testing

```sh
lua tools/test_server.lua
node --check html/app.js
```

Runs the server code against fake natives (65 checks: the old events and code leaks are gone, police, items,
distance, the skill check and emptying timers, someone else at the same register, breaking picks, cooldowns and
the reset, sticky notes with the real code, safe codes, wrong-code limits and alerts, padlocks, server-rolled loot,
every client file parses and every text key exists).

## Credits

Based on qb-storerobbery by Kakarot and the QBCore Framework team; their history is kept in this repository's git log.

## License

GPL-3.0, like qb-storerobbery (see LICENSE).
