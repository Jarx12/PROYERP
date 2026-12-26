import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "dropzone", "filename"]

  change() {
    this.updateFilename()
  }

  dragover(event) {
    event.preventDefault()
    if (this.hasDropzoneTarget) {
      this.dropzoneTarget.classList.add("is-dragover")
    }
  }

  dragleave(event) {
    event.preventDefault()
    if (this.hasDropzoneTarget) {
      this.dropzoneTarget.classList.remove("is-dragover")
    }
  }

  drop(event) {
    event.preventDefault()
    if (this.hasDropzoneTarget) {
      this.dropzoneTarget.classList.remove("is-dragover")
    }

    const files = event.dataTransfer?.files
    if (!files || files.length === 0 || !this.hasInputTarget) return

    const transfer = new DataTransfer()
    transfer.items.add(files[0])
    this.inputTarget.files = transfer.files
    this.updateFilename()
  }

  updateFilename() {
    if (!this.hasFilenameTarget || !this.hasInputTarget) return

    const file = this.inputTarget.files?.[0]
    if (!file) {
      this.filenameTarget.textContent = ""
      this.filenameTarget.hidden = true
      return
    }

    this.filenameTarget.textContent = `Seleccionado: ${file.name} (${this.formatBytes(file.size)})`
    this.filenameTarget.hidden = false
  }

  formatBytes(bytes) {
    if (bytes < 1024) return `${bytes} B`
    if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`
    return `${(bytes / (1024 * 1024)).toFixed(2)} MB`
  }
}
