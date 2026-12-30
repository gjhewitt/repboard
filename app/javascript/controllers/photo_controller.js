import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  // A photo can fail before Stimulus starts. Its error event is already over by then,
  // so check for that here.
  connect() {
    if (this.element.complete && this.element.naturalWidth === 0) this.remove()
  }

  remove() {
    this.element.remove()
  }
}
