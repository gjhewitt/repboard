import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["source", "button"]

  // Saved once, on page load. Saving it on click would store "Copied!"
  // when someone clicks twice quickly.
  connect() {
    this.originalText = this.buttonTarget.textContent
  }

  async copy() {
    try {
      await navigator.clipboard.writeText(this.sourceTarget.value)
      this.showMessage("✅ Copied!")
    } catch {
      this.showMessage("Couldn't copy")
    }
  }

  showMessage(message) {
    clearTimeout(this.resetTimer)
    this.buttonTarget.textContent = message
    this.resetTimer = setTimeout(() => {
      this.buttonTarget.textContent = this.originalText
    }, 2000)
  }
}
