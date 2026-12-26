import "controllers/oroshi/globals"
import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ['paymentReceiptBuyerHeader', 'adjustments', 'adjustment', 'orderSelectDatePicker', 'buyerSelect', 'orderIdsSelect', 'total', 'adjustmentAmount', 'depositTotal'];
  // URL template from the buyers#outstanding_payment_orders route helper, with
  // a __BUYER_ID__ placeholder, so it works wherever the engine is mounted.
  static values = { outstandingOrdersUrl: String };

  connect() {
  }

  disconnect() {
  }

  adjustmentAmountTargetConnected(event) {
    this.formatValue(event.target);
  }

  totalTargetConnected(event) {
    this.formatValue(event.target);
  }

  depositTotalTargetConnected(event) {
    this.formatValue(event.target);
  }

  formatValue(target) {
    if (target && target.value) {
      const number = parseFloat(target.value);
      if (!Number.isNaN(number)) { target.value = number.toString(); }
    }
  }

  // Select every order shipped on or before the chosen 締日 (Y-m-d from flatpickr).
  filterOrdersByEndDate(event) {
    const date = event.target.value;
    if (!date || !this.hasOrderIdsSelectTarget) { return }

    this.orderIdsSelectTarget.querySelectorAll('option').forEach((option) => {
      const match = option.text.match(/\d{4}-\d{2}-\d{2}/);
      option.selected = !!match && match[0] <= date;
    });
  }

  toggleActiveLink(event) {
    // if event element has a dat-turbo-frame target, fill that frame with a loading spinner before proceeding
    const turboFrame = event.target.dataset.turboFrame;
    if (turboFrame) {
      const frame = document.querySelector(`turbo-frame#${turboFrame}`);
      frame.innerHTML = this.spinnerHtml();
    }
    // find closest .nav
    const nav = event.target.closest('.nav');
    // find all .nav-link
    const navLinks = nav.querySelectorAll('.nav-link');
    // remove active class from all .nav-link
    navLinks.forEach((link) => {
      link.classList.remove('active');
    });
    // add active class to clicked link
    event.target.closest('.nav-link').classList.add('active');
  }

  toggleActiveListItem(event) {
    // set event target to later add active class
    let target = event.target;
    // if the target isn't a list item, find the closest one (.fk-row-card or legacy list-group-item)
    if (!target.classList.contains('list-group-item') && !target.classList.contains('fk-row-card')) {
      target = target.closest('.list-group-item, .fk-row-card');
    }
    if (!target) return;
    // find parent list for this event target
    const listGroup = target.closest('.list-group, .fk-list');
    if (!listGroup) return;
    // remove all active classes from list items within the list and data-active attributes
    listGroup.querySelectorAll('.list-group-item, .fk-row-card').forEach((element) => {
      element.classList.remove('active');
      element.dataset.active = "false";
    });
    // add active class to event target list-group-item and set data-active to true
    target.classList.add('active');
    target.dataset.active = "true";
  }

  spinnerHtml() {
    return `
      <div class="d-flex justify-content-center">
        <div class="spinner-border" role="status">
          <span class="visually-hidden">読み込み中...</span>
        </div>
      </div>
    `
  }

  addAdjustment(event) {
    event.preventDefault();
    const link = event.target;
    const id = new Date().getTime();
    const regexp = new RegExp(link.dataset.id, 'g');
    const newFields = link.dataset.fields.replace(regexp, id);
    const adjustmentsContainer = this.adjustmentsTarget.querySelector('.adjustments');
    if (adjustmentsContainer) {
      adjustmentsContainer.insertAdjacentHTML('beforeend', newFields);
    }
  }

  removeAdjustment(event) {
    event.preventDefault();
    const visible = this.adjustmentTargets.filter((adjustment) => adjustment.dataset.removed !== 'true');
    const lastAdjustment = visible[visible.length - 1];
    if (!lastAdjustment) { return }

    // A saved adjustment keeps its hidden id field: zero it and hide it so the
    // server deletes it. A new one can simply be dropped from the form.
    const amount = lastAdjustment.querySelector('input[type="number"]');
    if (amount) { amount.value = 0; }
    lastAdjustment.dataset.removed = 'true';
    lastAdjustment.classList.add('d-none');
    this.depositChange();
  }

  // deposit_total = total − adjustments (the server recalculates it on save).
  depositChange(_event) {
    let deposit = parseFloat(this.totalTarget.value) || 0;
    this.adjustmentAmountTargets.forEach((adjustmentAmount) => {
      deposit -= parseFloat(adjustmentAmount.value) || 0;
    });
    this.depositTotalTarget.value = deposit;
  }


  setBuyerOutstandingPaymentOrders(event) {
    // get buyer id from this.buyerSelectTarget selected option
    const buyerId = this.buyerSelectTarget.selectedOptions[0].value;
    if (!buyerId) { return }

    this.loading(true);
    // get the buyer outstanding payment orders from the endpoint
    const url = this.outstandingOrdersUrlValue.replace('__BUYER_ID__', encodeURIComponent(buyerId));
    fetch(url, { headers: { Accept: 'application/json' } })
      .then(response => {
        if (!response.ok) { throw new Error(`HTTP ${response.status}`) }
        return response.json();
      })
      // for each order, create an option and reset and append it to this.orderIdsSelectTarget
      .then(data => {
        const optionsSelect = this.orderIdsSelectTarget;
        // remove any existing options
        optionsSelect.innerHTML = '';
        // from `render json: { orders: orders.map { |order| [order.id, order.to_s] } }`
        data.orders.forEach(order => {
          const option = document.createElement('option');
          option.value = order[0];
          option.text = order[1];
          optionsSelect.appendChild(option);
        });
        this.loading(false);
      })
      .catch(error => {
        console.error('Error:', error);
        this.loading(false);
      });
  }

  updateBuyerColor(event) {
    // find the dataset.color of the currently selected option
    const buyerColor = event.target.selectedOptions[0].dataset.color;
    const buyerName = event.target.selectedOptions[0].text;
    // if there is no color, reset to #808080
    const color = buyerColor ? buyerColor : '#808080';
    // within the container is a .color-circle, set its background color to the color
    this.paymentReceiptBuyerHeaderTarget
      .querySelector('.color-circle').style.backgroundColor = color;
    this.paymentReceiptBuyerHeaderTarget.querySelector('.buyer-name').textContent = buyerName;
    this.paymentReceiptBuyerHeaderTarget.classList.remove('d-none');
  }

  loading(loading) {
    if (loading) {
      this.element.insertAdjacentHTML('afterbegin', window.loading_overlay);
    } else {
      this.element.querySelector('.loading_overlay')?.remove();
    }
  }

}
