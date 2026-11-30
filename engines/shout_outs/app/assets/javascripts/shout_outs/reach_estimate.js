export function estimatedViews({ audience, current_weight, base_weight, thresholds }, dollars) {
  const addedWeight = base_weight + Math.sqrt(dollars)
  if (!thresholds.length) return Math.round(audience * Number(base_weight > 0))

  // The new weight wins a slot that the existing weight would have missed.
  const newSlots = thresholds.reduce((sum, time) => {
    const previouslyMissed = Math.exp(-current_weight * time)
    return sum + previouslyMissed * -Math.expm1(-addedWeight * time)
  }, 0)
  return Math.round(audience * newSlots / thresholds.length)
}
