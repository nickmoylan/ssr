export function preserveQueuedState(payload, previousPayload = null) {
  return {
    ...payload,
    queued: Boolean(payload.queued || previousPayload?.queued)
  }
}

export function queuedPayload(payload) {
  return {
    ...payload,
    queued: true
  }
}
