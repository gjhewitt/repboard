import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["source", "button", "status"]

  // Saved once, on page load. Saving it on click would store "Copied!"
  // when someone clicks twice quickly.
  connect() {
    this.originalText = this.buttonTarget.textContent
  }

  async copy() {
    try {
      await navigator.clipboard.writeText(this.sourceTarget.value)
      this.showMessage("Copied!", "✅ ")
    } catch {
      this.showMessage("Couldn't copy")
    }
  }

  // The icon is only for the button, so screen readers don't read it from the status.
  showMessage(message, icon = "") {
    clearTimeout(this.resetTimer)
    this.buttonTarget.textContent = icon + message
    this.statusTarget.textContent = message
    this.resetTimer = setTimeout(() => {
      this.buttonTarget.textContent = this.originalText
      this.statusTarget.textContent = ""
    }, 2000)
  }
}
