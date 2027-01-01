import { Controller } from "@hotwired/stimulus"

// Copies what's typed on Settings onto the card, so it shows what clients will see.
// It uses textContent, not innerHTML, so typed HTML shows up as text and never runs.
export default class extends Controller {
  static targets = [
    "nameBox", "bioBox", "photoBox", "row",
    "name", "initials", "bio", "photo", "links"
  ]

  // After the Back button, the browser can put unsaved typing back in the boxes.
  connect() {
    this.update()
    if (this.photoBoxTarget.value !== this.photoBoxTarget.defaultValue) this.updatePhoto()
  }

  update() {
    this.nameTarget.textContent = this.nameBoxTarget.value
    this.initialsTarget.textContent = this.initials
    this.bioTarget.textContent = this.bioBoxTarget.value
    this.linksTarget.replaceChildren(...this.linkLabels.map((label) => this.chip(label)))
  }

  // Runs when someone leaves the box, not on every key. Half an address would never load.
  updatePhoto() {
    this.photoTarget.querySelector("img")?.remove()

    const address = this.photoBoxTarget.value.trim()
    if (address === "") return

    const photo = document.createElement("img")
    photo.alt = ""
    photo.dataset.controller = "photo"
    photo.dataset.action = "error->photo#remove"
    photo.src = `https://${address.replace(/^https?:\/\//i, "")}`
    this.photoTarget.append(photo)
  }

  // Same rule as User#initials in user.rb. Change both together.
  // [...name][0] and not name[0], which would cut an emoji in half.
  get initials() {
    let names = this.nameBoxTarget.value.split(/\s+/).filter(Boolean)
    if (names.length > 1) names = [names.at(0), names.at(-1)]
    return names.map((name) => [...name][0]).join("").toUpperCase()
  }

  // Skips empty rows and links marked for removal.
  get linkLabels() {
    return this.rowTargets
      .filter((row) => !row.querySelector("[type='checkbox']:checked"))
      .map((row) => row.querySelector("[type='text']").value.trim())
      .filter(Boolean)
  }

  chip(label) {
    const chip = document.createElement("span")
    chip.className = "profile-card-link"
    chip.textContent = label
    return chip
  }
}
