// vanta-storerobbery page: the lockpicking skill check (from vanta-vehiclekeys) and the safe code pad.
// The server decides every result: the skill check only reports whether the zones were hit, and the code pad
// only sends what was typed.
(() => {
    const IN_GAME = typeof GetParentResourceName === 'function';
    const $ = (id) => document.getElementById(id);
    const post = (name, data) => IN_GAME
        ? fetch(`https://${GetParentResourceName()}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data || {}) }).then((r) => r.json()).catch(() => ({}))
        : Promise.resolve(console.log('[preview]', name, data));

    // ── skill check ───────────────────────────────────────────────────────────
    // Each round a zone appears and the line sweeps back and forth; hit the key while it's inside.
    const LEVELS = { easy: { rounds: 2, zone: 22, speed: 0.9 }, medium: { rounds: 3, zone: 16, speed: 1.15 }, hard: { rounds: 4, zone: 11, speed: 1.45 } };
    let skill = null;

    function newRound() {
        const s = skill;
        s.zoneStart = 15 + Math.random() * (80 - s.level.zone);
        $('skillZone').style.left = `${s.zoneStart}%`;
        $('skillZone').style.width = `${s.level.zone}%`;
        $('skillCount').textContent = `${s.done + 1} / ${s.level.rounds}`;
        $('skill').classList.remove('is-hit', 'is-miss');
    }

    function tick(t) {
        if (!skill) return;
        if (skill.last == null) skill.last = t;
        const dt = (t - skill.last) / 1000;
        skill.last = t;
        skill.pos += skill.dir * skill.level.speed * 100 * dt;
        if (skill.pos >= 100) { skill.pos = 100; skill.dir = -1; }
        if (skill.pos <= 0) { skill.pos = 0; skill.dir = 1; }
        $('skillNeedle').style.left = `${skill.pos}%`;
        skill.frame = requestAnimationFrame(tick);
    }

    function startSkill(difficulty, title) {
        const level = LEVELS[difficulty] || LEVELS.medium;
        $('skillTitle').textContent = typeof title === 'string' ? title : 'Lockpicking';
        skill = { level, done: 0, pos: 0, dir: 1, last: null, locked: false };
        newRound();
        $('skill').classList.remove('is-hidden');
        skill.frame = requestAnimationFrame(tick);
    }

    function endSkill(success) {
        if (!skill) return;
        cancelAnimationFrame(skill.frame);
        skill = null;
        setTimeout(() => $('skill').classList.add('is-hidden'), 250);
        post('skillDone', { success });
    }

    function press() {
        const s = skill;
        if (!s || s.locked) return;
        const hit = s.pos >= s.zoneStart && s.pos <= s.zoneStart + s.level.zone;
        $('skill').classList.add(hit ? 'is-hit' : 'is-miss');
        if (!hit) { s.locked = true; return setTimeout(() => endSkill(false), 300); }
        s.done += 1;
        if (s.done >= s.level.rounds) { s.locked = true; return setTimeout(() => endSkill(true), 300); }
        s.locked = true;
        setTimeout(() => { if (skill === s) { s.locked = false; newRound(); } }, 300);
    }

    // ── code pad ──────────────────────────────────────────────────────────────
    // keypad: 4 digits; padlock: three 2-digit numbers (12-34-56)
    let pad = null;

    function drawPad() {
        const groups = pad.kind === 'padlock' ? [2, 2, 2] : [4];
        let i = 0;
        const html = groups.map((n) => {
            let g = '';
            for (let k = 0; k < n; k += 1, i += 1) {
                const d = pad.code[i];
                g += `<i class="${d !== undefined ? 'is-filled' : ''}">${d !== undefined ? d : ''}</i>`;
            }
            return g;
        }).join('<b>-</b>');
        $('padDisplay').innerHTML = html; // only digits ever reach this
    }

    function openPad(kind) {
        pad = { kind: kind === 'padlock' ? 'padlock' : 'keypad', code: '' };
        pad.length = pad.kind === 'padlock' ? 6 : 4;
        $('padTitle').textContent = pad.kind === 'padlock' ? 'Safe padlock' : 'Safe keypad';
        $('pad').classList.remove('is-hidden', 'is-error');
        drawPad();
    }

    function closePad(code) {
        if (!pad) return;
        pad = null;
        $('pad').classList.add('is-hidden');
        post('codeDone', { code: code || null });
    }

    function key(k) {
        if (!pad) return;
        if (k === 'close') return closePad(null);
        if (k === 'clear') { pad.code = ''; return drawPad(); }
        if (k === 'enter') {
            if (pad.code.length !== pad.length) { $('pad').classList.add('is-error'); return undefined; }
            return closePad(pad.code);
        }
        if (/^[0-9]$/.test(k) && pad.code.length < pad.length) {
            pad.code += k;
            $('pad').classList.remove('is-error');
            drawPad();
        }
        return undefined;
    }

    document.addEventListener('click', (e) => {
        const b = e.target.closest('[data-key]');
        if (b) key(b.dataset.key);
    });

    window.addEventListener('keydown', (e) => {
        if (skill) {
            if (e.key === 'Escape') { e.preventDefault(); return endSkill(false); }
            if (e.key === 'e' || e.key === 'E' || e.key === ' ') { e.preventDefault(); if (!e.repeat) press(); }
            return undefined;
        }
        if (pad) {
            if (e.key === 'Escape') return key('close');
            if (e.key === 'Enter') return key('enter');
            if (e.key === 'Backspace') { pad.code = pad.code.slice(0, -1); return drawPad(); }
            if (/^[0-9]$/.test(e.key)) return key(e.key);
        }
        return undefined;
    });

    window.addEventListener('message', (e) => {
        const d = e.data || {};
        if (d.action === 'skill') startSkill(d.difficulty, d.title);
        if (d.action === 'code') openPad(d.kind);
    });

    if (IN_GAME) {
        post('vantaAccent').then((d) => { if (d && /^#[0-9a-f]{3,8}$/i.test(d.accent || '')) document.documentElement.style.setProperty('--v-accent', d.accent); });
    } else {
        // browser preview with sample data: ?padlock or ?skill
        document.body.style.background = 'radial-gradient(ellipse at 60% 40%, #64748b, #1e293b 60%, #0f172a)';
        if (location.search.includes('skill')) startSkill('medium');
        else openPad(location.search.includes('padlock') ? 'padlock' : 'keypad');
    }
})();
