import { Controller } from "@hotwired/stimulus";
import tippy from "tippy.js";

export default class extends Controller {
  tippyInstance;
  static targets = [];

  connect() {
    this.tippyInstance = this.initTippy(this.element);
  }

  initTippy(element) {
    // Basic options for all tooltips
    const defaultOptions = {
      allowHTML: true,
      duration: [300, 0],
      touch: "hold",
      theme: 'light-border', // Default theme with styled background
      placement: 'top', // Default placement
      maxWidth: 350,
      // Inside a <dialog> (top layer) or Bootstrap modal, mount in it so the tooltip stacks above it
      // (and stays inside its focus trap); elsewhere use <body>.
      appendTo: () => element.closest('dialog, .modal') || document.body,
      zIndex: 2000, // above Bootstrap modals (1055) and offcanvas
      popperOptions: {
        modifiers: [
          { name: 'flip', options: { fallbackPlacements: ['bottom', 'right', 'left'] } },
          { name: 'preventOverflow', options: { padding: 8, altAxis: true } },
        ],
      },
    };

    // Merge options: basicOptions <- dataOptions <- expCardOptions (if exp_card class is present)
    const options = {
      ...defaultOptions,
      ...(element.classList.contains("exp_card") && this.expCardOptions())
    };

    return tippy(element, options);
  }

  expCardOptions() {
    // Options specific to exp_card
    const expCardOptions = {
      animation: 'scale',
      theme: 'exp_card',
      placement: 'bottom'
    };
    return expCardOptions;
  }

  disconnect() {
    if (this.tippyInstance) {
      this.tippyInstance.destroy();
    }
  }

}
