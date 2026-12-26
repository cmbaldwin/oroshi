import { Controller } from "@hotwired/stimulus"

const LONG_EDGE = 3500
const QUALITY = 0.9

// Makes photos smaller (and turns them upright) before they are sent, and shows that work is going on.
// A picture the browser cannot open is sent as it is; the server decides.
export default class extends Controller {
  static targets = ["files", "camera", "submit", "status"]
  static values = { max: Number, texts: Object }

  async prepare({ target: input }) {
    const run = (this.run = Symbol())
    this.busy(this.textsValue.preparing)
    const chosen = new DataTransfer()
    for (const file of input.files) chosen.items.add(await this.shrink(file))
    if (run !== this.run) return
    input.files = chosen.files
    this.idle()

    const count = this.filesTarget.files.length + this.cameraTarget.files.length
    const tooMany = count > this.maxValue
    this.submitTarget.disabled = tooMany
    this.statusTarget.textContent = this.textsValue[tooMany ? "too_many" : "ready"].replace("%{count}", tooMany ? this.maxValue : count)
  }

  send() { this.busy(this.textsValue.sending) }

  busy(text) {
    this.submitTarget.disabled = true
    this.statusTarget.textContent = text
  }

  idle() {
    this.submitTarget.disabled = false
    this.statusTarget.textContent = ""
  }

  async shrink(file) {
    if (!file.type.startsWith("image/")) return file
    try {
      const picture = await createImageBitmap(file, { imageOrientation: "from-image" })
      const scale = Math.min(1, LONG_EDGE / Math.max(picture.width, picture.height))
      const canvas = document.createElement("canvas")
      canvas.width = Math.round(picture.width * scale)
      canvas.height = Math.round(picture.height * scale)
      canvas.getContext("2d").drawImage(picture, 0, 0, canvas.width, canvas.height)
      picture.close()
      const blob = await new Promise((done) => canvas.toBlob(done, "image/jpeg", QUALITY))
      return blob ? new File([blob], file.name.replace(/\.[^.]*$/, "") + ".jpg", { type: "image/jpeg" }) : file
    } catch {
      return file
    }
  }
}
