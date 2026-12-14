// node_modules/@ui-sdk/core/dist/foundation/focus/spatial.js
function nearestInDirection(from, candidates, direction) {
  const [dx, dy] = direction;
  const cx = (from.left + from.right) / 2;
  const cy = (from.top + from.bottom) / 2;
  let best;
  for (const { key, rect } of candidates) {
    const x = (rect.left + rect.right) / 2 - cx;
    const y = (rect.top + rect.bottom) / 2 - cy;
    const ahead = x * dx + y * dy;
    if (ahead <= 0) {
      continue;
    }
    const aside = Math.abs(dx ? y : x);
    const cone = aside <= ahead;
    const score = ahead + aside * 2;
    if (!best || cone && !best.cone || cone === best.cone && score < best.score) {
      best = { key, score, cone };
    }
  }
  return best?.key;
}
export {
  nearestInDirection
};
