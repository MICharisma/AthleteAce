import SceneController from "signal_chain_link/scene_controller"

export default class extends SceneController {
  load() {
    return import("stadium")
  }
}
