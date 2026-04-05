import test from "node:test"
import assert from "node:assert/strict"

import { preserveQueuedState, queuedPayload } from "../../app/javascript/lib/capture_session_draft.js"

test("preserveQueuedState keeps queued sync intent across later edits", () => {
  const previousPayload = {
    title: "Offline capture",
    queued: true
  }

  const updatedPayload = preserveQueuedState({
    title: "Offline capture revised",
    queued: false
  }, previousPayload)

  assert.equal(updatedPayload.queued, true)
  assert.equal(updatedPayload.title, "Offline capture revised")
})

test("queuedPayload marks the draft for automatic sync", () => {
  const payload = queuedPayload({
    title: "Queued capture",
    queued: false
  })

  assert.equal(payload.queued, true)
  assert.equal(payload.title, "Queued capture")
})
