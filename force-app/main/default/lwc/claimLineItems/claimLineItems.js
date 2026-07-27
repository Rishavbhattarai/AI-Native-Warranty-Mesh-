import { LightningElement, api } from "lwc";

const TYPE_OPTIONS = [
  { label: "Part", value: "Part" },
  { label: "Labor", value: "Labor" }
];

let nextRowId = 0;

export default class ClaimLineItems extends LightningElement {
  @api
  get initialItems() {
    return this._initialItems;
  }
  set initialItems(value) {
    this._initialItems = value;
    this.rows = (value || []).map((item) => this.toRow(item));
    if (this.rows.length === 0) {
      this.addRow();
    }
  }

  _initialItems = [];
  rows = [];
  typeOptions = TYPE_OPTIONS;

  connectedCallback() {
    if (this.rows.length === 0) {
      this.addRow();
    }
  }

  toRow(item) {
    return { key: `row-${nextRowId++}`, ...item };
  }

  addRow() {
    this.rows = [
      ...this.rows,
      {
        key: `row-${nextRowId++}`,
        type: "Part",
        description: "",
        quantity: 1,
        unitCost: 0
      }
    ];
  }

  handleAddRow() {
    this.addRow();
  }

  handleRemoveRow(event) {
    const rowKey = event.target.dataset.key;
    this.rows = this.rows.filter((row) => row.key !== rowKey);
  }

  handleFieldChange(event) {
    const rowKey = event.target.dataset.key;
    const field = event.target.dataset.field;
    const value = event.detail.value;
    this.rows = this.rows.map((row) => {
      return row.key === rowKey ? { ...row, [field]: value } : row;
    });
  }

  get hasRows() {
    return this.rows.length > 0;
  }

  handleBack() {
    this.dispatchEvent(new CustomEvent("back"));
  }

  handleContinue() {
    const meaningfulRows = this.rows.filter(
      (row) => row.description && Number(row.quantity) > 0
    );
    this.dispatchEvent(
      new CustomEvent("next", {
        detail: {
          lineItems: meaningfulRows.map((row) => ({
            type: row.type,
            description: row.description,
            quantity: Number(row.quantity),
            unitCost: Number(row.unitCost)
          }))
        }
      })
    );
  }
}
