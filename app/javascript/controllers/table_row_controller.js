import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

export default class extends Controller {
  visit(event) {
    if (event.target.closest("a, button, form, input, select, textarea, summary")) return
    Turbo.visit(this.element.dataset.url)
  }
}
