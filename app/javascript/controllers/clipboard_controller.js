import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    text: String,
    copiedLabel: { type: String, default: "Copied" },
    defaultLabel: { type: String, default: "Copy join link" }
  }

  async copy() {
    if (!this.textValue) return

    try {
      if (navigator.clipboard && window.isSecureContext) {
        await navigator.clipboard.writeText(this.textValue)
      } else {
        this.copyWithFallback()
      }

      this.showCopiedState()
    } catch (error) {
      this.copyWithFallback()
      this.showCopiedState()
    }
  }

  copyWithFallback() {
    const input = document.createElement("textarea")
    input.value = this.textValue
    input.setAttribute("readonly", true)
    input.style.position = "absolute"
    input.style.left = "-9999px"
    document.body.appendChild(input)
    input.select()
    document.execCommand("copy")
    document.body.removeChild(input)
  }

  showCopiedState() {
    const original = this.element.dataset.clipboardOriginalLabel || this.element.textContent.trim()
    this.element.dataset.clipboardOriginalLabel = original
    this.element.textContent = this.copiedLabelValue

    clearTimeout(this.timeout)
    this.timeout = setTimeout(() => {
      this.element.textContent = this.defaultLabelValue || original
    }, 1600)
  }
}
