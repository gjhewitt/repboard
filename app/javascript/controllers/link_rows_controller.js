import { Controller } from "@hotwired/stimulus"

// Hides the empty link rows on Settings, and shows them one at a time.
// Without JavaScript, every row shows and the button stays hidden.
export default class extends Controller {
  static targets = ["row", "button"]

  connect() {
    this.spareRows = this.rowTargets.filter((row) => this.isSpare(row))
    this.spareRows.forEach((row) => { row.hidden = true })
    this.toggleButton()
  }

  add() {
    const row = this.spareRows.shift()
    row.hidden = false
    row.querySelector("[type='text']").focus()
    this.toggleButton()
  }

  toggleButton() {
    this.buttonTarget.hidden = this.spareRows.length === 0
  }

  // A saved link has a Remove box. Its row always shows, even with both boxes cleared,
  // because after a failed save the errors are in that row.
  isSpare(row) {
    if (row.querySelector("[type='checkbox']")) return false

    return [...row.querySelectorAll("[type='text']")].every((box) => box.value.trim() === "")
  }
}
