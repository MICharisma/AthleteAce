import { Controller } from "@hotwired/stimulus"
import { responsiveDrawer } from "lib/responsive_drawer"

export default class extends Controller {
  static targets = ["drawer"]

  initialize() {
    this.drawer = responsiveDrawer(this.drawerTarget)
  }

  open() { this.drawer.open() }

  reset() { this.drawerTarget.close() }
}
