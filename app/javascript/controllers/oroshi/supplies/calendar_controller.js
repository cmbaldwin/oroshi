import { Controller } from "@hotwired/stimulus";

import moment from 'moment';
import FullCalendar from 'fullcalendar';

// Loading overlay HTML - defined locally to avoid module loading order issues
const LOADING_OVERLAY = `
<div class="loading_overlay rounded">
  <div class="spinner-border text-primary position-absolute top-50 start-50" role="status">
    <span class="visually-hidden">読み込み中...</span>
  </div>
</div>
`;

export default class extends Controller {
  static calendar;
  static targets = ['calendar', 'dateChangeForm',
    'startDate', 'endDate', 'supplyDates', 'modalBody',
    'selectedSupplyDates', 'modalChangeDateSubmitButton'];
  // URLs come from Rails route helpers (supplies/index.html.erb) so they follow the engine mount path.
  static values = {
    i18n: Object, locale: { type: String, default: 'ja' },
    eventsUrl: String, invoicesUrl: String, supplyDatesUrl: String,
    supplyInvoiceActionsUrl: String, supplyPriceActionsUrl: String
  };

  // UI strings come from the view (oroshi.supplies.index.calendar.*); Japanese fallbacks
  // keep the calendar usable if the value is missing.
  t(key, fallback) {
    return (this.hasI18nValue && this.i18nValue[key]) || fallback;
  }

  connect() {
    this.calendarTarget.innerHTML = ''; // clear calendar
    const controllerInstance = this;
    this.calendar = new FullCalendar.Calendar(this.calendarTarget, {
      ...controllerInstance.settings(controllerInstance),
      datesSet: function (info) { controllerInstance.onDatesSet(info) },
      events: this.eventsUrlValue,
      eventClick: function (info) { controllerInstance.onEventClick(info) },
      selectable: true,
      dateClick: function (info) { controllerInstance.onDateClick(info) },
      select: function (info) { controllerInstance.onSelect(info) },
      unselect: function (info) { controllerInstance.onDeselect(info) },
      loading: function (loading) { controllerInstance.onLoading(loading) }
    });
    this.calendar.render();

    // Listen for modal close to refresh calendar
    this.boundOnModalClose = this.onModalClose.bind(this);
    document.addEventListener('modal:close', this.boundOnModalClose);

    // Listen for turbo frame load to open the dialog
    this.boundOnFrameLoad = this.onFrameLoad.bind(this);
    document.addEventListener('turbo:frame-load', this.boundOnFrameLoad);
  }

  onModalClose() {
    // Refresh calendar data when modal closes
    this.calendar.refetchEvents();
  }

  onFrameLoad(event) {
    // Open the dialog when the supply_modal_content frame finishes loading
    if (event.target.id === 'supply_modal_content') {
      const dialog = document.querySelector('dialog[data-oroshi--supplies--dialog-target="dialog"]');
      if (dialog && !dialog.open) {
        dialog.showModal();
      }
    }
  }

  disconnect() {
    this.calendar.destroy();
    this.calendarTarget.innerHTML = '';
    document.removeEventListener('modal:close', this.boundOnModalClose);
    document.removeEventListener('turbo:frame-load', this.boundOnFrameLoad);
  }

  settings(controllerInstance) {
    // Phone day cells are too narrow for supply lines: show a per-day count that
    // opens the list, and let the grid keep a readable height.
    const phone = window.matchMedia('(max-width: 575.98px)').matches;
    return {
      locale: this.localeValue,
      aspectRatio: 1.78, // 16:9
      ...(phone && { height: 'auto' }), // rows fit their content, also at large text sizes
      themeSystem: 'bootstrap5',
      headerToolbar: {
        left: 'prevYear,prev,next,nextYear,reload shikiriList shikiriNew tankaEntry',
        center: '',
        right: 'title'
      },
      customButtons: this.customButtons(controllerInstance),
      progressiveEventRendering: true,
      dayMaxEventRows: !phone, // for all non-TimeGrid views
      dayMaxEvents: phone ? 0 : false,
      moreLinkClassNames: 'text-center w-100',
      eventOrder: ['order', 'title'],
      moreLinkContent: function (args) {
        if (phone) return String(args.num);
        return controllerInstance.t('more_link', '%{count}供給件を表示').replace('%{count}', args.num);
      }
    }
  }

  // Default range for the tool panel = the month on screen (view.currentStart/currentEnd),
  // not the whole grid (which spills into the neighbouring months).
  onDatesSet(info) {
    this.visibleStartDate = moment(info.view.currentStart).format('YYYY-MM-DD');
    this.visibleEndDate = moment(info.view.currentEnd).subtract(1, 'days').format('YYYY-MM-DD');
    this.resetSelectedRange();
  }

  resetSelectedRange() {
    this.calendarTarget.dataset.startDate = this.visibleStartDate;
    this.calendarTarget.dataset.endDate = this.visibleEndDate;
  }

  customButtons(controllerInstance) {
    return {
      reload: {
        icon: 'arrow-clockwise',
        click: function () {
          controllerInstance.refreshCalendarPage();
        },
        hint: controllerInstance.t('reload_hint', 'カレンダーを更新します。')
      },
      shikiriList: {
        text: controllerInstance.t('invoice_list', '仕切り表'),
        click: function () {
          Turbo.visit(controllerInstance.invoicesUrlValue, { action: 'advance' })
        },
        hint: controllerInstance.t('invoice_list_hint', 'すべての仕切りを表示します。')
      },
      shikiriNew: {
        text: controllerInstance.t('invoice_new', '仕切り作成'),
        click: function () {
          controllerInstance.requestAction(controllerInstance, 'supply_invoice_actions');
        },
        hint: controllerInstance.t('invoice_new_hint', '現在選択してある日付範囲で新しい仕切りを作成します。')
      },
      tankaEntry: {
        text: controllerInstance.t('price_entry', '単価入力'),
        click: function () {
          controllerInstance.requestAction(controllerInstance, 'supply_price_actions');
        },
        hint: controllerInstance.t('price_entry_hint', '現在選択してある日付範囲で各産地の生産者の単価を入力します。')
      },
      // analysis: {
      //   text: 'データ分析',
      //   click: function () {
      //     controllerInstance.requestAction(controllerInstance, 'supply_stats_partial');
      //   },
      //   hint: '現在選択してある日付範囲データを分析します。'
      // }
    }
  }

  requestAction = (_controllerInstance, action) => {
    const startDate = new Date(this.calendarTarget.dataset.startDate || this.visibleStartDate);
    const endDate = new Date(this.calendarTarget.dataset.endDate || this.visibleEndDate);

    // Create an array of dates
    const supplyDates = [];
    for (let date = startDate; date <= endDate; date.setDate(date.getDate() + 1)) {
      supplyDates.push(date.toISOString().split('T')[0]);
    }

    // Convert the array of dates to a query string
    const queryString = supplyDates.map(date => `supply_dates[]=${date}`).join('&');

    // Use Turbo to load content into the supply_modal_content frame
    // The dialog will open automatically via the onFrameLoad listener
    const baseUrl = action === 'supply_price_actions' ? this.supplyPriceActionsUrlValue : this.supplyInvoiceActionsUrlValue;
    this.openModalFrame(`${baseUrl}?${queryString}`);
  }

  // Open the tool-panel dialog immediately with a spinner and load url into its frame.
  openModalFrame(url) {
    const frame = document.getElementById('supply_modal_content');
    if (frame) frame.innerHTML = '<div class="w-100 text-center py-4"><div class="spinner-border" role="status"></div></div>';
    const dialog = document.querySelector('dialog[data-oroshi--supplies--dialog-target="dialog"]');
    if (dialog && !dialog.open) dialog.showModal();
    Turbo.visit(url, { frame: "supply_modal_content" });
  }

  onEventClick(info) {
    //disable default
    info.jsEvent.preventDefault();
    switch (info.event.extendedProps.type) {
      case 'invoice':
        // Open the invoice in the supply tool panel (InvoicesController#edit renders into supply_modal_content)
        if (info.event.extendedProps.editUrl) {
          this.openModalFrame(info.event.extendedProps.editUrl);
        } else if (info.event.url) {
          Turbo.visit(info.event.url, { action: 'advance' });
        }
        break;
      default:
        this.onDateClick(info);
        break;
    }
  }

  onDateClick(info) {
    if (info?.event?.url) return Turbo.visit(info.event.url, { frame: 'app', action: 'advance' })

    const new_date = moment(info.date).format('YYYY-MM-DD');
    const url = `${this.supplyDatesUrlValue}/${encodeURIComponent(new_date)}`;
    Turbo.visit(url, { frame: 'app', action: 'advance' })
  }

  onSelect(info) {
    const start_date = info.startStr;
    let end_date = moment(info.endStr).subtract(1, 'days').format('YYYY-MM-DD');
    // a drag over 2+ days (a plain click is handled by dateClick)
    if (moment(end_date).diff(moment(start_date), 'days') >= 1) {
      this.calendarTarget.dataset.startDate = start_date;
      this.calendarTarget.dataset.endDate = end_date;
    }
  }

  onDeselect(info) {
    const button_list = ['shikiriList', 'fc-shikiriNew-button', 'fc-tankaEntry-button', 'fc-analysis-button'];
    const targetClass = info.jsEvent.target.classList;
    // if target class list includes any item from this list do nothing
    if (button_list.some((button) => targetClass.contains(button))) {
      return;
    } else {
      this.resetSelectedRange();
    }
  }

  onLoading(loading) {
    if (loading) {
      document.getElementById('supply_calendar').insertAdjacentHTML('afterbegin', LOADING_OVERLAY);
    } else {
      document.querySelector('.loading_overlay')?.remove();
    }
  }

  refreshCalendarPage() {
    this.calendar.refetchEvents();
  }

  dateChangeFormTargetConnected() {
    this.startDateTarget.addEventListener("change", this.updateSupplyDates.bind(this));
    this.endDateTarget.addEventListener("change", this.updateSupplyDates.bind(this));
  }

  dateChangeFormTargetDisconnected() {
    // The date inputs may already be gone (modal content swapped for a spinner).
    if (this.hasStartDateTarget) this.startDateTarget.removeEventListener("change", this.updateSupplyDates.bind(this));
    if (this.hasEndDateTarget) this.endDateTarget.removeEventListener("change", this.updateSupplyDates.bind(this));
  }

  updateSupplyDates() {
    const startDate = moment(this.startDateTarget.value);
    const endDate = moment(this.endDateTarget.value);
    const initStartDate = moment(this.startDateTarget.dataset.initDate);
    const initEndDate = moment(this.endDateTarget.dataset.initDate);

    if (startDate.isValid() && endDate.isValid() && startDate.isSameOrBefore(endDate)) {
      let dates = [];
      let currentDate = startDate.clone();

      while (currentDate.isSameOrBefore(endDate)) {
        dates.push(currentDate.format("YYYY-MM-DD"));
        currentDate.add(1, "day");
      }

      this.supplyDatesTarget.value = dates.join(",");

      // Check if the dates are different from the initial dates
      if (!startDate.isSame(initStartDate) || !endDate.isSame(initEndDate)) {
        this.modalBodyTarget.classList.add('d-none');
        this.selectedSupplyDatesTarget.classList.add('d-none');
        this.modalChangeDateSubmitButtonTarget.disabled = false;
      } else {
        this.modalBodyTarget.classList.remove('d-none');
        this.selectedSupplyDatesTarget.classList.remove('d-none');
        this.modalChangeDateSubmitButtonTarget.disabled = true;
      }
    }
  }

  modalChangeDates(submitEvent) {
    // Read the date inputs before showing the spinner: they live inside the frame
    // being replaced. The spinner goes *inside* #supply_modal_content so the
    // turbo-stream replace below still has its target.
    const startDate = new Date(this.startDateTarget.value);
    const endDate = new Date(this.endDateTarget.value);
    const url = submitEvent.target.action;
    const frame = this.modalBodyTarget.querySelector('#supply_modal_content') || this.modalBodyTarget;
    frame.innerHTML = `
      <div class="w-100 text-center">
        <div class="spinner-border spinner-border-sm" role="status">
          <span class="visually-hidden">${this.t('loading', '読み込み中...')}</span>
        </div>
      </div>`;

    // Create an array of dates
    const supplyDates = [];
    for (let date = startDate; date <= endDate; date.setDate(date.getDate() + 1)) {
      supplyDates.push(date.toISOString().split('T')[0]);
    }

    // Convert the array of dates to a query string
    const queryString = supplyDates.map(date => `supply_dates[]=${date}`).join('&');

    fetch(`${url}?${queryString}`,
      {
        method: "GET",
        headers: {
          // Ask for the turbo-stream variant: the HTML fallback is ignored by renderStreamMessage,
          // which left the tool panel blank after changing dates.
          'Accept': 'text/vnd.turbo-stream.html',
          "X-Requested-With": "XMLHttpRequest"
        },
        credentials: "same-origin",
      })
      .then(response => response.text())
      .then(body => Turbo.renderStreamMessage(body))
      .then(() => {
        // update the initDate dataset on the (re-rendered) date inputs
        if (this.hasStartDateTarget) this.startDateTarget.dataset.initDate = this.startDateTarget.value;
        if (this.hasEndDateTarget) this.endDateTarget.dataset.initDate = this.endDateTarget.value;
      })
  }

}
