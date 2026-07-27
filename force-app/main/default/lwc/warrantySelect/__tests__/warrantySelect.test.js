import { createElement } from "lwc";
import WarrantySelect from "c/warrantySelect";
import getWarrantyOptions from "@salesforce/apex/ClaimSubmissionController.getWarrantyOptions";

jest.mock(
  "@salesforce/apex/ClaimSubmissionController.getWarrantyOptions",
  () => {
    const { createApexTestWireAdapter } = require("@salesforce/sfdx-lwc-jest");
    return { default: createApexTestWireAdapter(jest.fn()) };
  },
  { virtual: true }
);

const WARRANTY_OPTIONS = [
  {
    warrantyId: "0WOxx0000000001AAA",
    label: "Compact Dishwasher — Active (through 01/01/2027)"
  },
  {
    warrantyId: "0WOxx0000000002AAA",
    label: "CNC Lathe — Expiring Soon (through 08/15/2026)"
  }
];

describe("c-warranty-select", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
  });

  it("renders warranty options from the wire adapter", async () => {
    const element = createElement("c-warranty-select", { is: WarrantySelect });
    document.body.appendChild(element);

    getWarrantyOptions.emit(WARRANTY_OPTIONS);
    await Promise.resolve();

    const combobox = element.shadowRoot.querySelector("lightning-combobox");
    expect(combobox).not.toBeNull();
    expect(combobox.options).toHaveLength(2);
    expect(combobox.options[0].value).toBe("0WOxx0000000001AAA");
  });

  it("dispatches warrantyselected with the chosen warranty on continue", async () => {
    const element = createElement("c-warranty-select", { is: WarrantySelect });
    document.body.appendChild(element);

    getWarrantyOptions.emit(WARRANTY_OPTIONS);
    await Promise.resolve();

    const handler = jest.fn();
    element.addEventListener("warrantyselected", handler);

    const combobox = element.shadowRoot.querySelector("lightning-combobox");
    combobox.dispatchEvent(
      new CustomEvent("change", { detail: { value: "0WOxx0000000002AAA" } })
    );
    await Promise.resolve();

    const button = element.shadowRoot.querySelector("lightning-button");
    button.click();

    expect(handler).toHaveBeenCalledTimes(1);
    expect(handler.mock.calls[0][0].detail.warrantyId).toBe(
      "0WOxx0000000002AAA"
    );
    expect(handler.mock.calls[0][0].detail.warrantyLabel).toBe(
      WARRANTY_OPTIONS[1].label
    );
  });

  it("shows an empty-state message when no warranties are returned", async () => {
    const element = createElement("c-warranty-select", { is: WarrantySelect });
    document.body.appendChild(element);

    getWarrantyOptions.emit([]);
    await Promise.resolve();

    expect(element.shadowRoot.querySelector("lightning-combobox")).toBeNull();
    expect(element.shadowRoot.textContent).toContain(
      "No active or expiring warranties"
    );
  });
});
