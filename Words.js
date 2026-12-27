.pragma library

// A track title short enough for the bar, cut between words where it can be.
function brief(title, limit) {
  const text = Array.from(String(title || "").replace(/["“”„]/g, "").replace(/\s+/g, " ").trim());
  if (text.length <= limit) return text.join("");
  // The space right after the limit means the last word fits whole.
  const space = text.slice(0, limit + 1).lastIndexOf(" ");
  return text.slice(0, space > limit / 2 ? space : limit).join("").replace(/[\s\-–—·|:,.(]+$/, "") + "…";
}

// "Weekly (7-day)" says the same thing twice.
function plain(name) {
  return String(name || "").replace(/\s*\(\d[^)]*\)\s*$/, "").trim() || String(name || "");
}
