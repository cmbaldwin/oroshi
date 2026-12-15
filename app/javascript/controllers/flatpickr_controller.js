import { Controller } from "@hotwired/stimulus";
import flatpickr from "flatpickr";
import { Japanese } from "flatpickr/dist/l10n/ja";

export default class extends Controller {
  connect() {
    const includeTime = this.element.dataset.includeTime === "true";
    const initDateTime = this.element.dataset.initDateTime;

    const options = {
      locale: Japanese,
      dateFormat: includeTime ? "Y-m-d H:i" : "Y-m-d",
      enableTime: includeTime,
      allowInput: true,
    };

    // Use explicit init value, or fall back to the input's existing value
    const defaultDate = initDateTime || this.element.value;
    if (defaultDate) {
      options.defaultDate = defaultDate;
    }

    this.fp = flatpickr(this.element, options);
  }

  disconnect() {
    if (this.fp) {
      this.fp.destroy();
    }
  }
}
