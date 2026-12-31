import { Controller } from "@hotwired/stimulus"

// Moves focus to its element when the page loads, so screen readers start reading there.
// The element needs tabindex="-1", or focus() does nothing.
export default class extends Controller {
  connect() {
    this.element.focus()
  }
}
