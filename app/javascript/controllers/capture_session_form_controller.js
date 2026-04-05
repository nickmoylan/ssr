import { Controller } from "@hotwired/stimulus"
import { preserveQueuedState, queuedPayload } from "../lib/capture_session_draft"

export default class extends Controller {
  static targets = ["title", "meeting", "startedAt", "endedAt", "notes", "fileInput", "status", "recordingStatus", "startButton", "stopButton", "audioSource"]
  static values = { draftKey: String, redirectBase: String }

  connect() {
    this.boundOnline = this.syncWhenOnline.bind(this)
    this.mediaRecorder = null
    this.recordedChunks = []
    this.queued = false
    window.addEventListener("online", this.boundOnline)
    this.loadDraft()
    this.restoreStoredAudio()
    this.updateConnectionStatus()
  }

  disconnect() {
    window.removeEventListener("online", this.boundOnline)
  }

  persist() {
    const payload = preserveQueuedState(this.currentPayload(), this.loadStoredPayload())
    this.queued = payload.queued
    localStorage.setItem(this.storageKey(), JSON.stringify(payload))
    this.updateConnectionStatus(payload.queued ? "Saved for sync when connection returns." : "Draft saved on this device.")
  }

  async submit(event) {
    event.preventDefault()

    if (!navigator.onLine) {
      const payload = queuedPayload(this.currentPayload())
      this.queued = true
      localStorage.setItem(this.storageKey(), JSON.stringify(payload))
      this.updateConnectionStatus("Offline. Capture saved on this device and queued for sync.")
      return
    }

    await this.syncDraft()
  }

  async startRecording() {
    if (!navigator.mediaDevices?.getUserMedia || !window.MediaRecorder) {
      this.updateRecordingStatus("In-app recording is not supported here. Upload a file instead.")
      return
    }

    const stream = await navigator.mediaDevices.getUserMedia({ audio: true })
    this.recordedChunks = []
    this.mediaRecorder = new MediaRecorder(stream)
    this.mediaRecorder.addEventListener("dataavailable", (event) => {
      if (event.data.size > 0) this.recordedChunks.push(event.data)
    })
    this.mediaRecorder.addEventListener("stop", async () => {
      const blob = new Blob(this.recordedChunks, { type: this.mediaRecorder.mimeType || "audio/webm" })
      await this.storeBlob(blob, `meeting-capture-${Date.now()}.webm`)
      this.audioSourceTarget.value = "recorded"
      this.updateRecordingStatus("Audio recorded on this device and ready to sync.")
      this.startButtonTarget.disabled = false
      this.stopButtonTarget.disabled = true
      stream.getTracks().forEach((track) => track.stop())
    })

    this.mediaRecorder.start()
    this.audioSourceTarget.value = "recorded"
    this.updateRecordingStatus("Recording in progress…")
    this.startButtonTarget.disabled = true
    this.stopButtonTarget.disabled = false
  }

  stopRecording() {
    if (this.mediaRecorder && this.mediaRecorder.state !== "inactive") {
      this.mediaRecorder.stop()
    }
  }

  async setUploadedSource() {
    this.audioSourceTarget.value = "uploaded"
    if (this.fileInputTarget.files.length > 0) {
      const file = this.fileInputTarget.files[0]
      await this.storeBlob(file, file.name)
      this.updateRecordingStatus(`${file.name} is saved on this device and ready to sync.`)
    } else {
      await this.clearBlob()
      this.updateRecordingStatus(this.recordingSupportMessage())
    }
  }

  async syncWhenOnline() {
    const payload = this.loadStoredPayload()
    if (payload?.queued) {
      await this.syncDraft()
    } else {
      this.updateConnectionStatus("Online.")
    }
  }

  async syncDraft() {
    const formData = new FormData(this.element)

    if (this.fileInputTarget.files.length > 0) {
      formData.append("capture_session[audio_file]", this.fileInputTarget.files[0])
    } else {
      const storedAudio = await this.loadBlob()
      if (storedAudio) formData.append("capture_session[audio_file]", storedAudio.blob || storedAudio, storedAudio.filename || "meeting-capture.webm")
    }

    this.updateConnectionStatus("Syncing capture…")

    let response

    try {
      response = await fetch(this.element.action, {
        method: this.element.method.toUpperCase(),
        headers: {
          Accept: "application/json",
          "X-CSRF-Token": document.querySelector("meta[name='csrf-token']").content
        },
        body: formData,
        credentials: "same-origin"
      })
    } catch (_error) {
      this.queueForSync("Connection dropped. Capture is still saved on this device and queued for sync.")
      return
    }

    if (!response.ok) {
      const payload = await response.json().catch(() => ({ errors: ["Capture sync failed."] }))
      this.updateConnectionStatus(payload.errors?.join(", ") || "Capture sync failed.")
      return
    }

    const result = await response.json()
    this.queued = false
    localStorage.removeItem(this.storageKey())
    await this.clearBlob()
    window.location = result.redirect_url
  }

  currentPayload() {
    return {
      title: this.titleTarget.value,
      meetingId: this.meetingTarget.value,
      startedAt: this.startedAtTarget.value,
      endedAt: this.endedAtTarget.value,
      notes: this.notesTarget.value,
      audioSource: this.audioSourceTarget.value,
      queued: Boolean(this.queued)
    }
  }

  loadDraft() {
    const payload = this.loadStoredPayload()
    if (!payload) return

    this.titleTarget.value ||= payload.title || ""
    this.meetingTarget.value ||= payload.meetingId || ""
    this.startedAtTarget.value ||= payload.startedAt || ""
    this.endedAtTarget.value ||= payload.endedAt || ""
    this.notesTarget.value ||= payload.notes || ""
    this.queued = Boolean(payload.queued)
    if (payload.audioSource) this.audioSourceTarget.value = payload.audioSource
    this.updateConnectionStatus(payload.queued ? "Offline draft loaded and waiting to sync." : "Saved draft restored from this device.")
    this.updateRecordingStatus(this.recordingSupportMessage())
  }

  loadStoredPayload() {
    try {
      const raw = localStorage.getItem(this.storageKey())
      return raw ? JSON.parse(raw) : null
    } catch (_error) {
      return null
    }
  }

  storageKey() {
    return `ssr:${this.draftKeyValue}`
  }

  updateConnectionStatus(message = null) {
    const prefix = navigator.onLine ? "Online" : "Offline"
    this.statusTarget.textContent = message || `${prefix}.`
  }

  updateRecordingStatus(message) {
    this.recordingStatusTarget.textContent = message
  }

  async restoreStoredAudio() {
    const storedAudio = await this.loadBlob()
    if (!storedAudio) {
      this.updateRecordingStatus(this.recordingSupportMessage())
      return
    }

    this.audioSourceTarget.value = "uploaded"
    this.updateRecordingStatus(`${storedAudio.filename || "Saved audio"} is stored on this device and ready to sync.`)
  }

  queueForSync(message) {
    const payload = queuedPayload(this.currentPayload())
    this.queued = true
    localStorage.setItem(this.storageKey(), JSON.stringify(payload))
    this.updateConnectionStatus(message)
  }

  recordingSupportMessage() {
    return navigator.mediaDevices?.getUserMedia && window.MediaRecorder ? "Not recording yet." : "In-app recording is not supported here. Upload a file instead."
  }

  async storeBlob(blob, filename = "meeting-capture.webm") {
    const db = await this.openDb()
    return new Promise((resolve, reject) => {
      const tx = db.transaction("captures", "readwrite")
      tx.objectStore("captures").put({
        blob,
        filename,
        contentType: blob.type
      }, this.storageKey())
      tx.oncomplete = () => resolve()
      tx.onerror = () => reject(tx.error)
    })
  }

  async loadBlob() {
    const db = await this.openDb()
    return new Promise((resolve) => {
      const tx = db.transaction("captures", "readonly")
      const request = tx.objectStore("captures").get(this.storageKey())
      request.onsuccess = () => resolve(request.result || null)
      request.onerror = () => resolve(null)
    })
  }

  async clearBlob() {
    const db = await this.openDb()
    return new Promise((resolve, reject) => {
      const tx = db.transaction("captures", "readwrite")
      tx.objectStore("captures").delete(this.storageKey())
      tx.oncomplete = () => resolve()
      tx.onerror = () => reject(tx.error)
    })
  }

  async openDb() {
    return new Promise((resolve, reject) => {
      const request = window.indexedDB.open("ssr-governance-capture", 1)
      request.onupgradeneeded = () => {
        if (!request.result.objectStoreNames.contains("captures")) {
          request.result.createObjectStore("captures")
        }
      }
      request.onsuccess = () => resolve(request.result)
      request.onerror = () => reject(request.error)
    })
  }
}
