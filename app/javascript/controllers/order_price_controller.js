import { Controller } from "@hotwired/stimulus"

// 金額はサーバーが個数ごとに計算して出しておく。ここでは選んだ個数の分だけを表示する
export default class extends Controller {
  static targets = ["quantity", "amount"]

  connect() {
    this.update()
  }

  update() {
    this.amountTargets.forEach((amount) => {
      amount.hidden = amount.dataset.quantity !== this.quantityTarget.value
    })
  }
}
