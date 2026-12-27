.pragma library
// Which subscription window matters most: the one closest to running out.

function windows(provider, now) {
  return Array.from(provider?.limits || []).filter(w => {
    const used = Number(w.percent);
    return w.percent != null && isFinite(used) && used >= 0 && !(Date.parse(w.resetsAt) <= now);
  });
}

function tightest(provider, now) {
  return windows(provider, now).reduce((best, w) => !best || Number(w.percent) > Number(best.percent) ? w : best, null);
}

// One row per provider, the nearest to its limit first. An account that is not
// in use limits nothing.
function rows(providers, now) {
  return Array.from(providers || []).filter(p => !p.account || p.account.active === true)
    .map(p => ({ name: String(p.providerName || ""), window: tightest(p, now) }))
    .filter(r => r.window)
    .map(r => ({ name: r.name, title: String(r.window.title || r.window.label || ""), used: Number(r.window.percent) }))
    .sort((a, b) => b.used - a.used);
}
