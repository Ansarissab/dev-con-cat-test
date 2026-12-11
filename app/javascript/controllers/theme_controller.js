import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  connect() {
    document.documentElement.dataset.theme = localStorage.getItem("theme") || "dark";
  }

  toggle() {
    const next =
      document.documentElement.dataset.theme === "light" ? "dark" : "light";

    document.documentElement.dataset.theme = next;
    localStorage.setItem("theme", next);
  }
}
