import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["account", "layer"];

  connect() {
    this.applyVisibility(false);
  }

  filter() {
    this.applyVisibility(true);
  }

  applyVisibility(reset) {
    const accountId = this.accountTarget.value;

    this.layerTargets.forEach((layer) => {
      const accountIds = (layer.dataset.accountIds || "").split(" ").filter(Boolean);
      const visible = accountId === "" || accountIds.includes(accountId);
      const checkbox = layer.querySelector("input[type=checkbox]");

      layer.classList.toggle("hidden", !visible);
      if (reset && checkbox) checkbox.checked = visible;
    });
  }
}
