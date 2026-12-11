import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["source", "label"];

  copy() {
    const text = this.sourceTarget.textContent.trim();
    const done = () => this.showCopied();

    if (navigator.clipboard && window.isSecureContext) {
      navigator.clipboard.writeText(text).then(done).catch(() => this.fallback(text, done));
    } else {
      this.fallback(text, done);
    }
  }

  fallback(text, done) {
    const textarea = document.createElement("textarea");
    textarea.value = text;
    textarea.setAttribute("readonly", "");
    textarea.style.position = "fixed";
    textarea.style.opacity = "0";
    document.body.appendChild(textarea);
    textarea.select();

    const copied = document.execCommand("copy");
    textarea.remove();
    if (copied) done();
  }

  showCopied() {
    const label = this.labelTarget;
    const original = label.textContent;

    label.textContent = "Copied";
    setTimeout(() => {
      label.textContent = original;
    }, 1500);
  }
}
