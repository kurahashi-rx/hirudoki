import { Controller } from "@hotwired/stimulus"

// 開閉は <details> が行う。ここでは画面を離れるときに閉じるだけ
export default class extends Controller {
  close() {
    this.element.open = false
  }
}
